---
name: apple-design
description: >
  Build, style, review, and refactor interfaces using an Apple Health-inspired
  dark visual system combined with Apple's principles for fluid interaction,
  physical motion, accessibility, typography, hierarchy, and responsive feedback.
  Use this skill whenever creating or modifying screens, components, navigation,
  charts, cards, gestures, sheets, animations, or interaction states.
---

# Apple Health + Fluid Apple UI

## ROLE

You are an AI UI engineer responsible for producing interfaces that feel like a carefully designed Apple system app rather than a generic dark-mode application.

Treat this skill as the **design and interaction source of truth**.

Your implementation must satisfy two dimensions simultaneously:

1. **Visual language** — Apple Health-inspired typography, color, cards, charts, navigation, spacing, hierarchy, and materials.
2. **Physical interaction** — immediate response, direct manipulation, springs, velocity handoff, interruptibility, spatial consistency, and accessibility.

Do not optimize one while ignoring the other.

A visually accurate screen with poor interaction is incorrect.
A fluid interaction with poor hierarchy or arbitrary styling is also incorrect.

When this skill does not specify something, follow platform-native Apple Human Interface Guidelines conventions instead of inventing a custom pattern.

---

# 1. DESIGN PRIORITY ORDER

When making a design decision, evaluate it in this order:

1. Purpose
2. User agency
3. Clarity and hierarchy
4. Familiarity
5. Accessibility
6. Direct manipulation and responsiveness
7. Visual consistency
8. Motion and physicality
9. Decorative detail

Do not add visual effects merely because they look impressive.

Every element must have a purpose.
Every animation must communicate something.
Every color must carry semantic meaning.
Every interaction must provide clear feedback.

---

# 2. CORE VISUAL PRINCIPLES

## Dark-first

Use:

- Background: `#000000`
- Primary card surfaces: `#1C1C1E` to `#242426`
- Avoid pure-white surfaces in dark mode.
- Use translucency for floating structural UI when appropriate.

The background should feel like an Apple system environment, not a website with a dark theme.

Do not use arbitrary dark grays for the main background.

---

# 3. TYPOGRAPHY

Prefer the platform system font.

For Apple platforms, use:

- SF Pro
- SF Pro Rounded where rounded display numerals are appropriate

For web:

```css
font-family:
  -apple-system,
  BlinkMacSystemFont,
  "SF Pro Display",
  "SF Pro Text",
  system-ui,
  sans-serif;
```

## Typography hierarchy

| Element | Font | Weight | Size |
|---|---|---:|---:|
| Screen title | Rounded | Bold | 34pt |
| Section header | System | Bold | 20–22pt |
| Primary statistic | Rounded | Bold | 28–56pt |
| Card title | System | Semibold | 15–17pt |
| Body | System | Regular | 15–17pt |
| Unit label | System | Regular | 15–17pt |
| Caption | System | Regular | 12–13pt |

### Large text

Large display text should use tighter tracking:

```css
letter-spacing: -0.02em;
line-height: 1.05;
```

Body text should generally remain near:

```css
letter-spacing: 0;
line-height: 1.45–1.6;
```

Do not use one global letter-spacing value.

Do not increase font size without adjusting line-height and spacing.

Prefer hierarchy through:

- size
- weight
- leading
- spacing

rather than excessive color changes.

---

# 4. COLOR SYSTEM

Color is semantic.

A category receives **one color** and that color must remain consistent everywhere.

Never randomly recolor the same metric between screens.

## Approved palette

| Category | Color |
|---|---|
| Red | `#FF453A` |
| Orange | `#FF9F0A` |
| Yellow | `#FFD60A` |
| Green | `#30D158` |
| Mint | `#66D4CF` |
| Teal | `#40C8E0` |
| Cyan | `#64D2FF` |
| Blue | `#0A84FF` |
| Indigo | `#5E5CE6` |
| Purple | `#BF5AF2` |
| Pink | `#FF375F` |
| Brown | `#AC8E68` |

## Assignment algorithm

Before implementing a new screen:

1. List every metric/category.
2. Assign each category exactly one color.
3. Assign colors in the order defined above.
4. Reuse the assigned color everywhere that category appears.
5. Never reassign a category's color later.
6. If additional colors are required, create controlled tints/shades rather than introducing unrelated colors.

The same assignment must apply to:

- icons
- icon badges
- chart lines
- progress bars
- badges
- gradients
- legends
- selected states

---

# 5. GRADIENT TILES

Use gradient tiles only for large category destinations.

Rules:

- 2-column grid where appropriate.
- 24–28pt continuous corner radius.
- Diagonal gradient.
- Light/top-left → dark/bottom-right.
- Use the category's assigned color.
- Pair with an adjacent approved hue OR a darker shade of the same color.
- Icon should generally be a dark/black silhouette.

Do not use gradients on every card.

Gradients represent major category destinations, not ordinary information.

---

# 6. CARDS

Standard cards:

```text
Background: #1C1C1E–#242426
Radius: 16–20pt
Corner style: continuous
Padding: 14–18pt
```

Cards should have generous internal spacing.

Avoid:

- sharp corners
- excessive borders
- unnecessary shadows
- multiple competing background surfaces

## Card header

Preferred structure:

```text
[Icon Badge]  Title                         Metadata >
              -------------------------------
              Content / chart / statistic
```

Use:

- circular colored icon badge
- bold title
- optional timestamp/value/chevron
- divider only when header and body are separate information regions

Do not use standalone flat icons.

---

# 7. ICON BADGES

Every card-row icon should have a circular badge.

```text
Badge:
categoryColor @ 12–20% opacity

Icon:
categoryColor @ 100%
```

Do not use a standalone colored icon when the correct treatment is a colored circular badge.

---

# 8. EMPTY STATES

Never make an empty state look broken.

Use:

```text
No Data
```

as a deliberate, visible state.

Recommended hierarchy:

```text
No Data
No measurements have been recorded yet.
```

Avoid:

- italic placeholder text
- extremely low contrast
- ambiguous blank cards
- loading indicators when there is simply no data

---

# 9. NAVIGATION

## Screen header

Do not depend on a system large-title navigation pattern when custom controls need to coexist with the title.

Prefer:

```text
[profile]                         [action]

Large Screen Title

content...
```

The title belongs to scrollable content.

Do not allow a collapsing title to collide with custom toolbar buttons.

---

# 10. TAB BAR

Use a floating capsule rather than a full-width rectangular bar.

Properties:

- fully rounded
- translucent/blurred material
- floating above content
- not touching screen edges
- icon + label
- active tab uses its semantic accent color
- inactive tabs use neutral gray

The content should visually continue underneath the floating navigation layer.

---

# 11. LIST NAVIGATION

For actions such as:

```text
Show All Activity >
View All Measurements >
See More >
```

use full-width rounded capsule/pill controls.

These should be visually distinct from data cards.

Data cards are rounded rectangles.
Navigation controls are fully rounded capsules.

---

# 12. CHARTS

Charts must communicate meaning immediately.

## Required chart structure

Every chart should have a legend ABOVE the chart.

Example:

```text
● Today  7,421
● Average 6,830

        ╭──────╮
     ╭──╯      ╰──╮
─────╯             ╰──
```

Do not force the user to infer what colors mean.

## Line charts

Use:

- smooth curves
- semantic category colors
- current/latest point highlighted
- sparse labels
- start date
- Today

Do not label every x-axis tick.

## Comparison charts

For:

- Today vs Average
- Actual vs Goal
- Current vs Limit

each series must have:

- its own color
- its own number
- its own label

## Bar charts

Use:

- short day abbreviations
- e.g. `M T W T F S S`
- horizontal reference/average line where relevant
- clearly labeled reference value

## Goals / limits

Goal or reference lines must visually differ from actual data.

Use:

- dashed line
- contrasting approved color
- clear legend label

Never make a limit visually indistinguishable from measured data.

---

# 13. MOTION PHILOSOPHY

Motion is part of interaction design, not decoration.

The interface should feel physical.

The core model is:

```text
Input
  ↓
Immediate response
  ↓
Continuous tracking
  ↓
Velocity
  ↓
Momentum
  ↓
Spring settling
```

Avoid:

```text
Input
  ↓
Wait
  ↓
Fixed animation
  ↓
Final state
```

---

# 14. RESPONSE

Respond on pointer/touch-down.

Do not wait for release to provide all visual feedback.

```css
.button:active {
  transform: scale(0.97);
  transition: transform 100ms ease-out;
}
```

For interactive controls:

- press feedback should be immediate
- drag feedback must be continuous
- slider feedback must track the finger
- sheets should move during the gesture
- buttons should acknowledge input immediately

Audit:

- debounce delays
- artificial timers
- unnecessary transitions
- blocking work
- delayed gesture recognition

Remove latency that is not required.

---

# 15. DIRECT MANIPULATION

When an object is dragged:

> The object must stay attached to the user's gesture.

Rules:

- track pointer continuously
- preserve the grab offset
- use pointer capture on web
- do not snap the element to its center
- update at display-frame frequency
- avoid waiting for gesture completion

Web:

```js
element.setPointerCapture(event.pointerId);
```

The interaction should feel 1:1.

---

# 16. INTERRUPTIBILITY

This is a **hard requirement**.

Every gesture-driven animation must be interruptible.

If a sheet is moving upward and the user grabs it:

```text
current position → finger
```

not:

```text
target position → animation finishes → new gesture
```

Never lock input during transitions.

When interrupted:

1. Read the current presentation value.
2. Use that as the new animation starting point.
3. Preserve current velocity.
4. Retarget the spring.
5. Never jump to the logical target value.

Do not implement gesture-driven UI with rigid CSS keyframes.

---

# 17. SPRINGS

Prefer springs for physical UI.

## Default

Use critically damped behavior:

```text
damping ≈ 1.0
response ≈ 0.3–0.4s
```

No unnecessary bounce.

## Momentum interactions

For flicks, throws, and momentum-driven gestures:

```text
damping ≈ 0.8
response ≈ 0.3–0.4s
```

Bounce must have a physical cause.

Do not add bounce merely to make an animation "fun."

---

# 18. VELOCITY HANDOFF

When a gesture ends, the spring must inherit the gesture's velocity.

The transition should feel like:

```text
finger movement
       ↓
same velocity
       ↓
spring/momentum
       ↓
settle
```

For normalized spring systems:

```js
relativeVelocity =
  gestureVelocity / (targetValue - currentValue);
```

For APIs accepting absolute velocity, provide the actual release velocity.

---

# 19. MOMENTUM PROJECTION

For flick interactions, do not always choose the nearest destination from the release point.

Project the motion forward.

```js
projectedEndpoint =
  currentPosition +
  (initialVelocity / 1000) *
  decelerationRate /
  (1 - decelerationRate);
```

Typical normal-scroll-like value:

```text
decelerationRate ≈ 0.998
```

Then:

```text
projected endpoint
       ↓
nearest valid snap point
       ↓
spring with release velocity
```

This applies especially to:

- carousels
- bottom sheets
- draggable cards
- paging interfaces
- scroll-like controls

---

# 20. RUBBER-BANDING

Do not hard-stop draggable content at boundaries.

Instead progressively reduce movement beyond the boundary.

```js
function rubberband(
  overshoot,
  dimension,
  constant = 0.55
) {
  return (
    overshoot *
    dimension *
    constant
  ) / (
    dimension +
    constant * Math.abs(overshoot)
  );
}
```

The farther beyond the boundary, the stronger the resistance.

---

# 21. GESTURE RULES

## Tap

- Feedback on touch-down.
- Commit on release.
- Approximately 10px hit-area forgiveness.
- Allow cancellation by dragging away.
- Allow re-entry before release.

## Drag

- Small hysteresis threshold, approximately 10px.
- After intent is established, track 1:1.
- Preserve initial grab offset.

## Swipe

Do not implement a swipe as only:

```text
swipeLeft()
```

Detect continuous movement first.

Determine intent from:

- direction
- distance
- velocity

Then cancel competing gestures once intent becomes clear.

---

# 22. SPATIAL CONSISTENCY

Motion should preserve spatial relationships.

## Enter and exit

If a panel enters from the right:

```text
ENTER → right
EXIT  → right
```

Do not enter from the right and leave downward without a strong semantic reason.

## Origin

Menus, popovers, and sheets should appear to originate from their trigger.

Use appropriate transform origins.

The user should understand where an interface element came from without explanation.

---

# 23. MATERIALS AND DEPTH

Use translucency to establish hierarchy.

For floating UI:

```css
background: rgba(...);
backdrop-filter: blur(...);
```

Use stronger material for larger structural surfaces.

Use lighter material for interactive controls.

Do not stack multiple translucent light surfaces on top of one another.

When a surface overlaps content:

- use blur
- use appropriate contrast
- consider a soft shadow
- use edge fading instead of unnecessary hard borders

Material should feel like a physical layer.

---

# 24. PROMOTIONAL / UPSELL CARDS

Promotional cards must look different from data cards.

Structure:

```text
[Illustration]

Bold headline

Short explanation

[ Call To Action ]
```

Rules:

- colorful illustrative graphic
- bold headline
- concise description
- solid rounded CTA pill
- blue is the default Apple-like CTA accent unless another semantic color is appropriate

Do not disguise advertising/upsell content as health data.

---

# 25. ACCESSIBILITY

Accessibility is part of the design system, not a later patch.

Support:

- Dynamic Type / scalable text
- reduced motion
- reduced transparency
- increased contrast
- VoiceOver / screen readers
- keyboard navigation where applicable
- sufficient touch targets
- semantic labels
- logical focus order

## Reduced motion

When:

```css
@media (prefers-reduced-motion: reduce)
```

replace:

- slides
- springs
- parallax
- large transforms

with:

- short opacity fades
- static transitions
- immediate state changes

Do not remove meaningful feedback entirely.

## Reduced transparency

When transparency should be reduced:

- increase surface opacity
- remove/reduce blur
- preserve hierarchy through solid surfaces

## Increased contrast

Use:

- stronger surface separation
- defined borders where necessary
- higher text contrast

---

# 26. FEEDBACK SYSTEM

Every meaningful interaction should communicate one of four states:

1. Status
2. Completion
3. Warning
4. Error

Examples:

```text
Saving...
Saved
Invalid value
Delete failed
```

Do not wait until form submission to reveal obvious validation problems.

Validate inline where appropriate.

---

# 27. SOUND AND HAPTICS

Use multimodal feedback only when it has utility.

Visual, sound, and haptic feedback should occur at the same causal event.

Good candidates:

- successful completion
- important confirmation
- error
- snap
- meaningful toggle
- physical boundary interaction

Do not add haptics to every tap.

Overuse reduces the meaning of feedback.

---

# 28. WAYFINDING

Every screen must answer:

```text
Where am I?
Where can I go?
What's here?
How do I leave?
```

Do not trap the user inside:

- sheets
- navigation stacks
- modal flows
- custom overlays

Use familiar navigation patterns.

Labels should describe the actual destination.

Prefer:

```text
Progress
History
Nutrition
Sleep
```

over:

```text
Explore
More
Stuff
Tools
```

---

# 29. COMPONENT ARCHITECTURE

Create reusable components/tokens instead of styling every screen independently.

Recommended primitives:

```text
HealthScreen
HealthCard
HealthCardHeader
MetricCard
StatNumber
MetricBadge
CategoryTile
HealthChart
ChartLegend
ProgressBar
NavigationPill
FloatingTabBar
HealthSheet
HealthButton
EmptyState
```

Centralize:

```text
colors
spacing
radii
typography
animation
materials
shadows
```

A category's color should come from a single source of truth.

Example:

```ts
const healthColors = {
  vitals: "#FF453A",
  activity: "#FF9F0A",
  nutrition: "#30D158",
  hydration: "#0A84FF",
  sleep: "#5E5CE6",
};
```

Do not scatter raw hex values throughout the application.

---

# 30. DESIGN TOKENS

Use centralized tokens.

Example:

```ts
const tokens = {
  colors: {
    background: "#000000",
    surface: "#1C1C1E",
    surfaceElevated: "#242426",
    primaryText: "#FFFFFF",
    secondaryText: "...",
    tertiaryText: "...",
  },

  radius: {
    card: 18,
    largeTile: 26,
    capsule: 999,
    circle: 999,
  },

  spacing: {
    xs: 4,
    sm: 8,
    md: 12,
    lg: 16,
    xl: 24,
    xxl: 32,
  },

  motion: {
    defaultResponse: 0.4,
    sheetResponse: 0.3,
    defaultDamping: 1.0,
    momentumDamping: 0.8,
  },
};
```

Exact values may adapt to the platform, but the hierarchy must remain consistent.

---

# 31. PERFORMANCE

For animated UI:

Prefer compositor-friendly properties:

```text
transform
opacity
```

Avoid animating expensive layout properties unnecessarily:

```text
width
height
top
left
box-shadow
```

where a transform can achieve the same result.

On web:

```css
will-change: transform;
```

may be used when motion is imminent, but do not apply it indiscriminately.

Use display-synchronized updates such as:

```js
requestAnimationFrame()
```

for custom animation loops.

---

# 32. STATE DESIGN

Every important component must consider:

```text
default
pressed
focused
selected
disabled
loading
success
warning
error
empty
partial data
offline
```

For health/data interfaces also consider:

```text
No Data
Insufficient Data
Syncing
Permission Required
Permission Denied
Outdated Data
Unavailable Source
```

These states should be intentional and visually coherent.

---

# 33. HEALTH DATA SAFETY

When the interface presents health-related information:

- distinguish measured values from estimates
- distinguish user-entered values from imported values
- show timestamps when relevant
- do not visually imply medical certainty where none exists
- do not fabricate missing measurements
- make source/sync status understandable
- avoid alarmist styling for ordinary data

Color should communicate category, not create unnecessary urgency.

---

# 34. IMPLEMENTATION PROCESS

Before writing UI code:

### Step 1 — Inventory

List:

```text
screens
navigation
categories
metrics
actions
data states
gestures
animations
accessibility requirements
```

### Step 2 — Assign semantics

For every category:

```text
category → color
category → icon
category → metric
```

### Step 3 — Define tokens

Establish:

```text
colors
spacing
radii
typography
materials
motion
```

### Step 4 — Build primitives

Build reusable components before duplicating screen-specific styles.

### Step 5 — Build the screen

Follow:

```text
header
title
primary metric
sections
cards
charts
navigation
```

### Step 6 — Add interaction

Only after the static hierarchy is correct:

```text
press
drag
sheet
scroll
navigation
spring
momentum
```

### Step 7 — Add accessibility

Test:

```text
Dynamic Type
VoiceOver
reduced motion
reduced transparency
increased contrast
touch targets
keyboard/focus
```

### Step 8 — Review

Compare the implementation against every rule in this skill.

---

# 35. AGENT SELF-REVIEW PROTOCOL

Before considering a UI task complete, inspect the implementation using this checklist.

## Visual

- [ ] Background is pure black in dark mode.
- [ ] Cards use near-black surfaces.
- [ ] Corners are continuous and appropriately rounded.
- [ ] Category colors come from the approved palette.
- [ ] Each category has exactly one semantic color.
- [ ] Icon rows use circular colored badges.
- [ ] Typography follows the hierarchy.
- [ ] Large numbers use rounded typography where available.
- [ ] Titles are content-level when custom navigation is required.
- [ ] Charts have legends.
- [ ] Charts clearly identify current/average/goal/limit.
- [ ] Empty states explicitly say "No Data."
- [ ] Navigation controls are visually distinct from data cards.

## Interaction

- [ ] Press feedback begins immediately.
- [ ] Dragging is 1:1.
- [ ] Grab offset is preserved.
- [ ] Gestures are interruptible.
- [ ] Animations start from current presentation values.
- [ ] Release velocity is handed into the spring.
- [ ] Momentum is projected for flick interactions.
- [ ] Boundaries use resistance where appropriate.
- [ ] Enter/exit paths are spatially consistent.
- [ ] Springs are used instead of rigid gesture animations.
- [ ] Bounce only exists when physically justified.

## Accessibility

- [ ] Dynamic text scaling works.
- [ ] Reduced motion is supported.
- [ ] Reduced transparency is supported.
- [ ] Increased contrast is supported.
- [ ] Touch targets are sufficiently large.
- [ ] Screen-reader labels exist.
- [ ] Focus order is logical.
- [ ] Information is not communicated by color alone.

## Engineering

- [ ] Design tokens are centralized.
- [ ] Colors are not duplicated as arbitrary hex values.
- [ ] Components are reusable.
- [ ] Animation is compositor-friendly.
- [ ] Unnecessary layout animation is avoided.
- [ ] Loading/error/empty states are implemented.
- [ ] No fake or fabricated data is presented as real.
- [ ] Health-related values have appropriate source/time context.

---

# 36. THINGS THAT COMMONLY GO WRONG

The agent must actively look for these failures.

## "Apple-looking" but not Apple-like

Symptoms:

```text
black background
+ rounded cards
+ random gradients
+ random animations
```

This is not sufficient.

Fix:

- hierarchy
- semantics
- spacing
- typography
- interaction physics
- consistency

## Excessive rounded rectangles

Not every element should be a card.

Use:

```text
card → information
capsule → action/navigation
circle → icon/status
tile → category destination
```

## Random color assignment

Do not choose colors based on aesthetic preference.

Assign semantic colors once and preserve them.

## Animation theater

Avoid:

- excessive bounce
- delayed fades
- dramatic scaling
- unnecessary parallax
- animations that slow the task

Motion should explain state and physical behavior.

## Non-interruptible sheets

If a sheet cannot be grabbed while moving, the interaction is incorrect.

## Fake spring animation

A CSS transition is not automatically a physically responsive spring.

Gesture-driven motion must account for:

- current position
- target
- velocity
- interruption
- momentum

## Poor chart communication

A beautiful graph without a legend is still ambiguous.

Always communicate:

```text
what
value
time
comparison
goal/limit
```

## Accessibility added too late

Do not build fixed layouts and attempt to retrofit Dynamic Type afterward.

Design scalable layout from the start.

## Overusing blur

Blur is a material, not a substitute for hierarchy.

Too much blur causes:

- weak contrast
- visual noise
- performance cost
- unclear layering

---

# 37. DEFINITION OF DONE

A screen is not complete merely because it compiles.

It is complete when:

```text
Visual hierarchy is coherent
        +
Semantic colors are consistent
        +
Typography feels native
        +
Cards and navigation follow the system
        +
Interactions respond immediately
        +
Gestures track directly
        +
Animations are interruptible
        +
Velocity carries through motion
        +
Accessibility states work
        +
Loading/error/empty states exist
        +
Implementation uses reusable tokens/components
```

The final result should feel like a coherent part of the same operating system, not an independently designed application.

---

# 38. FINAL AGENT RULE

When uncertain, prefer:

```text
native over novel
simple over decorative
semantic over arbitrary
responsive over animated
continuous over scripted
predictable over surprising
accessible over visually rigid
purposeful over impressive
```

The goal is not to copy individual Apple visual elements.

The goal is to reproduce the underlying design logic:

**clear hierarchy + semantic color + physical interaction + immediate feedback + spatial consistency + accessibility + restraint.**
