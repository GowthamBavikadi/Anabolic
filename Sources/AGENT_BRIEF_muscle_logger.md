# Agent Brief: Interactive Muscle-Map Logger ("Gym" iOS app)

## 0. Read first
- Platform: iOS only, Swift/SwiftUI, project generated with **xcodegen + project.yml** (add files via project.yml, never by dragging into Xcode).
- App is fully local. No server, no network. Persistence = local JSON (same pattern as Workout tab).
- Existing: Workout tab with 47-exercise hardcoded catalog (Push/Pull/Legs), PRs, optional RPE, custom exercises, square-tile grid home, SF Symbol per exercise. Style = Apple Health (vibrant circular badges, custom scrolling headers, **no system large titles**).
- **Hard constraint: lightweight + cool.** Target device iPhone 15. No continuous render loop, small assets, no overheating.
- First step: scan the repo (Workout models, views, JSON store, project.yml) and reuse what exists. Do not rewrite the Workout tab; extend it.
- Reference image: `muscle_reference.png` (the uploaded anatomy chart). Use ONLY the muscle regions from it: front + back body silhouettes, and the 8 small thumbnails on the right showing each highlighted group. Ignore the dark background, title text and layout.

## 1. Goal (the "why")
Logging should feel like touching the body, not hunting through lists. User taps a muscle on a body model, that muscle group becomes the main screen (its exercises + set logging), and the body shrinks to a mini-map in the bottom-left so the user always knows where they are and can switch groups in one tap.

## 2. Honest note on "turn the 2D image into 3D"
A flat 2D chart cannot be auto-converted into a true 3D model. Use this order of preference and stop at the first that works:

1. **Source a real 3D anatomy model** (low-poly, CC0 or permissively licensed, e.g. Sketchfab CC0/CC-BY, Quaternius, Mixamo-style base mesh). Needs muscles as separate named meshes or at least separable groups. Record license + attribution in `ATTRIBUTIONS.md`.
2. **Build a stylized low-poly body** in Blender (script via `bpy` if available): one neutral grey body mesh, each muscle group as its own mesh/material named exactly by the enum below. Match the reference's look: grey body, flat color, red highlight.
3. **Fallback (ship this if 1-2 fail or perf is bad): 2.5D.** Trace each muscle region from the image into SwiftUI `Path` shapes (front + back views, rotate/flip animation between them). Same interaction, near-zero GPU cost.

Export 3D as **USDZ** (or `.scn`), under ~1.5 MB, under ~30k triangles total, no textures beyond flat colors.

## 3. Muscle groups (enum `MuscleGroup`)
Derive final list from the reference thumbnails; expected set:
`shoulders, chest, biceps, triceps, forearms, abs, traps, lats (upper back), lowerBack, glutes, quads, hamstrings, calves`

Rules:
- Left/right of a group are one tappable unit.
- Mesh/node names == enum rawValues (e.g. node `"chest"`). Tap handling depends on this.
- Add `var muscles: [MuscleGroup]` (primary) to the existing Exercise model; **tag all 47 catalog exercises**, add optional secondary. Custom exercises get a muscle picker. Migrate old JSON safely (default empty = unassigned, shown under "Other").

## 4. Rendering (SceneKit via `UIViewRepresentable`, or RealityKit if simpler on the target iOS version)
- `SCNView` with `rendersContinuously = false`; render only on interaction/animation, set `preferredFramesPerSecond = 30`, `antialiasingMode = .multisampling2X` max.
- Unlit/constant or simple lambert materials, one directional light. No shadows, no physically based materials.
- Muscle states: normal = grey, selected = red/accent, optional "trained today" = tinted (data from logs).
- Gestures: drag to rotate around Y (clamped, with inertia, snap to front/back), pinch limited, tap = `hitTest` -> walk up to named node -> `MuscleGroup`.
- Tap hit areas must be forgiving (small muscles like forearms/calves): enlarge via invisible proxy meshes if needed.
- Pause/destroy scene when the tab is off-screen. Load model once, cache.

## 5. UX flow
**State A: Body Home**
- Full-screen body model centered, front/back toggle (or rotate). Subtle label of the muscle under finger. Custom header ("Log" - scrolling, not large title).
- Today's trained groups tinted. Search/list fallback button (accessibility + quick access).

**Transition (tap muscle)**
- Haptic (`.light`), selected muscle turns red, camera eases toward it ~0.25s, then body scales to ~25% and moves to **bottom-left** while content slides up as the main view. Use `matchedGeometryEffect`/`withAnimation(.spring(duration: 0.4, bounce: 0.15))`. Respect Reduce Motion (cross-fade instead).

**State B: Muscle Focus**
- Main: group name header + colored badge (Apple Health style), exercise tiles for that group (reuse existing square tile grid + SF Symbols), tap exercise -> existing set logging (weight, reps, RPE toggle, PR badge).
- Mini body, bottom-left, ~90x160pt, current group highlighted, **tappable muscles on the mini model too** (switch group without going back). Tapping the mini body's empty area or a back button returns to State A.
- Mini model must not cover the logging controls: reserve bottom safe-area space; keyboard-aware (hide/shrink mini when keyboard is up).

## 6. Architecture
```
Gym/
  MuscleMap/
    MuscleGroup.swift          enum, display names, SF symbols, colors
    BodyModelView.swift        SceneKit wrapper + tap/rotate
    BodyShapesView.swift       2.5D SwiftUI fallback (same API)
    MuscleMapViewModel.swift   selection state, trained-today set
    MuscleFocusView.swift      State B
    LogHomeView.swift          State A + transition
  Resources/Models/body.usdz
```
- Both renderers conform to one protocol `BodyMapRenderer { selected: MuscleGroup?; onSelect }` so fallback can be swapped by a flag.
- Keep new JSON fields optional/backward compatible. Add files through `project.yml`, run `xcodegen`.

## 7. Acceptance criteria
- [ ] Builds clean on iPhone 15 sim + device, no new warnings.
- [ ] Tap any group -> focus view with correct exercises < 0.5s, 60fps UI transition.
- [ ] Mini body bottom-left, switching groups works, no overlap with inputs.
- [ ] Idle CPU/GPU ~0 when not interacting (verify in Instruments, Energy/GPU).
- [ ] App size increase < 3 MB.
- [ ] All 47 exercises tagged; old saved workouts still load.
- [ ] Reduce Motion + VoiceOver labels per muscle group.
- [ ] Dark + light mode.

## 8. Work order
1. Repo scan + short summary of what will change (no code yet).
2. `MuscleGroup` enum + exercise tagging + JSON migration.
3. Fallback 2.5D body (fast, proves the UX end to end).
4. Focus view + transition + mini-map.
5. 3D model sourcing/building, swap in behind the flag, perf check.
6. Polish: haptics, trained-today tint, accessibility.

Ask only if blocked on a licensing/asset decision. Otherwise decide, note the decision, continue.
