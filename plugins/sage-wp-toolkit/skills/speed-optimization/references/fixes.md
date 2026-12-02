# Proven fix patterns (Sage / Radicle)

Each pattern lists: **report evidence** that justifies it → **smallest fix** → **proof it changed nothing**.
Use a pattern only when its evidence is in the current report. Names like `app_` / `appOnInteraction` are examples —
match the project's existing prefix. Sage `app/filters.php` uses `namespace App;`.

---

## 1. Server response / page cache (do this first)

**Evidence:** `document-latency-insight` / `server-response-time` flagged, or `measure-server.sh` warm TTFB > 600 ms,
or headers show `Set-Cookie: PHPSESSID`, `cache-control: no-cache|no-store|private` on an anonymous page, cache `MISS`
on every request.

**Find the cause (read-only):**
```bash
bash measure-server.sh https://example.com/ 5          # TTFB + cache headers, cookie names only
grep -rln "session_start\|setcookie(" wp-content/plugins wp-content/themes   # Radicle: public/content/...
```
**Fix:** usually a plugin setting (e.g. a tracking plugin's "disable PHP sessions"), a cache exclusion rule, or a
theme/plugin that sets a cookie for every visitor. Tell the user which setting; don't patch plugin code.
**Real case:** a tracking plugin started a PHP session per visitor → host cache always missed (TTFB ~2 s). One
setting → cache HIT, TTFB 0.06–0.14 s, mobile 77 → 93. **Proof:** headers show HIT, no session cookie.

---

## 2. LCP image: preload + priority

**Evidence:** `lcp-discovery-insight` (not discoverable / no fetchpriority / lazy), `lcp-breakdown-insight` with a
large *load delay*. The LCP element (selector/snippet) comes from the report — never guess it.

**Fix A — `fetchpriority="high"` on the proven LCP `<img>`** (add the attribute only; keep the tag). Never `loading="lazy"` on it.

**Fix B — preload from `<head>`**, same file the template prints, decided in PHP with the template's own rules:
```php
add_filter('wp_preload_resources', function (array $resources): array {
    if (! is_page() || ! function_exists('get_field')) {
        return $resources;
    }
    foreach ((array) get_field('page_content') as $section) {          // the project's flexible field
        if (/* section hidden — same rule as the template */ false) {
            continue;
        }
        if (($section['acf_fc_layout'] ?? '') === 'hero_banner' && ! empty($section['banner_image']['url'])) {
            $mobile = $section['mobile_banner_image']['url'] ?? '';
            if ($mobile) {   // each screen preloads only the file it shows (same breakpoint as the <picture>)
                $resources[] = ['href' => $mobile, 'as' => 'image', 'media' => '(max-width: 767px)', 'fetchpriority' => 'high'];
            }
            $resources[] = array_filter([
                'href' => $section['banner_image']['url'], 'as' => 'image',
                'media' => $mobile ? '(min-width: 768px)' : null, 'fetchpriority' => 'high',
            ]);
        }
        break; // only the first visible section can be the hero
    }
    return $resources;
});
```
Blocks instead of ACF: walk `parse_blocks($post->post_content)` (descend into group/columns) and preload only if the
first rendered block is the hero. If the hero uses `<picture>` with AVIF/WebP sources, the preload must match the
first `<source>` exactly (`type`, `imagesrcset`, `imagesizes`) or the browser downloads twice.

**Fix C — optional phone image** (only if the report shows a big desktop file on mobile): add an *optional* image field
and `<picture><source media="(max-width:767px)" srcset="…">` around the existing `<img>`. Empty field = output
byte-identical to before.

**Video hero** (LCP is a video or its poster): put a real `<img class="…poster" fetchpriority="high">` under the video
(the `poster` attribute is invisible to the preload scanner); keep the `<video … preload="none">` inside an inert
`<template>` and swap it in after first paint; set `video.muted = true` as a property before `play()`. A video with no
frame yet is transparent, so the poster shows through — nothing changes visually.

**Proof:** report shows LCP discovered early / load delay down; screenshot identical.

---

## 3. Render-blocking CSS and fonts

**Global styles too big** (large `global-styles-inline-css`, `unused-css-rules`): Sage's Vite plugin copies Tailwind
colours/sizes into `theme.json`. Prove no content uses the presets first:
```bash
grep -rnE "has-[a-z0-9-]+-(color|background-color|font-size)" resources/ app/
wp db query "SELECT COUNT(*) FROM $(wp db prefix --quiet)posts WHERE post_content REGEXP 'has-[a-z0-9-]+-(color|background-color|font-size)'"
```
Zero hits → in `vite.config.js`: `wordpressThemeJson({ disableTailwindColors: true, disableTailwindFontSizes: true, disableTailwindFonts: false })`.
(Real case: inline CSS 109 KB → 12 KB.) Never edit the generated `theme.json` in the build.

**WooCommerce CSS on non-shop pages** (report shows it ~99 % unused):
```php
add_filter('woocommerce_enqueue_styles', fn ($styles) =>
    (is_woocommerce() || is_cart() || is_checkout() || is_account_page()) ? $styles : []);
```

**Plugin CSS/JS only where used** (forms, popups, sliders from plugins): decide in PHP with the same rule the template
uses, dequeue late:
```php
add_action('wp_enqueue_scripts', function (): void {
    if (is_singular() && has_shortcode(get_post()->post_content ?? '', 'contact-form-7')) {
        return;
    }
    wp_dequeue_style('contact-form-7');
    wp_dequeue_script('contact-form-7');
}, 30);
```
Check every page type that *does* use it (crawl in verification).

**Google Fonts render-blocking** (`render-blocking-insight` lists `fonts.googleapis.com`): self-host the exact
woff2 subsets Google serves (keep each `unicode-range`), `@font-face` with `font-display: swap` in the theme CSS,
remove the `<link>`. Preload only the 1–2 files used above the fold. Text must render pixel-identical (screenshot).
Typekit / paid fonts: license may forbid self-hosting → ask.

**Proof:** render-blocking list shorter; screenshot identical.

---

## 4. Third-party scripts — start on first interaction

**Evidence:** `third-parties-insight` / TBT shows the script's main-thread time. Confirm with a lab A/B: Lighthouse
with `--blocked-url-patterns` for that origin (median of 3) — real case: 61 → 81.
**Needs client consent** for tracking/marketing scripts. **Never** delay consent managers, payment, cart, booking, or
anything the first screen needs to work.

Helper, printed first in `<head>`:
```php
add_action('wp_head', function (): void {
    // Runs queued callbacks on the first scroll/tap/key/mouse move, or FALLBACK ms after `load`.
    // FALLBACK is measured per site — see § Timing. 1500 is the starting value.
    wp_print_inline_script_tag(
        "(function(){var q=[],done=false,ev=['scroll','pointerdown','touchstart','keydown','mousemove','wheel'];"
        . "function go(){if(done)return;done=true;ev.forEach(function(e){removeEventListener(e,go,{passive:true});});q.splice(0).forEach(function(f){f();});}"
        . "ev.forEach(function(e){addEventListener(e,go,{passive:true});});"
        . "addEventListener('load',function(){setTimeout(go,1500);});"
        . "window.appOnInteraction=function(f){done?f():q.push(f);};})();",
        ['id' => 'app-on-interaction']
    );
}, 1);
```
Route chosen enqueued handles through it — replace only the external `<script src>`, keep inline config scripts:
```php
add_filter('script_loader_tag', function (string $tag, string $handle, string $src): string {
    if (! in_array($handle, ['example-tracking-handle'], true)) {   // handles proven by the report
        return $tag;
    }
    $loader = sprintf(
        "<script id=\"%s-js-delayed\">(window.appOnInteraction||function(f){f();})(function(){var s=document.createElement('script');s.src=%s;document.body.appendChild(s);});</script>\n",
        esc_attr($handle),
        wp_json_encode($src)
    );
    return preg_replace('#<script\b[^>]*\bsrc=["\'][^"\']+["\'][^>]*>\s*</script>\n?#', $loader, $tag, 1) ?? $tag;
}, 99, 3);
```
Scripts not enqueued (hard-coded in a template or a plugin's header field): wrap the loader call in
`appOnInteraction(...)` at its source. Plugins that print with their own hook: swap their action for a delayed one on
the `wp` hook rather than editing plugin files. **Proof:** the script still fires (check its network request after a
scroll), the feature it powers still works, the report's third-party time drops.

---

## 5. JavaScript size

**Evidence:** `unused-javascript`, `duplicated-javascript-insight`, `legacy-javascript-insight`, bundle bytes.
- **Duplicate loads:** a partial printing a plugin's `<script>`/`<link>` that is also enqueued → delete the inline copy,
  keep the enqueue. Detect: same file twice in the network list (URLs differ only by `?ver`).
- **Swiper:** core + only used modules — `import Swiper from 'swiper'; import { Navigation, Autoplay } from 'swiper/modules'; Swiper.use([Navigation, Autoplay])`. Never `swiper/bundle`.
- **Heavy libraries only where used:** `if (document.querySelector('[data-fancybox]')) import('@fancyapps/ui').then(({ Fancybox }) => Fancybox.bind('[data-fancybox]'))`.
- No whole-library imports (`lodash`, `gsap/all`) for one function.
(Real case: `app.js` 113 KB → 56 KB gzipped.) **Proof:** every slider/lightbox/tab still works (click test).

---

## 6. Image attributes (code only — no new files)

**Evidence:** `image-delivery-insight` (oversized / offscreen), page weight, `lcp-discovery-insight` (lazy LCP).
- **Right-size `src`:** point the existing `<img src>` at a size WordPress already generated
  (`$img['sizes']['large']`, `wp_get_attachment_image_url($id, 'large')`). Add `srcset`/`sizes` only when one size
  can't serve both phone and desktop; base `sizes` on the measured rendered width. Keep the tag and classes.
- **Below-fold `loading="lazy" decoding="async"`** — only on partials the data proves are never a page's first section:
```bash
# ACF flexible content: which layouts are ever first?
wp eval '$c=[]; foreach (get_posts(["post_type"=>"any","numberposts"=>-1,"fields"=>"ids"]) as $id) { $l=get_post_meta($id,"page_content",true); if (is_array($l) && $l) { $c[$l[0]]=($c[$l[0]]??0)+1; } } print_r($c);'
# Blocks: count the first block name per post with parse_blocks() the same way.
```
- **Hidden-until-clicked images** (closed tabs, FAQ answers) that are lazy: switch them to eager after `load` so they are
  ready when opened: `addEventListener('load', () => document.querySelectorAll('.tab-panel img[loading="lazy"]').forEach(i => { i.loading = 'eager' }))`.
- **iframes** (maps, YouTube) below the fold: `loading="lazy"`, or a click-to-load facade if the report shows their cost.
**Proof:** first-screen `<img>` tags unchanged; screenshots identical; tabs/FAQs show their image instantly.

---

## 7. Layout shift (CLS)

**Evidence:** `cls-culprits-insight` / `layout-shift-elements`. Add `width`/`height` (or `aspect-ratio`) to the shifting
media, reserve space for late-injected banners/embeds, use `font-display: swap` with matching fallback metrics only if the
report blames font swap. **Proof:** CLS < 0.1, screenshots identical.

---

## 8. Backend

Slow TTFB *with* a working cache, or slow uncached pages (logged-in, cart, checkout): use the `wp-performance` skill
(queries, autoloaded options, object cache, cron, remote HTTP calls).

---

## 9. Image files — last option

Only after 1–8, only with approval. Deliver a list (URL, current size, displayed size, suggested max width/format) for
the client to re-upload as WebP/AVIF/JPG. Don't route images through a host image CDN that recrops or visibly softens
them; don't re-encode the hero without a side-by-side visual check (re-encoding can make it bigger at equal quality).

---

## Timing — minimum delay, calibrated to the live server

Inputs (all measured on live): warm + uncached TTFB (`measure-server.sh`), mobile median LCP and its breakdown, and the
third-party audit from the median run.

1. **TTFB > 600 ms → fix §1 first.** Frontend delays can't compensate for a slow server.
2. **Third-party fallback** starts at `load` (already proportional to server speed). Start `FALLBACK = 1500`. Re-measure;
   if the script still shows in TBT / third-party main-thread work of the median run, try `3000`, then `5000`. Stop at the
   first value where it disappears. **Max 3 steps, max 5000 ms** unless the user agrees. Real visitors who scroll trigger
   it sooner anyway.
3. **Visible third-party UI** (signup popup, chat bubble): confirm the final delay with the client — it changes when they
   see it.
4. **Deferred below-fold images** (only if the report shows them competing with the LCP download): release on hero
   `load`, first interaction, or `MAX_WAIT = live mobile median LCP + 500 ms`, clamped 1000–4000 ms. Never wait for
   `window.load` on a slow server.
5. **First-party code never waits on a timer:** `defer`, `type="module"`, dynamic `import()`, `requestIdleCallback`.
6. **Preconnect** only to origins needed before LCP (max 2); `dns-prefetch` for the rest.
