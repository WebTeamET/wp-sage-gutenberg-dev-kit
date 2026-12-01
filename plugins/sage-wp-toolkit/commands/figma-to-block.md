---
description: Scaffold a dynamic Gutenberg block from a Figma URL via Figma MCP, with pixel-perfect screenshot verification
---

# Make Acorn Block — Figma MCP Dynamic Block Generator

Generate a fully dynamic Gutenberg block from a **Figma URL** (frame, component, or section) or raw HTML + optional notes.

---

## Usage

```
/figma-to-block
```

No arguments needed. Claude collects inputs interactively.

---

## Instructions

### Step -1 — Verify Figma MCP connection (hard gate)

**Before anything else**, when the input is a Figma URL, verify the Figma MCP server is connected and authenticated: call the Figma MCP `whoami` tool (or any cheap Figma MCP tool). 

If no Figma MCP tools are available, or the call fails with an auth/connection error:

1. Print exactly this and **STOP — do not continue to any other step, do not ask for inputs, do not write any files**:

   > ❌ **Figma is not connected.** This command needs the Figma MCP server.
   > Connect it first: run `/mcp` and authenticate the `figma` server (bundled with this plugin), or add the Figma connector, then re-run `/figma-to-block`.

2. Do NOT fall back to guessing the design from the URL, a cached screenshot, or memory. No Figma connection = no output.

(If the user provided raw HTML instead of a Figma URL, this gate does not apply — skip to Step 0.)

### Step 0 — Collect inputs

The user invoked this command with arguments: `$ARGUMENTS`

**Parse arguments for:**
- Block name (kebab-case slug, e.g. `hero-section`)
- Input type — one of:
  - **Figma URL** — a `figma.com/design/...` URL pointing to a frame, section, or component
  - **HTML** — raw markup pasted inline
- Notes (anything after "Notes:" or "Note:")

**If block name is missing** → ask: "Block slug? (kebab-case, e.g. `hero-section`)"
**If neither Figma URL nor HTML provided** → ask: "Share a Figma URL (frame/section/component) or paste the HTML for this block."
**If notes absent** → fine, proceed without.

Wait for all required inputs before proceeding. Do NOT write any files until block name + source (Figma URL or HTML) are both known.

---

### Step 1 — Derive name variants

From the kebab-case block name:
- `kebabName` = `hero-section`
- `studlyName` = `HeroSection`
- `camelName` = `heroSection`
- `humanName` = `Hero Section`

---

### Step 2 — Analyze Figma design and generate HTML

**Skip this step if the user provided raw HTML — go directly to Step 3.**

Use the Figma MCP tools to extract the design. Call tools in this order:

1. **`get_design_context`** (or `mcp__claude_ai_Figma__get_design_context`) — pass the Figma URL to get layout, components, styles, colors, typography, spacing, and content
2. **`get_screenshot`** (or `mcp__claude_ai_Figma__get_screenshot`) — fetch a visual screenshot of the frame. Keep this screenshot — it is the ground-truth target for the Step 9.5 verify loop, not just a reference.
3. If variables or tokens are needed: **`get_variable_defs`**

Extract from the Figma response:
- **Colors** — hex values, opacities, gradients
- **Typography** — font families, sizes, weights, line-heights, letter-spacing
- **Spacing** — padding, margin, gap values → map to Tailwind token utilities (with `--spacing:1px`, `p-24` = 24px). NEVER arbitrary `[...]` values.
- **Layout** — flex/grid direction, alignment, column structure, content-frame max-width
- **Content** — all visible text strings, image placeholders, icons
- **Components** — identify reusable sub-components

**Responsive — read real Figma frames.** If the design includes tablet/mobile frames, extract their EXACT values (font size, padding, gap, columns) at 1440/1024/768 and use those. Only if NO responsive frame exists may you fall back to scaling the heading ladder down — and when you do, note it inline as an assumption. Never auto-invent breakpoint values Figma already specifies (per CSS rule 21).

Generate production-ready, semantic HTML with Tailwind CSS v4 token utility classes from the extracted design data.

**Follow `html-css-js-rules` for all HTML markup, semantics, class usage, accessibility, image/link/button attributes, and responsive conventions.**

After generating HTML, proceed to Step 2.6 (fonts) then Step 3.

---

### Step 2.6 — Download + verify fonts (CRITICAL — #1 accuracy fix)

**A `@font-face` pointing at a missing `.woff2` = browser falls back to a system font = every text metric wrong = whole UI looks off. This is the single biggest cause of inaccurate output. Do NOT skip.**

For every font family + weight the design uses:

1. **Identify** the fonts from `get_design_context` / `get_variable_defs` (family, weights, styles).
2. **Obtain the `.woff2`:**
   - Try Figma assets first: `download_assets` / `upload_assets` MCP tools.
   - If the font is a known web font (Google Fonts etc.), fetch the `.woff2` from its source.
   - Prefer subset `.woff2` (used chars only) per Performance rule 5.
3. **Save** to `resources/fonts/` with kebab names matching the `@font-face` `src` (e.g. `poppins-regular.woff2`, `big-caslon-cc-bold.woff2`).
4. **Verify files exist** — list `resources/fonts/` and confirm every `@font-face` `src` resolves to a real file. Never leave a `@font-face` whose file is absent.
5. If a font `.woff2` genuinely cannot be obtained, STOP and tell the user which font is missing — do not silently ship a broken fallback.

`@font-face` blocks (with `font-display:swap`) live in `base.css` — the only raw-CSS exception.

---

### Step 3 — Analyze HTML → define attributes

Scan every element in the HTML. For each piece of **user-editable content**, define one attribute.

**Follow the `gutenberg-editor-parity` skill (content edited on the canvas, sidebar = settings only) and the
`security-hardening` skill (sanitize in PHP, escape in Blade).** They override anything below that conflicts.

#### Element → attribute mapping

| HTML element / pattern | Attribute type | Editor (where it is edited) | Notes |
|---|---|---|---|
| `<h1>` … `<h6>` text | `string` | `RichText` on canvas, `tagName` = same tag | `allowedFormats={[]}` |
| `<p>` text | `string` | `RichText` on canvas, `tagName="p"` | bold / italic / link allowed |
| Inline `<span>`, `<strong>`, `<em>` text / small label / pre-title | `string` | `RichText` on canvas, same tag | `allowedFormats={[]}` |
| `<a href="...">` / `<button>` / `.btn` | `xText` (string) + `xUrl` (string) (+ `xNewTab` boolean if needed) | text = `RichText` on canvas (`withoutInteractiveFormatting`); URL = **block toolbar** link control | |
| `<img src="..." alt="...">` | Three attrs: `xImageUrl` (string), `xImageId` (number, default 0), `xImageAlt` (string) | `MediaPlaceholder` / `MediaReplaceFlow` on canvas; alt in sidebar | click image to replace |
| Dynamic background image | Three attrs: `bgImageUrl` (string), `bgImageId` (number, default 0), `bgImageAlt` (string) | `MediaReplaceFlow` in block toolbar | rendered as a CSS custom property only |
| Repeating items (cards, FAQ, slides, logos, list rows) | **no array attribute** → child block via `InnerBlocks` | each child has its own RichText/Media | see `gutenberg-editor-parity` Rule 4 |
| Layout / variant / colour choice / show-hide / count | `string` / `boolean` / `number` | sidebar `InspectorControls` | settings only |
| Decorative elements, divs with no text, SVG icons | **skip** — no attribute | — | not user-editable |
| CSS class names | **skip** | — | hardcoded in templates |
| `data-*` attributes | **skip** unless they hold content | — | |

#### Attribute naming rules
- camelCase, descriptive, contextual: `heroTitle`, `ctaButtonText`, `ctaButtonUrl`, `teamImageUrl`
- If same element type appears multiple times: number them → `content1`, `content2` or prefix by section → `leftTitle`, `rightContent`
- Image triplet always named: `<purpose>ImageUrl`, `<purpose>ImageId`, `<purpose>ImageAlt`

#### Defaults
- Extract **exact text / URL / src** from the design / HTML as the default value
- Image defaults: `url: ''`, `id: 0`, `alt: ''`

#### Apply user notes
After auto-detection, read the notes parameter. Notes may:
- Add extra attributes not in the HTML (e.g. "add a toggle to show/hide the button")
- Override control type (e.g. "use color picker for the background")
- Add extra fields (e.g. "add a second paragraph field")
- Change grouping or panel labels

Apply all note-driven changes to the attribute list.

#### Control selection summary
- Any visible text (heading, paragraph, label, button text) → `RichText` on the canvas — **never** `TextControl`/`TextareaControl`
- Image → `MediaPlaceholder` (empty) / `MediaReplaceFlow` (set) on the canvas; alt text → `TextControl` in sidebar
- URL → block toolbar link control (`ToolbarButton` + `Popover` + `LinkControl`)
- Toggle show/hide → `ToggleControl` (sidebar)
- Variant / background choice → `SelectControl` or `ColorPalette` (sidebar)
- Number / size → `RangeControl` (sidebar)

#### Grouping for InspectorControls (settings only)
- One `PanelBody` "Settings" (variant, background, toggles), plus "Image" only for alt text when the block has images
- If the block has no settings, render no `InspectorControls` at all

---

### Step 3.5 — Bootstrap token system + CSS architecture (run ONCE per project)

**CRITICAL — do this BEFORE writing any block CSS.** `html-css-js-rules` mandates a token-driven, split-file CSS system. Most repos do NOT have it yet (only `app.css` + `editor.css` with a bare `@theme` of breakpoints). Without it, every block is forced into `[...]` arbitrary values and inline font utilities — which VIOLATES the rules. Bootstrap the system first, then all block CSS can comply.

**Detection:** check whether `resources/css/_tokens.css` exists.
- **Exists** → token system already bootstrapped. Skip to Step 4. Only ADD missing tokens (new colors/fonts/sizes from this Figma) into `_tokens.css`.
- **Missing** → run the full bootstrap below.

**Bootstrap steps:**

1. **Extract ALL design tokens from Figma** via `get_variable_defs` + `get_design_context` — every unique color, font family, font size, X-axis (container) spacing, Y-axis (section) spacing, border radius.

2. **Create `resources/css/_tokens.css`** — a single `@theme {}` block holding (per CSS rule 10):
   - Breakpoints (the standard list from `html-css-js-rules`)
   - `--spacing: 1px;` — so every `p-*/m-*/gap-*/px-*/py-*` number = that many px (removes need for brackets)
   - `--color-{name}` for each Figma color (semantic names, no hardcoded example values)
   - `--font-{name}` for each Figma font family
   - `--text-heading-1` … only the heading steps Figma actually uses (largest→h1 descending) + `--text-{size}` for every non-heading size.
     **EXACT VALUES ONLY — never invent numbers to "fill the h1–h6 scale."** If Figma supplies only 48px and 16px, define only those. Do NOT guess `--text-heading-1:56px` etc. to complete the ladder (per HTML rule 16). Add a heading step only when a real Figma value needs it.
   - `--radius-{n}` for each corner radius
   - Tailwind v4 auto-generates `bg-{color}`, `text-{color}`, `font-{name}`, `text-heading-1`, `text-16`, `rounded-10` etc. from these — so NO `[...]` needed anywhere.

3. **Create the 4 split files** (per CSS rules 11–14):
   - `resources/css/base.css` — `@font-face` blocks, `h1..h6`/`.h1..h6` (using `text-heading-*`), `.content p` + `.content p + p`, `.title-{color}` + `.content-{color}` color helpers, `.container-fluid` (X padding), `.general-padding` (Y padding, responsive).
   - `resources/css/component.css` — `.btn` + `.btn-{variant}` (with hover transition), inputs/textarea/select.
   - `resources/css/layout.css` — header/footer (placeholder comment ok).
   - `resources/css/utilities.css` — block/section-specific classes (this is where each block's CSS goes — see Step 4).

4. **Rewrite `app.css` AND `editor.css`** to import in this exact order (keep `app.css`'s existing `theme(static)` variant; `editor.css` uses plain import):
   ```css
   @import "tailwindcss";           /* app.css: @import "tailwindcss" theme(static); */
   @import "./_tokens.css";
   @source "../../app/**/*.php";
   @source "../**/*.blade.php";
   @source "../**/*.js";
   @import "./base.css";
   @import "./component.css";
   @import "./layout.css";
   @import "./utilities.css";
   ```
   Both entries import the SAME split files → editor preview automatically matches frontend, and block CSS is written ONCE (not duplicated).

5. **Migrate any pre-existing blocks** (e.g. `hero-section`) off `[...]` values into the token system + move their section CSS into `utilities.css`. Strip font utilities out of their Blade/JSX markup (fonts belong in CSS via `@apply`).

6. **Verify:** run the supply-chain scan first (`bash "${CLAUDE_PLUGIN_ROOT}/skills/security-hardening/scripts/supply-chain-scan.sh" <theme-dir>` — exit 1 = STOP, report, no npm), then `npm run build` — must compile with no unknown-utility errors before proceeding.

---

### Step 4 — Write block CSS

**Path:** `resources/css/utilities.css` (block/section-specific styles live here — see Step 3.5).

Global concerns (headings, `.content`, `.title-{color}`/`.content-{color}`, `.btn`, container, general-padding) are already defined in `base.css`/`component.css` from Step 3.5 — **reuse them, do NOT redefine per block.** Only add NEW color/font/size tokens to `_tokens.css` if this design introduces them.

**Because both `app.css` and `editor.css` `@import "./utilities.css"`, you write the CSS ONCE here — it applies to editor + frontend identically. Do NOT hand-copy CSS into two files anymore.**

**Follow `html-css-js-rules` for all CSS authoring conventions — `@apply` only, token classes only.**

Hard constraints (enforce strictly — these are the rules the old workflow broke):
- **NEVER use `[...]` arbitrary-value syntax** (`text-[48px]`, `bg-[#fff]`, `rounded-[50px]`). Use the tokens from `_tokens.css` (`text-heading-1`, `bg-cream`, `rounded-full`). If a needed value has no token, ADD it to `_tokens.css` first.
- **Use EXACT Figma values — never snap to the nearest existing token.** If Figma says 55px padding and only a 50px container exists, add the 55px step; do NOT reuse 50px because it is "close." Rounding to nearest is the #1 cause of layout drift (per HTML rules 5 + 16).
- **NEVER put font/color/typography utilities in HTML markup** — only `p-* m-* max-w-* flex flex-col flex-row gap grid grid-cols-*` are allowed in markup (HTML rule 12). `font-*`, `text-*`, `bg-*` go in CSS via `@apply` on the element's class.
- **Centered content column** → cap width with a single `max-w-*` token on an inner wrapper (max-w is allowed in markup); the container classes never carry max-width.
- Scope all selectors to `.{kebab-name}` — no global side effects.
- Group with a `/* {kebab-name} */` comment header.
- Append to `utilities.css` — never overwrite existing block sections.
- No fixed `h-*`/`w-*`/`min-h-*`/`min-w-*` on sections (CSS rules 7–8) — `h-full`/`w-full`/`max-w-*` ok.
- Animations use only `transform`/`opacity` (CSS rule 18) — no `transition-all`.

---

### Step 5 — Write PHP Block class

**Path:** `app/Blocks/{StudlyName}.php`

```php
<?php

namespace App\Blocks;

class {StudlyName}
{
    public function render(string $blockContent, array $block): string
    {
        if (($block['blockName'] ?? '') !== '{namespace}/{kebab-name}') {
            return $blockContent;
        }

        $attrs = $block['attrs'] ?? [];

        // Sanitize EVERY attribute here — Blade receives only clean values (security-hardening A5)
        $bgImageId = absint($attrs['bgImageId'] ?? 0);

        return view('blocks.{kebab-name}', [
            // RichText (HTML string), default = exact text from the Figma design
            'heroTitle'     => wp_kses_post($attrs['heroTitle'] ?? 'Default title from Figma'),
            'ctaButtonText' => wp_kses_post($attrs['ctaButtonText'] ?? 'Default label from Figma'),
            // URL
            'ctaButtonUrl'  => esc_url_raw($attrs['ctaButtonUrl'] ?? ''),
            // image triplet:
            'heroImageUrl'  => esc_url_raw($attrs['heroImageUrl'] ?? ''),
            'heroImageId'   => absint($attrs['heroImageId'] ?? 0),
            'heroImageAlt'  => sanitize_text_field($attrs['heroImageAlt'] ?? ''),
            // background image goes into a CSS custom property → take the URL from the media library by ID,
            // never the raw attribute (a crafted URL could break out of url('…') in the style attribute)
            'bgImageUrl'    => $bgImageId ? (string) wp_get_attachment_image_url($bgImageId, 'full') : '',
            // settings: toggles → bool, variants → whitelist
            'showButton'    => (bool) ($attrs['showButton'] ?? true),
            'variant'       => in_array($attrs['variant'] ?? '', ['light', 'dark'], true) ? $attrs['variant'] : 'light',
            // parent blocks with InnerBlocks only: rendered children (each child escaped its own view)
            // 'innerHtml'  => $blockContent,
            // always pass className — "Additional CSS class(es)" from the Advanced panel, valid class names only
            'className'     => implode(' ', array_map('sanitize_html_class',
                preg_split('/\s+/', (string) ($attrs['className'] ?? ''), -1, PREG_SPLIT_NO_EMPTY))),
        ])->render();
    }
}
```

Rules:
- `blockName` check uses `{namespace}/{kebab-name}` — match namespace from existing project blocks
- Pass **every** attribute with its default as fallback, **sanitized by type**: RichText → `wp_kses_post`, URL → `esc_url_raw`, ID/number → `absint`, toggle → `(bool)`, select/variant → whitelist, plain text → `sanitize_text_field`
- Background image URL for a CSS custom property → `wp_get_attachment_image_url($id)`, never the raw attribute
- Parent block with `InnerBlocks` → pass `'innerHtml' => $blockContent`
- Use `->render()` at the end of the view() call

---

### Step 6 — Write JSX editor file

**Path:** `resources/js/editor/{kebab-name}.block.jsx`

**Follow `gutenberg-editor-parity`:** the canvas renders the **same tags + classes as the Blade view**, every visible
text is `RichText`, images are click-to-replace, URLs live in the block toolbar, the sidebar holds settings only.

```jsx
/** @jsx wp.element.createElement */
/** @jsxFrag wp.element.Fragment */
import { __ } from '@wordpress/i18n';
import { useState, useRef } from '@wordpress/element';
import {
    RichText,
    useBlockProps,
    BlockControls,
    InspectorControls,
    MediaPlaceholder,
    MediaReplaceFlow,
    // use whatever the project's existing blocks use; on WP versions without a stable export:
    __experimentalLinkControl as LinkControl,
} from '@wordpress/block-editor';
import {
    PanelBody,
    TextControl,
    ToggleControl,
    SelectControl,
    ToolbarButton,
    Popover,
} from '@wordpress/components';

// only import what you actually use — remove unused imports

export const name = '{namespace}/{kebab-name}';
export const title = __('{Human Name}', 'sage');
export const category = 'design';
export const icon = '{appropriate-dashicon}'; // e.g. 'layout', 'format-image', 'text'

export const attributes = {
    // RichText content (HTML strings), default = exact text from the source
    heroTitle:     { type: 'string', default: 'Default title from source' },
    heroText:      { type: 'string', default: 'Default paragraph from source' },
    ctaButtonText: { type: 'string', default: 'Default label from source' },
    // link (edited from the toolbar)
    ctaButtonUrl:  { type: 'string', default: '' },
    ctaNewTab:     { type: 'boolean', default: false },
    // image triplet (edited on the canvas)
    heroImageUrl:  { type: 'string', default: '' },
    heroImageId:   { type: 'number', default: 0 },
    heroImageAlt:  { type: 'string', default: '' },
    // settings (sidebar)
    showButton:    { type: 'boolean', default: true },
    variant:       { type: 'string', default: 'light' },
};

export const edit = ({ attributes, setAttributes }) => {
    const {
        heroTitle, heroText, ctaButtonText, ctaButtonUrl, ctaNewTab,
        heroImageUrl, heroImageId, heroImageAlt, showButton, variant,
    } = attributes;

    // root class = kebab block name (+ the same modifier classes the Blade view adds)
    const blockProps = useBlockProps({ className: `{kebab-name} {kebab-name}--${variant}` });
    // Dynamic background image (if the design has one): CSS custom property only, no other inline styles
    // const blockProps = useBlockProps({ className: '…', style: bgImageUrl ? { '--{kebab-name}-bg': `url(${bgImageUrl})` } : undefined });

    const [isLinkOpen, setIsLinkOpen] = useState(false);
    const linkAnchor = useRef();
    const onSelectImage = (m) => setAttributes({ heroImageUrl: m.url, heroImageId: m.id, heroImageAlt: m.alt || '' });

    return (
        <>
            {/* Block toolbar — link + replace image */}
            <BlockControls group="block">
                <ToolbarButton
                    ref={linkAnchor}
                    icon="admin-links"
                    label={__('Button link', 'sage')}
                    isPressed={!!ctaButtonUrl}
                    onClick={() => setIsLinkOpen((open) => !open)}
                />
            </BlockControls>
            {heroImageUrl && (
                <BlockControls group="other">
                    <MediaReplaceFlow
                        mediaId={heroImageId}
                        mediaURL={heroImageUrl}
                        allowedTypes={['image']}
                        accept="image/*"
                        onSelect={onSelectImage}
                        name={__('Replace image', 'sage')}
                    />
                </BlockControls>
            )}
            {isLinkOpen && (
                <Popover anchor={linkAnchor.current} placement="bottom" onClose={() => setIsLinkOpen(false)}>
                    <LinkControl
                        value={{ url: ctaButtonUrl, opensInNewTab: ctaNewTab }}
                        onChange={({ url = '', opensInNewTab = false }) =>
                            setAttributes({ ctaButtonUrl: url, ctaNewTab: opensInNewTab })}
                    />
                </Popover>
            )}

            {/* Sidebar — SETTINGS ONLY. Never text, headings, labels, URLs or images here. */}
            <InspectorControls>
                <PanelBody title={__('Settings', 'sage')}>
                    <SelectControl
                        label={__('Variant', 'sage')}
                        value={variant}
                        options={[
                            { label: __('Light', 'sage'), value: 'light' },
                            { label: __('Dark', 'sage'), value: 'dark' },
                        ]}
                        onChange={(value) => setAttributes({ variant: value })}
                    />
                    <ToggleControl
                        label={__('Show button', 'sage')}
                        checked={showButton}
                        onChange={(value) => setAttributes({ showButton: value })}
                    />
                </PanelBody>
                {heroImageUrl && (
                    <PanelBody title={__('Image', 'sage')} initialOpen={false}>
                        <TextControl
                            label={__('Alt text', 'sage')}
                            value={heroImageAlt}
                            onChange={(value) => setAttributes({ heroImageAlt: value })}
                        />
                    </PanelBody>
                )}
            </InspectorControls>

            {/* Canvas — EXACT same element tree, tags and classes as the Blade view */}
            <section {...blockProps}>
                <RichText
                    tagName="h2"
                    className="{kebab-name}__title"
                    identifier="heroTitle"
                    value={heroTitle}
                    allowedFormats={[]}
                    placeholder={__('Add title…', 'sage')}
                    onChange={(value) => setAttributes({ heroTitle: value })}
                />
                <RichText
                    tagName="p"
                    className="{kebab-name}__text"
                    identifier="heroText"
                    value={heroText}
                    allowedFormats={['core/bold', 'core/italic', 'core/link']}
                    placeholder={__('Add text…', 'sage')}
                    onChange={(value) => setAttributes({ heroText: value })}
                />
                {showButton && (
                    <RichText
                        tagName="a"
                        className="btn btn-yellow"
                        identifier="ctaButtonText"
                        value={ctaButtonText}
                        allowedFormats={[]}
                        withoutInteractiveFormatting
                        placeholder={__('Button label…', 'sage')}
                        onChange={(value) => setAttributes({ ctaButtonText: value })}
                    />
                )}
                {heroImageUrl ? (
                    <img className="{kebab-name}__image" src={heroImageUrl} alt={heroImageAlt} />
                ) : (
                    <MediaPlaceholder
                        icon="format-image"
                        labels={{ title: __('Image', 'sage') }}
                        allowedTypes={['image']}
                        accept="image/*"
                        onSelect={onSelectImage}
                    />
                )}
            </section>
        </>
    );
};

export const save = () => null;
```

**Repeating items (cards, FAQ, slides, logos):** do NOT add an array attribute. Create a child block
(`{kebab-name}-item`, registered with `parent: ['{namespace}/{kebab-name}']`, its own RichText/Media, `save: () => null`,
its own PHP class + Blade view) and render it in the parent with
`useInnerBlocksProps({ className: '<same class as Blade wrapper>' }, { allowedBlocks, template, templateLock })`.
The parent's `save` becomes `() => <InnerBlocks.Content />`. Full pattern: `gutenberg-editor-parity` Rule 4.

Rules:
- `save: () => null` — always for leaf blocks, because PHP renders the frontend (`<InnerBlocks.Content />` for parents)
- The canvas renders the **same tags, classes and order** as the Blade view — diff the two before reporting done
- Every visible text = `RichText` with `tagName` = the frontend tag; restrict `allowedFormats`
- Images: `MediaPlaceholder` when empty, `MediaReplaceFlow` in the toolbar when set
- URLs: block toolbar link control — never a sidebar `TextControl`
- Sidebar (`InspectorControls`) = settings only; alt text is the one allowed content-like field
- Only import components you actually use
- `useBlockProps` className = kebab block name (matches Blade root element class)

---

### Step 7 — Write Blade template

**Path:** `resources/views/blocks/{kebab-name}.blade.php`

Take the HTML (generated or provided) and transform it:
- RichText content → `{!! $attrName !!}` — allowed ONLY because the PHP class ran `wp_kses_post()` on it. Every other value (URLs, alt, attributes, settings) uses `{{ }}`
- Plain-text contexts built from RichText (e.g. `aria-label`, `title=""`) → `{{ wp_strip_all_tags($attrName) }}`
- Parent with InnerBlocks → `{!! $innerHtml !!}` inside the same wrapper element the editor uses (children escaped their own views)
- Link opening in a new tab → `@if($ctaNewTab) target="_blank" rel="noopener noreferrer" @endif`
- `href="..."` → `href="{{ $attrUrl }}"`
- `src="..."` → `src="{{ $imageUrl }}"`
- `alt="..."` → `alt="{{ $imageAlt }}"`
- Optional elements (could be empty) → wrap in `@if(!empty($attrName)) ... @endif`
- Keep **all** Tailwind classes and CSS classes exactly as generated
- Do NOT add extra wrapper divs
- Always append `{{ $className ?? '' }}` to the root element's `class` — forwards "Additional CSS class(es)" from the block's Advanced panel to the frontend

**Follow `html-css-js-rules` for markup/style constraints (e.g. the CSS custom property exception for dynamic background images).**

#### Dynamic background image in Blade

```html
{{-- dynamic background image via CSS custom property --}}
<section
    class="{kebab-name} has-bg-image flex ... {{ $className ?? '' }}"
    @if(!empty($bgImageUrl)) style="--{kebab-name}-bg: url('{{ $bgImageUrl }}')" @endif
>
```

This sets only the URL variable — all visual styling (gradients, size, position) lives in the CSS from Step 4.

#### Other example transformations

```html
{{-- original heading (wrapped per skill rule) --}}
<div class="title title-orange">
  <h2>Our Location</h2>
</div>

{{-- blade --}}
@if(!empty($title))
<div class="title title-orange">
  <h2>{!! $title !!}</h2>
</div>
@endif
```

```html
{{-- original paragraph (wrapped per skill rule) --}}
<div class="content content-dark">
  <p>Some description text here.</p>
</div>

{{-- blade --}}
@if(!empty($description))
<div class="content content-dark">
  <p>{!! $description !!}</p>
</div>
@endif
```

```html
{{-- original image --}}
<img
  src="/img/team.jpg"
  alt="Our team"
  class="w-full"
  width="800"
  height="600"
  loading="lazy"
  decoding="async">

{{-- blade --}}
@if(!empty($teamImageUrl))
    <img
      src="{{ $teamImageUrl }}"
      alt="{{ $teamImageAlt }}"
      class="w-full"
      width="800"
      height="600"
      loading="lazy"
      decoding="async">
@endif
```

```html
{{-- original link --}}
<a
  href="/about"
  role="link"
  target="_self"
  aria-label="Learn more about us"
  class="btn btn-orange">Learn More</a>

{{-- blade --}}
@if(!empty($buttonText))
    <a
      href="{{ $buttonUrl }}"
      role="link"
      target="_self"
      aria-label="{{ wp_strip_all_tags($buttonText) }}"
      class="btn btn-orange">{!! $buttonText !!}</a>
@endif
```

---

### Step 8 — Update editor.js

**Path:** `resources/js/editor.js`

Read the file. Find the last `import * as` line. Add new import after it:

```js
import * as {camelName}Block from './editor/{kebab-name}.block';
```

Find the `registerBlockType` section. Add:

```js
  registerBlockType({camelName}Block.name, {
    apiVersion: 3,
    title: {camelName}Block.title,
    category: {camelName}Block.category,
    icon: {camelName}Block.icon,
    attributes: {camelName}Block.attributes,
    edit: {camelName}Block.edit,
    save: {camelName}Block.save,
  });
```

Child blocks of an `InnerBlocks` parent also pass `parent: {camelName}Block.parent` (exported from the child's
`.block.jsx` as `export const parent = ['{namespace}/{parent-kebab-name}'];`).

---

### Step 9 — Update ThemeServiceProvider.php

**Path:** `app/Providers/ThemeServiceProvider.php`

1. Add use statement after existing `use` lines:
```php
use App\Blocks\{StudlyName};
```

2. Add filter inside `register()` method before its closing `}`:
```php
        /**
         * Render `{namespace}/{kebab-name}` block with Blade template
         */
        add_filter('render_block', [new {StudlyName}(), 'render'], 10, 2);
```

---

### Step 9.5 — Visual verify loop (CRITICAL — closes the accuracy gap)

**The old workflow was fire-and-forget: it fetched a Figma screenshot as a loose "reference" and never checked the rendered result. That is why output drifted. Now verify.**

0. **Supply-chain scan BEFORE any npm command** (`security-hardening` B1): `bash "${CLAUDE_PLUGIN_ROOT}/skills/security-hardening/scripts/supply-chain-scan.sh" <theme-dir>`. Exit 1 → STOP, show the findings, do not build.
1. **Build:** run `npm run build` (or `npm run dev`) — must compile clean, no unknown-utility errors.
2. **Render:** view the block on a page (frontend) at the Figma frame's width. Take a screenshot of the rendered block.
3. **Compare** the rendered screenshot against the Step 2 Figma screenshot, side by side. Check:
   - Fonts actually loaded (NOT a system fallback) — if text looks wrong, re-check Step 2.6.
   - Spacing / padding / gap match exactly (no rounding).
   - Font sizes, colors, radius, shadows match.
   - Layout: alignment, column widths, content max-width, wrapping.
   - Responsive: repeat at 1440 / 1024 / 768 against Figma responsive frames.
4. **Fix** every mismatch — adjust the exact token in `_tokens.css` / the `@apply` in `utilities.css`. Never "close enough."
5. **Repeat** steps 1–4 until the render matches Figma.
6. **Editor = frontend** (`gutenberg-editor-parity`): open the block in wp-admin at the same width and screenshot the canvas — it must match the frontend render (theme CSS loaded in the editor iframe). Click-test: every text edits in place (RichText), every image replaces on click, the link edits from the toolbar, the sidebar shows settings only, repeaters are InnerBlocks. Save, reload — no "unexpected or invalid content" warning.
7. **Security done check** (`security-hardening` A5): every attribute sanitized in the PHP class, `{!! !!}` only on `wp_kses_post` values / `$innerHtml`.

Only then report done.

If a mismatch cannot be resolved (e.g. font unavailable, Figma effect not reproducible in CSS), flag it explicitly in the Step 10 report.

---

### Step 10 — Summary report

After all files written AND Step 9.5 verify passes, output:

```
Block created: {kebab-name}
Source: figma-to-HTML

Files written:
  app/Blocks/{StudlyName}.php
  resources/js/editor/{kebab-name}.block.jsx
  resources/views/blocks/{kebab-name}.blade.php

Files updated:
  resources/css/utilities.css  (block section CSS — written once, imported by both entries)
  resources/css/_tokens.css    (only if new tokens added)
  resources/js/editor.js
  app/Providers/ThemeServiceProvider.php

Fonts:
  resources/fonts/{font}.woff2   (downloaded + verified present)

  (Step 3.5 bootstrap files listed separately if this was the first block)

Attributes ({count} total):              edited in            sanitized with
  heroTitle       string    RichText (canvas)       wp_kses_post        "Default from Figma"
  ctaButtonUrl    string    toolbar link            esc_url_raw         ""
  heroImageUrl    string    canvas media            esc_url_raw         ""
  heroImageId     number    canvas media            absint              0
  heroImageAlt    string    sidebar (alt)           sanitize_text_field ""
  variant         string    sidebar (setting)       whitelist           "light"

Verify (Step 9.5):
  Supply-chain scan: clean
  Build: pass
  Visual match vs Figma: pass  (or list unresolved mismatches)
  Editor = frontend + inline editing: pass  (or list what could not be met + why)

Next steps:
  WP Admin → find "{Human Name}" in block inserter
```

---

## Hard rules

- **Follow `html-css-js-rules` for all HTML, CSS, and JS/JSX writing conventions.** This file only covers block-generation workflow, file structure, and Gutenberg/Laravel wiring.
- **Download + verify fonts (Step 2.6) BEFORE build** — a `@font-face` with a missing file is the #1 cause of inaccurate UI. Never ship one.
- **Verify visually (Step 9.5)** — build, screenshot render, diff against Figma, fix, repeat. No fire-and-forget.
- **EXACT Figma values only** — never invent numbers to fill a scale, never snap to the nearest existing token/container. Missing value → add the exact value as a new token.
- **Read real Figma responsive frames** for 1440/1024/768 — only fall back to scaling when no responsive frame exists (and mark it).
- `{namespace}` = the project's block namespace — read it from the project's CLAUDE.md or existing `.block.jsx` files; never invent a new one
- `save: () => null` always — dynamic block, PHP renders frontend (InnerBlocks parents: `() => <InnerBlocks.Content />`)
- PHP class never extends anything — plain class, matches project pattern
- Defaults pulled from actual Figma content — never invent placeholder text
- Each image = three attrs (url + id + alt) — always the triplet
- Notes override auto-detection — user knows their intent better than parser
- **Bootstrap the token system FIRST (Step 3.5)** — if `_tokens.css` is missing, build the token + split-CSS architecture before any block CSS. This is what makes rule-compliance possible.
- **NEVER `[...]` arbitrary values, NEVER font/color/typography utilities in HTML** — the two biggest rule violations. Tokens in `_tokens.css`, styling in CSS via `@apply`, markup limited to the HTML-rule-12 utility whitelist.
- **Block CSS lives in `utilities.css`, written ONCE** — both `app.css` and `editor.css` `@import` it, so editor = frontend automatically. Do NOT hand-duplicate CSS across two files.
- **Editor parity (`gutenberg-editor-parity`)** — canvas = frontend; all visible text is `RichText`; images click-to-replace; URLs in the toolbar; sidebar = settings only; repeaters = `InnerBlocks`
- **Security (`security-hardening`)** — sanitize every attribute in the PHP class; Blade `{{ }}`; `{!! !!}` only on `wp_kses_post` values / `$innerHtml`; background-image URLs from `wp_get_attachment_image_url()`
- **Supply-chain scan before every npm command** — exit 1 = stop and report, never build
- **Use Figma MCP** — always call `get_design_context` first, then `get_screenshot` (keep it as verify target); extract exact colors, typography, spacing, and content from Figma data before writing any HTML
