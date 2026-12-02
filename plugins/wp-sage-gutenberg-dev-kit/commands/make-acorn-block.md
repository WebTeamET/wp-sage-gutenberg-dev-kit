---
description: Scaffold a dynamic Gutenberg block (PHP class + Blade view + JSX editor + CSS) from raw HTML and notes
---

# Make Acorn Block — AI-Powered Dynamic Block Generator

Generate a fully dynamic Gutenberg block from real HTML + optional notes.

## Usage

```
/make-acorn-block
```

No arguments needed. Claude collects inputs interactively.

---

## Instructions

### Step 0 — Collect inputs

The user invoked this command with arguments: `$ARGUMENTS`

**Parse arguments for:**
- Block name (kebab-case slug, e.g. `hero-section`)
- HTML markup (anything between `<` and `>` tags)
- Notes (anything after "Notes:" or "Note:")

**If block name is missing** → ask: "Block slug? (kebab-case, e.g. `hero-section`)"
**If HTML is missing** → ask: "Paste the full HTML section for this block."
**If notes absent** → that's fine, proceed without.

Wait for user to provide missing inputs before proceeding. Collect all three (name, HTML, notes) before writing any file.

---

### Step 1 — Derive name variants

From the kebab-case block name:
- `kebabName` = `hero-section`
- `studlyName` = `HeroSection`
- `camelName` = `heroSection`
- `humanName` = `Hero Section`

---

### Step 2 — Analyze HTML → define attributes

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
| Background image in `style="background-image: url(...)"` | Same triplet | `MediaReplaceFlow` in block toolbar | |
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
- Extract **exact text / URL / src** from the HTML as the default value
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

### Step 3 — Write PHP Block class

**Path:** `app/Blocks/{StudlyName}.php`

Pattern (match existing project blocks exactly — no `extends Block`):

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
        return view('blocks.{kebab-name}', [
            // RichText (HTML string), default = value from HTML
            'heroTitle'      => wp_kses_post($attrs['heroTitle'] ?? 'Default title from HTML'),
            'ctaButtonText'  => wp_kses_post($attrs['ctaButtonText'] ?? 'Default label from HTML'),
            // URL
            'ctaButtonUrl'   => esc_url_raw($attrs['ctaButtonUrl'] ?? ''),
            // image triplet:
            'heroImageUrl'   => esc_url_raw($attrs['heroImageUrl'] ?? ''),
            'heroImageId'    => absint($attrs['heroImageId'] ?? 0),
            'heroImageAlt'   => sanitize_text_field($attrs['heroImageAlt'] ?? ''),
            // settings: toggles → bool, variants → whitelist
            'showButton'     => (bool) ($attrs['showButton'] ?? true),
            'variant'        => in_array($attrs['variant'] ?? '', ['light', 'dark'], true) ? $attrs['variant'] : 'light',
            // parent blocks with InnerBlocks only: rendered children (each child escaped its own view)
            // 'innerHtml'   => $blockContent,
            // always include — "Additional CSS class(es)" from WP sidebar, valid class names only
            'extraClass'     => implode(' ', array_map('sanitize_html_class',
                preg_split('/\s+/', (string) ($attrs['className'] ?? ''), -1, PREG_SPLIT_NO_EMPTY))),
        ])->render();
    }
}
```

Rules:
- `blockName` check uses `{namespace}/{kebab-name}` — match namespace from existing project blocks
- Pass **every** attribute with its default as fallback, **sanitized by type**: RichText → `wp_kses_post`, URL → `esc_url_raw`, ID/number → `absint`, toggle → `(bool)`, select/variant → whitelist, plain text → `sanitize_text_field`
- Always pass `extraClass` built from `$attrs['className']` — WordPress stores "Additional CSS class(es)" here
- Parent block with `InnerBlocks` → pass `'innerHtml' => $blockContent`
- Use `->render()` at the end of the view() call

---

### Step 4 — Write JSX editor file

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

### Step 5 — Write Blade template

**Path:** `resources/views/blocks/{kebab-name}.blade.php`

Take the **original HTML** and transform it:
- RichText content → `{!! $attrName !!}` — allowed ONLY because the PHP class ran `wp_kses_post()` on it. Every other value (URLs, alt, attributes, settings) uses `{{ }}`
- Plain-text contexts built from RichText (e.g. `aria-label`, `title=""`) → `{{ wp_strip_all_tags($attrName) }}`
- Parent with InnerBlocks → `{!! $innerHtml !!}` inside the same wrapper element the editor uses (children escaped their own views)
- Link opening in a new tab → `@if($ctaNewTab) target="_blank" rel="noopener noreferrer" @endif`
- `href="..."` → `href="{{ $attrUrl }}"`
- `src="..."` → `src="{{ $imageUrl }}"`
- `alt="..."` → `alt="{{ $imageAlt }}"`
- Optional elements (could be empty) → wrap in `@if(!empty($attrName)) ... @endif`
- Keep **all** CSS classes, data attributes, aria attributes exactly as in original HTML
- Do NOT add extra wrapper divs
- **Always** append `{{ !empty($extraClass) ? ' ' . $extraClass : '' }}` inside the `class="..."` of the outermost element — this applies the WP "Additional CSS class(es)" field

Example transformation:
```html
<!-- original -->
<h4>WHO WE ARE</h4>

<!-- blade -->
 @if(!empty($preTitle))
<h4>{!! $preTitle !!}</h4>
@endif
```

```html
<!-- original -->
<img src="/img/team.jpg" alt="Our team">

<!-- blade -->
@if(!empty($teamImageUrl))
    <img src="{{ $teamImageUrl }}" alt="{{ $teamImageAlt }}">
@endif
```

```html
<!-- original -->
<a href="/about" class="btn-yellow">Our Model</a>

<!-- blade -->
@if(!empty($buttonText))
    <a href="{{ $buttonUrl }}" class="btn-yellow">{!! $buttonText !!}</a>
@endif
```

```html
<!-- original outer wrapper -->
<section class="hero-banner">

<!-- blade — extraClass always appended to outermost element -->
<section class="hero-banner{{ !empty($extraClass) ? ' ' . $extraClass : '' }}">
```

---

### Step 6 — Update editor.js

**Path:** `resources/js/editor.js`

Read the file. Find the last `import * as` line. Add new import after it:

```js
import * as {camelName}Block from "./editor/{kebab-name}.block";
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

### Step 7 — Update ThemeServiceProvider.php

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

### Step 7.5 — Security pre-flight, build, editor-parity check (MANDATORY)

1. **Supply-chain scan BEFORE any npm command** (`security-hardening` B1):
   `bash "${CLAUDE_PLUGIN_ROOT}/skills/security-hardening/scripts/supply-chain-scan.sh" <theme-dir>`
   Exit 1 → STOP, show the findings, do not run npm.
2. **Build:** `npm run build` — must pass.
3. **Editor-parity done check** (`gutenberg-editor-parity`): canvas = frontend (same tags/classes, CSS in the iframe),
   all text is RichText, images click-to-replace, URLs in the toolbar, sidebar = settings only, repeaters =
   InnerBlocks, block inserts + reloads with no "unexpected or invalid content" warning.
4. **Security done check** (`security-hardening` A5): every attribute sanitized in PHP, `{!! !!}` only on
   `wp_kses_post` values / `$innerHtml`.

If any item cannot be met, say which and why in one line in the report.

---

### Step 8 — Summary report

After all files written AND Step 7.5 passes, output:

```
Block created: {kebab-name}

Files written:
  app/Blocks/{StudlyName}.php
  resources/js/editor/{kebab-name}.block.jsx
  resources/views/blocks/{kebab-name}.blade.php

Files updated:
  resources/js/editor.js
  app/Providers/ThemeServiceProvider.php

Attributes ({count} total):              edited in            sanitized with
  heroTitle       string    RichText (canvas)       wp_kses_post        "Default from HTML"
  ctaButtonUrl    string    toolbar link            esc_url_raw         ""
  heroImageUrl    string    canvas media            esc_url_raw         ""
  heroImageId     number    canvas media            absint              0
  heroImageAlt    string    sidebar (alt)           sanitize_text_field ""
  variant         string    sidebar (setting)       whitelist           "light"

Checks (Step 7.5):
  Supply-chain scan: clean
  Build: pass
  Editor parity: pass  (or list what could not be met + why)

Next steps:
  WP Admin → find "{Human Name}" in block inserter
```

---

## Hard rules

- `{namespace}` = the project's block namespace — read it from the project's CLAUDE.md or existing `.block.jsx` files; never invent a new one
- `save: () => null` always — dynamic block, PHP renders frontend (InnerBlocks parents: `() => <InnerBlocks.Content />`)
- PHP class never extends anything — plain class, matches project pattern
- Defaults pulled from actual HTML content — never invent placeholder text
- Keep all original CSS classes in Blade — do not strip or modify
- Remove unused JS imports — only import what's used
- Each image = three attrs (url + id + alt) — always the triplet
- Notes override auto-detection — user knows their intent better than HTML parser
- Always pass `extraClass` (sanitized `$attrs['className']`, see Step 3) in every PHP block's view() call
- Always append `{{ !empty($extraClass) ? ' ' . $extraClass : '' }}` to the outermost element's class in every Blade template — this wires up WP's "Additional CSS class(es)" sidebar field
- **Editor parity (`gutenberg-editor-parity`)** — canvas = frontend; all visible text is `RichText`; images click-to-replace; URLs in the toolbar; sidebar = settings only; repeaters = `InnerBlocks`
- **Security (`security-hardening`)** — sanitize every attribute in the PHP class; Blade `{{ }}`; `{!! !!}` only on `wp_kses_post` values / `$innerHtml`
- **Supply-chain scan before every npm command** — exit 1 = stop and report, never build
