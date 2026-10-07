---
name: apple-health-design
description: Apple Health-inspired dark-mode design system — typography, color, cards, charts, and navigation rules. Use when building or styling any new screen, app, or UI component so it matches this visual language.
---

# Apple Health Design System — Reference for AI Coding Agents

Use this file as the design source of truth for any app being built. When a
choice isn't covered here, default to Apple's Human Interface Guidelines
conventions rather than inventing a new pattern.

## Core Principles

1. **Dark-first.** Pure black (`#000000`) backgrounds, not dark gray. Cards
   sit on near-black surfaces (`#1C1C1E`–`#242426`) for contrast without ever
   using pure white surfaces in dark mode.
2. **Color is functional, not decorative.** Every category/metric gets ONE
   consistent color used everywhere it appears (icon, chart line, progress
   bar, badge). Never reuse a category's color for a different category.
3. **Big, bold, rounded numbers.** Primary statistics use SF Rounded (or the
   nearest system rounded font), bold, large (28–56pt depending on context).
   This is the single most recognizable trait — a plain sans-serif number
   instantly looks less premium.
4. **Generous rounding.** Corner radius scales with element size:
   - Small icon badges: fully circular
   - Standard cards/rows: 16–20pt, `continuous` corner style (never the
     sharper default style — continuous corners are what make Apple's UI
     feel soft rather than boxy)
   - Large category tiles: 24–28pt
   - Tab bars / pills: fully rounded (capsule)
5. **Content, not chrome.** Titles live inside scrollable content as custom
   text, not as a system "large title" that auto-collapses — this avoids
   collision with custom toolbar buttons and gives full control over how
   the header behaves while scrolling.

## Typography

| Use | Font | Weight | Size |
|---|---|---|---|
| Screen title (in-content, not nav bar) | Rounded | Bold | 34pt |
| Section header | System | Bold | 20–22pt |
| Primary stat number | Rounded | Bold | 28–56pt (scale with importance) |
| Stat unit label | System | Regular | 15–17pt, secondary color |
| Card title | System | Semibold | 15–17pt |
| Body / description | System | Regular | 15–17pt |
| Caption / timestamp | System | Regular | 12–13pt, tertiary color |

## Color System

Each functional category gets a distinct hue. Suggested mapping (adapt names
to your app's own categories, but keep the *pattern* — one hue per category,
used consistently):

- Red/Pink: primary "vital" or urgent metric
- Orange: energy/activity/fire-related metrics
- Green: nutrition/growth/positive metrics
- Blue: hydration/calm/informational metrics
- Purple/Indigo: rest/recovery/secondary metrics
- Teal/Cyan: secondary informational metrics

For category **tiles** (large grid buttons), use a diagonal gradient of the
category color (e.g., orange → red) rather than a flat fill — this is what
makes the Browse grid feel vibrant rather than flat. Icon on a gradient tile
is a dark/black silhouette, not colored — the gradient itself carries the
color.

For **icon badges** inside cards/rows (small, ~30–40pt circle), use a
LOW-OPACITY fill of the category color (12–20% opacity) with the icon in the
FULL-opacity version of that same color on top. This is a distinct pattern
from the gradient tiles — reserve gradients for large tappable tiles only.

## Cards & Rows

- Standard card: rounded rect, continuous corners, one consistent background
  color regardless of content, generous internal padding (14–18pt).
- Card header row: icon badge (leading) + title (bold) + trailing metadata
  (timestamp, value, or chevron).
- A divider line separates a card's header from its body content when both
  are present (e.g., description text above, chart below).
- Empty/no-data states are stated plainly in bold, not italicized or
  greyed into invisibility — "No Data" as its own bold line, not a subtle
  placeholder.
- List-style navigation rows (e.g., "Show All X") are full-width rounded
  capsule/pill shapes with icon + label + trailing chevron — visually
  distinct from data cards (which are rectangular with softer rounding).

## Charts & Statistics

- Every chart has a legend ABOVE it: colored dot + label + the specific
  number/percentage for that series, laid out horizontally.
- Line charts: smooth (not jagged/linear-only) lines, a filled dot at the
  most recent/current data point, sparse axis labels (start date and "Today"
  only — not every tick labeled).
- Comparison charts (e.g., today vs. average): two lines, each labeled with
  its own color-matched number above the chart, not just in a legend key.
- Bar charts: an overlaid horizontal reference/average line drawn across the
  bars in a contrasting accent color, with the axis labeled by short
  single-letter day abbreviations, not full day names.
- A "reference limit" or "goal" line, when relevant, is visually distinct
  (dashed or a different color) from the actual data series.

## Navigation

- Tab bar: floating capsule/pill shape (not full-width, not touching screen
  edges), semi-transparent/blurred background, icon + label per tab, active
  tab shown in its accent color while inactive tabs stay neutral gray.
- Screen header: small persistent elements (profile photo, icon buttons) at
  the very top, with the actual large title living just below as regular
  scrollable content — never as a system large-title that competes with
  custom buttons for space during scroll transitions.
- Category grids use 2 columns of large, tappable, color-gradient tiles
  rather than a plain list, when the destination screens are peer categories
  (not a hierarchy).

## Promotional / Upsell Cards

- Distinct visual treatment from data cards: a colorful illustrative graphic
  (not a flat SF Symbol) paired with a bold headline, short description, and
  a solid rounded pill call-to-action button in a single accent color (blue
  is Apple's default here).

## What NOT to do

- Don't use flat, single-color icons with no badge/circle behind them in
  card rows — always give icons a colored circular background.
- Don't let a system large title's collapse animation overlap custom
  toolbar buttons — build titles manually inside scroll content instead.
- Don't use sharp/default corner style — always specify continuous corners.
- Don't show charts without a legend or without labeling what "today" vs
  "average"/"limit" represents.
- Don't make empty states look broken or accidental — state "No Data"
  plainly and confidently, matching the same typographic weight as filled
  states.
