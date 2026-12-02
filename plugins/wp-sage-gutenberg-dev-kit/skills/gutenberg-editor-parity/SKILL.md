---
name: gutenberg-editor-parity
description: 'MANDATORY rules for every Gutenberg block in a Sage / Radicle / Acorn theme — the editor canvas must look exactly like the frontend and all content is edited directly on the canvas (FSE-style), the way core blocks work. Use whenever creating, editing, reviewing, or fixing a block, including every run of /wp-sage-gutenberg-dev-kit:make-acorn-block and /wp-sage-gutenberg-dev-kit:figma-to-block. Apply automatically, do not wait to be asked.'
---

# Gutenberg Editor Parity — Sage / Acorn blocks (MANDATORY)

**Goal:** in wp-admin a block **looks like the frontend**, and its **content is edited on the canvas by clicking** —
exactly like core blocks in the Site Editor. The sidebar is for settings, never for content.

**Scope:** any Sage / Radicle / Acorn theme (`roots/acorn` in `composer.json`) when a Gutenberg block is created or
edited. Not for Divi, Webflow or non-block work.

**Precedence:** these rules override any older pattern in this toolkit (e.g. "text in a sidebar `TextControl`").
Security rules for the PHP/Blade side are in the `security-hardening` skill — apply both.

---

## Rule 1 — The editor looks like the frontend

- `apiVersion: 3` on every `registerBlockType` (iframed canvas).
- JSX `edit` renders the **same element tree, tags and class names** as the Blade view. Same BEM / Tailwind classes,
  same wrappers, same order. Diff them before reporting done.
- Frontend CSS must load **inside the editor iframe**:
  - Sage 11 default — `block_editor_settings_all` adds `editor.css` to `$settings['styles']`, and `editor.css`
    `@import`s the same split CSS files as `app.css` (`_tokens`, `base`, `component`, `layout`, `utilities`). ✅
  - Or `enqueue_block_assets` (runs in the iframe) / `add_editor_style()` with the Vite build. ✅
  - CSS enqueued only on `enqueue_block_editor_assets` does **NOT** reach the iframe. ❌
  - Verify: DevTools → `iframe[name="editor-canvas"]` → its `<head>` contains the theme stylesheet.
- No editor-only fallback layouts (grey boxes, "field list" previews, `ServerSideRender` of editable content).
- Empty fields show a real `placeholder` prop — never lorem saved into content.

## Rule 2 — Content is edited on the canvas

| Content | Editor component | Notes |
|---|---|---|
| Heading / paragraph / eyebrow / label / button text | `<RichText>` | `tagName` = the frontend tag (`h1`–`h6`, `p`, `span`, `div`) |
| Image | `MediaPlaceholder` when empty; `<img>` + `MediaReplaceFlow` in `BlockControls` when set | click image area to add/replace |
| Link / button URL | `BlockControls` toolbar button → `Popover` + link control | the link control the project already uses |
| Repeating items (cards, FAQ, slides, list rows, logos) | child blocks via `InnerBlocks` | see Rule 4 |

RichText details:
- `allowedFormats` restricted: `['core/bold', 'core/italic', 'core/link']` for body text, `[]` for plain labels/headings.
- Text inside a link or button → `withoutInteractiveFormatting`.
- `identifier` set to the attribute name (keeps toolbar/undo stable).
- Attributes stay `{ type: 'string' }` (HTML string). Dynamic block → no `source`, value lives in the comment delimiter.

```jsx
<RichText
    tagName="h2"
    className="hero__title"
    identifier="title"
    value={title}
    allowedFormats={[]}
    placeholder={__('Add title…', 'sage')}
    onChange={(value) => setAttributes({ title: value })}
/>
```

Image on canvas:

```jsx
<BlockControls group="other">
    {imageUrl && (
        <MediaReplaceFlow
            mediaId={imageId}
            mediaURL={imageUrl}
            allowedTypes={['image']}
            accept="image/*"
            onSelect={(m) => setAttributes({ imageId: m.id, imageUrl: m.url, imageAlt: m.alt })}
            name={__('Replace image', 'sage')}
        />
    )}
</BlockControls>

{imageUrl ? (
    <img className="hero__image" src={imageUrl} alt={imageAlt} />
) : (
    <MediaPlaceholder
        icon="format-image"
        labels={{ title: __('Hero image', 'sage') }}
        allowedTypes={['image']}
        accept="image/*"
        onSelect={(m) => setAttributes({ imageId: m.id, imageUrl: m.url, imageAlt: m.alt })}
    />
)}
```

Link in the toolbar (use the project's existing link control if it has one):

```jsx
const [isLinkOpen, setIsLinkOpen] = useState(false);
const anchorRef = useRef();

<BlockControls group="block">
    <ToolbarButton ref={anchorRef} icon="admin-links" label={__('Link', 'sage')}
        onClick={() => setIsLinkOpen((v) => !v)} isPressed={!!buttonUrl} />
</BlockControls>
{isLinkOpen && (
    <Popover anchor={anchorRef.current} onClose={() => setIsLinkOpen(false)}>
        <LinkControl   /* __experimentalLinkControl on WP versions that don't export it stable */
            value={{ url: buttonUrl, opensInNewTab: buttonNewTab }}
            onChange={({ url, opensInNewTab }) => setAttributes({ buttonUrl: url, buttonNewTab: !!opensInNewTab })}
        />
    </Popover>
)}
```

## Rule 3 — The sidebar holds settings only

`InspectorControls` = layout, variant, background/colour choice, toggles (show/hide), counts, alignment, spacing
preset. **Never** text, headings, paragraphs, button labels, URLs or images. Image **alt text** may stay in the
sidebar (it's metadata, not visible content).

## Rule 4 — Repeated items are InnerBlocks

Cards, FAQ items, slides, team members, logos, list rows → a **child block** inside the parent via `InnerBlocks`.
Never an array attribute edited in the sidebar.

Parent:

```jsx
const innerBlocksProps = useInnerBlocksProps(
    { className: 'cards__grid' },            // same class as the Blade wrapper
    {
        allowedBlocks: ['{namespace}/card'],
        template: [['{namespace}/card'], ['{namespace}/card'], ['{namespace}/card']],
        templateLock: false,                 // 'all' only when the count is fixed by design
        orientation: 'horizontal',           // match the visual layout
    }
);
return <section {...blockProps}><div {...innerBlocksProps} /></section>;

// save: store the children, PHP still renders the wrapper
export const save = () => <InnerBlocks.Content />;
```

Child: registered with `parent: ['{namespace}/cards']`, its own RichText/Media fields, `save: () => null`, its own
PHP class + Blade view.

Parent PHP: `$blockContent` already holds the rendered children (each child went through its own `render_block`
filter → its own escaped Blade view). Pass it as `innerHtml` and print with `{!! $innerHtml !!}`.

`ServerSideRender` only for query-driven output (post loops, taxonomy lists) — never for editable content.

## Rule 5 — Data & safety

- Every attribute declared with `type` + `default`; names identical in JSX, `registerBlockType`, PHP class and Blade.
- PHP block class sanitizes before Blade:
  - RichText HTML → `wp_kses_post()`
  - URL → `esc_url_raw()` (strips `javascript:` etc.)
  - IDs / counts → `absint()`; toggles → `(bool)`; variants → whitelist (`in_array($v, [...], true)`)
  - plain text → `sanitize_text_field()`
- Blade escapes everything with `{{ }}`. `{!! !!}` **only** for values already passed through `wp_kses_post()` or
  for `$innerHtml` built from escaped child views.
- Full checklist: `security-hardening` skill.

```php
return view('blocks.hero', [
    'title'      => wp_kses_post($attrs['title'] ?? 'Default title from design'),
    'buttonText' => wp_kses_post($attrs['buttonText'] ?? 'Learn more'),
    'buttonUrl'  => esc_url_raw($attrs['buttonUrl'] ?? ''),
    'imageId'    => absint($attrs['imageId'] ?? 0),
    'imageUrl'   => esc_url_raw($attrs['imageUrl'] ?? ''),
    'imageAlt'   => sanitize_text_field($attrs['imageAlt'] ?? ''),
    'variant'    => in_array($attrs['variant'] ?? '', ['light', 'dark'], true) ? $attrs['variant'] : 'light',
    // "Additional CSS class(es)" — keep only valid class names
    'extraClass' => implode(' ', array_map('sanitize_html_class',
        preg_split('/\s+/', (string) ($attrs['className'] ?? ''), -1, PREG_SPLIT_NO_EMPTY))),
])->render();
```

---

## Done check — run before reporting a block complete

- [ ] `apiVersion: 3`; editor canvas visually matches the frontend (same tags + classes, theme CSS loaded in the iframe)
- [ ] Every visible text is click-to-edit `RichText` with the correct `tagName`; every image is click-to-replace
- [ ] Links/URLs are edited from the block toolbar
- [ ] Sidebar holds settings only (alt text allowed)
- [ ] Repeating items are `InnerBlocks` child blocks
- [ ] PHP sanitizes every attribute; Blade escapes; `{!! !!}` only on kses'd values / `$innerHtml`
- [ ] `security-hardening` pre-flight passed before `npm run build`
- [ ] `npm run build` passes and the block inserts + reloads with no "unexpected or invalid content" warning

If one requirement cannot be met for a specific block, say which and why in one line — never skip it silently.
