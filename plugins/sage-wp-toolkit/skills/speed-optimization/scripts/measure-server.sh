#!/usr/bin/env bash
# measure-server.sh — READ-ONLY live server check for speed work.
# Measures time-to-first-byte (TTFB) several times and shows the cache / cookie / compression headers that decide
# whether the page cache works. Cookie VALUES are never printed (names only). Changes nothing.
#
#   bash measure-server.sh <url> [runs=5]
#
# Exit 0 = measured · 2 = usage error
set -u

URL="${1:-}"
RUNS="${2:-5}"
[ -n "$URL" ] || { echo "usage: measure-server.sh <url> [runs]"; exit 2; }
command -v curl >/dev/null 2>&1 || { echo "curl not found"; exit 2; }
case "$RUNS" in ''|*[!0-9]*) RUNS=5 ;; esac
[ "$RUNS" -ge 2 ] || RUNS=2

UA='Mozilla/5.0 (Linux; Android 11; Pixel 5) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Mobile Safari/537.36'

echo "== Headers (anonymous visitor)"
HEADERS=$(curl -s -o /dev/null -D - -A "$UA" -H 'Accept-Encoding: gzip, br' "$URL" | awk '
  { sub(/\r$/, ""); h = tolower($0) }
  h ~ /^http\// { print "  " $0; next }
  h ~ /^set-cookie:/ { v = $0; sub(/^[^:]*:[ ]*/, "", v); split(v, p, "="); print "  set-cookie: " p[1] "=<hidden>"; next }
  h ~ /^(server|cache-control|expires|pragma|age|x-cache[a-z-]*|x-ac|cf-cache-status|x-litespeed-cache|x-proxy-cache|x-kinsta-cache|x-wpe-[a-z-]*|x-served-by|content-encoding|vary|x-powered-by):/ { print "  " $0 }
')
echo "$HEADERS"

echo
echo "== Response time, $RUNS runs (run 1 may be a cold cache)"
TIMES=""
for i in $(seq 1 "$RUNS"); do
  LINE=$(curl -s -o /dev/null -A "$UA" -H 'Accept-Encoding: gzip, br' \
    -w '%{time_starttransfer} %{time_total} %{size_download} %{http_code} %{http_version}' "$URL")
  set -- $LINE
  printf '  run %s: ttfb=%ss total=%ss size=%sB code=%s http=%s\n' "$i" "$1" "$2" "$3" "$4" "$5"
  [ "$i" -gt 1 ] && TIMES="$TIMES $1"
done

SEP='?'; case "$URL" in *\?*) SEP='&' ;; esac
BUST=$(curl -s -o /dev/null -A "$UA" -w '%{time_starttransfer}' "${URL}${SEP}speedcheck=$$$(date +%s)")
echo "  cache-busted (probably uncached, origin speed): ttfb=${BUST}s"

MED=$(printf '%s\n' $TIMES | sort -n | awk '{ a[NR] = $1 } END { if (NR) print a[int((NR + 1) / 2)] }')
echo
echo "== Verdict"
echo "  warm median TTFB: ${MED}s"
awk -v t="$MED" 'BEGIN {
  if (t <= 0.2)      print "  OK: served from cache / fast server.";
  else if (t <= 0.6) print "  FAIR: under the 600 ms PageSpeed flag, but a working page cache is usually < 200 ms.";
  else               print "  SLOW: over 600 ms. PageSpeed flags this. Fix server / page cache BEFORE any frontend work.";
}'
LOWER=$(printf '%s' "$HEADERS" | tr 'A-Z' 'a-z')
case "$LOWER" in *phpsessid*) echo "  ! PHPSESSID cookie on an anonymous visit: a plugin/theme starts PHP sessions; most page caches are bypassed." ;; esac
case "$LOWER" in *cache-control:*no-store*|*cache-control:*no-cache*|*cache-control:*private*) echo "  ! cache-control says do not cache this page (no-store/no-cache/private)." ;; esac
case "$LOWER" in *content-encoding:*) ;; *) echo "  ! no content-encoding header: HTML is not compressed (gzip/brotli)." ;; esac
exit 0
