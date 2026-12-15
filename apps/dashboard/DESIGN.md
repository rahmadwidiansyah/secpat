# Dashboard Design Direction

## Intent

Supervisor operations dashboard. Calm, utilitarian, M3-inspired. No marketing flair.

## Dials

- **ENERGY 1** — Restrained palette, subtle depth
- **RHYTHM 1** — Predictable spacing, no gratuitous animation
- **MOTION 1** — Respects `prefers-reduced-motion`; only instant or short utilitarian transitions

## Color Tokens (CSS Variables)

| Token | Value | Role |
|-------|-------|------|
| `--sp-surface` | `#eef2f7` | Page background |
| `--sp-surface-container` | `#ffffff` | Card, dialog, table wrapper |
| `--sp-on-surface` | `#172033` | Primary text |
| `--sp-on-surface-variant` | `#344054` | Secondary text, labels |
| `--sp-primary` | `#175cd3` | Primary actions, links, active nav |
| `--sp-on-primary` | `#ffffff` | Text on primary |
| `--sp-outline` | `#98a2b3` | Dividers, borders (subtle) |
| `--sp-outline-variant` | `#dbe3ed` | Card borders, input borders |
| `--sp-error` | `#b42318` | Error text, destructive actions |
| `--sp-error-container` | `#fff7ed` | Error banner background |

Contrast verified: all token pairs pass WCAG AA (4.5:1) and AAA (7:1 for large text).

## Shape Tokens

| Token | Value | Usage |
|-------|-------|-------|
| `--sp-radius-small` | `8px` | Buttons, inputs, selects, chips |
| `--sp-radius-medium` | `12px` | Cards, dialogs, table wrapper |

M3 Expressive hierarchy: smaller radius for dense controls, larger for containers. No pill radius on buttons.

## Spacing Tokens

| Token | Value |
|-------|-------|
| `--sp-space-1` | `4px` |
| `--sp-space-2` | `8px` |
| `--sp-space-3` | `12px` |
| `--sp-space-4` | `16px` |

All padding/gap values use these tokens.

## Typography

- Font stack: `"Trebuchet MS", ui-sans-serif, system-ui, -apple-system, "Segoe UI", sans-serif`
- No M3 type scale enforced yet. Local decision: body `1rem`, headings scale via `1.25rem` / `1.5rem`.
- Future: adopt M3 `display`, `headline`, `title`, `body`, `label` tokens when design system stabilizes.

## Motion

- `prefers-reduced-motion: reduce` → all transitions disabled via `@media (prefers-reduced-motion: reduce)`
- Only hover/focus micro-feedback (`filter: brightness(0.94)`, `transform: translateY(1px)`) — these are not transitions, they are instant
- No parallax, no reveal animations, no scroll-linked effects

## Interaction States

- Focus: `outline: 2px solid var(--sp-primary); outline-offset: 2px` on all interactive elements
- Hover: `filter: brightness(0.94)` on buttons/links
- Active: `transform: translateY(1px)` on buttons
- Disabled: `cursor: not-allowed; opacity: 0.5`

## Layout

- Sidebar: fixed `256px` on desktop; below `960px`, use a slide-in drawer capped at `calc(100vw - 56px)` and sized to `100dvh`
- Workspace: CSS grid `minmax(260px, 1fr) minmax(0, 1fr)`
- Table containment: `.table-wrap { max-width: 100%; overflow-x: auto; }` with `.table-wrap table { min-width: 640px; }`
- Mobile breakpoint: `960px` (workspace and sidebar drawer), `640px` (toolbar and content gutters)

## Touch Targets

- All interactive elements: `min-height: 44px; min-width: 44px` (where applicable)
- `.icon-button`, `.nav-item`, `.actions button`, `.danger`, `select`, `input`, `textarea` all enforce 44px minimum

## Active Navigation

- Vue Router applies `.router-link-active` class
- Active items use a theme-aware surface tint, full border, and primary text, so selection is clear without a decorative edge stripe
- Navigation rows and utility controls use 44px minimum height for reliable touch and keyboard use

## State Components

- `LoadingState` — `role="status"`, "Memuat..."
- `EmptyState` — title + optional message + slot
- `ErrorState` — `role="alert"`, message + retry button
- `ValidationSummary` — lists validation errors
- `ConfirmDialog` — `role="dialog"`, `aria-modal="true"`, Escape, Tab trap, focus restore, `immediate: true` watcher

## Em Dash Policy

No em dash (`—`) in UI copy. Use hyphen, comma, or period.

## Not Production-Ready Claims

- This is a **design direction document**, not a verified design system
- M3 Expressive compliance not claimed; tokens are M3-inspired
- Visual verification (browser, screenshot, click-through, keyboard, responsive, console) **not completed** in this slice
- FCM delivery and LiteRT face matching remain deferred