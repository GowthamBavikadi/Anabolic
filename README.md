# Anabolic

An iOS workout, recovery, and nutrition tracker built with SwiftUI, SwiftData, Charts, CoreMotion, CoreLocation, and WidgetKit.

## Features

- **Interactive Muscle Map**: Anterior and posterior anatomical views with a 72-hour muscle recovery heatmap, split readiness filters, inline muscle switcher, and exercise variation management.
- **Workout Logging & PRs**: Fast set logging (1-6 sets) with smart propagation, previous session comparison, RPE slider, gym tags, session history, and automatic personal record tracking.
- **Low-Battery Session Auto-End**: Records a gym location with a single one-shot GPS fix and monitors an exit-only geofence (`CLCircularRegion`) strictly while a workout session is active. Location is completely off between workouts.
- **Nutrition & Hydration Tracking**: Meal cards (Breakfast, Lunch, Snacks, Dinner) with expandable food lists, per-meal macro detail views, quick-add routing from Home, custom foods, one-time quick logging, and an interactive tilt-responsive water intake bottle.
- **Trends & Statistics**: Daily body weight tracking, 7-day and yearly summaries for calories, workout sessions, and water intake, plus exercise weight and volume trend charts.
- **Light & Dark Mode**: Adaptive monochrome Apple-style surfaces with a theme switcher in Workout Settings.
- **Home Screen Widget**: Small and medium WidgetKit extension displaying remaining daily calories synced via an App Group.

## Project Structure

- `Anabolic.xcodeproj` - Xcode project containing the `Anabolic` app and `AnabolicWidgetExtension` targets.
- `Sources/` - App entry point (`AnabolicApp.swift`), SwiftData stores (`WorkoutStore.swift`, `NutritionStore.swift`), geofence manager (`GymLocationManager.swift`), views, models, and assets.
- `Widget/` - WidgetKit extension (`AnabolicWidget.swift`, `AnabolicWidgetBundle.swift`).
- `Shared/` - Shared App Group snapshot model (`SharedData.swift`).
- `project.yml` - XcodeGen configuration synced with the Xcode project.

## Requirements

- Xcode 26 or later
- iOS 26.0 or later
- Physical device recommended for CoreMotion tilt physics and CoreLocation geofencing

## Build & Run

1. Open `Anabolic.xcodeproj` in Xcode.
2. Select your Apple Developer team under **Signing & Capabilities** for both `Anabolic` and `AnabolicWidgetExtension`.
3. Update the bundle identifiers and App Group (`group.com.gowtham.anabolic`) if signing with a different team.
4. Select the `Anabolic` scheme and run on a simulator or iPhone.

For an unsigned simulator build from the terminal:

```bash
xcodebuild -project Anabolic.xcodeproj -scheme Anabolic -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

## Auto-End Location Setup

1. Open **Workout Settings** inside the app.
2. Tap **Record Location** once while at your gym and grant **While Using the App** access.
3. Tap **Enable Background Auto-End** to allow **Always** location access so iOS can end your session automatically when you leave the gym, even when the app is closed.

## Data Storage

All workout, nutrition, water, and goal data is stored locally on the device using SwiftData (`AnabolicData.sqlite`) and `UserDefaults`. Existing `GymData.sqlite` stores inside the same container are migrated automatically on launch.
