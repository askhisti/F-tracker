# Fitness Tracker — Feature & Design Spec
**Date:** 2026-04-29  
**Scope:** iCloud sync, previous weights pre-fill, progress radar chart, adaptive design system  
**Files touched:** `AppServices.swift`, `MainApp.swift`, `WorkoutModels.swift`, `Fitness tracker.entitlements`  
**File count:** Stays at 4 source files  

---

## 1. iCloud Documents Sync

### Goal
User data (workouts, activities, plan, protection rules) persists across reinstalls and syncs across Apple devices automatically.

### Approach
Use iCloud Documents (ubiquitous container). All 4 stores swap their `storeURL` to point at the iCloud container. Falls back to local Documents directory if iCloud is unavailable (e.g. simulator, no iCloud account).

### Implementation

**Xcode setup (manual, done once):**
- Target → Signing & Capabilities → + iCloud → enable "iCloud Documents"
- Container: `iCloud.$(PRODUCT_BUNDLE_IDENTIFIER)` (auto-created)
- This adds `com.apple.developer.ubiquity-container-identifiers` to the entitlements file

**Shared helper in `AppServices.swift`** — file-level private function (outside all store classes, shared by all 4 stores):
```swift
private func storeURL(fileName: String) -> URL {
    let iCloud = FileManager.default
        .url(forUbiquityContainerIdentifier: nil)?
        .appendingPathComponent("Documents")
    let local = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]

    let base: URL
    if let iCloud {
        try? FileManager.default.createDirectory(at: iCloud, withIntermediateDirectories: true)
        base = iCloud
    } else {
        base = local
    }

    // One-time migration: copy local → iCloud on first run
    let localFile = local.appendingPathComponent(fileName)
    let targetFile = base.appendingPathComponent(fileName)
    if base != local,
       FileManager.default.fileExists(atPath: localFile.path),
       !FileManager.default.fileExists(atPath: targetFile.path) {
        try? FileManager.default.copyItem(at: localFile, to: targetFile)
    }

    return targetFile
}
```

Each store's `storeURL` computed property is replaced with `storeURL(fileName: fileName)`.

**Error handling:** Load failures now `print` the error (no longer silent). Persist failures do the same. No data is overwritten on decode failure — the existing array is kept.

### Constraints
- iCloud sync is eventual (iOS handles the delta sync in the background)
- No conflict resolution needed — single user, single device writes at a time
- `ProtectionStore` currently mixes UserDefaults + JSON; migrate `isEnabled` to JSON alongside rules for consistency

---

## 2. Previous Weights Pre-filled

### Goal
When opening an exercise to log sets, weight fields are pre-populated with values from the most recent session where that exercise was logged.

### Approach
`WorkoutLoggingView` already holds `@EnvironmentObject var workoutStore`. In `init`, after creating the `ExerciseLog` array from the template, run a lookup against `workoutStore.sessions`.

### Lookup Logic
```swift
func previousWeights(for template: ExerciseTemplate, in sessions: [WorkoutSession]) -> [String] {
    let match = sessions.lazy
        .flatMap(\.exerciseLogs)
        .first { $0.exerciseId == template.id || $0.name == template.name }
    let weights = match?.completedSetLogs.map(\.weight) ?? []
    return weights
}
```

**Applying to set slots:**
- For each set index `i` in the new `ExerciseLog.setLogs`:
  - If `i < previousWeights.count`: use `previousWeights[i]`
  - Else if `previousWeights` is non-empty: repeat `previousWeights.last`
  - Else: leave empty (first ever log)

**Reps:** Not pre-filled — stay at template `targetReps`. User should hit their targets fresh.

### UX note
Because weight fields are pre-filled, the existing "Unsaved Changes" alert in `ExerciseDetailLogView` will trigger on back even if the user made no changes (pre-filled ≠ empty, but draft was initialised with the values). Fix: initialise `draftLog` from the already-pre-filled `log` binding so the comparison `draftLog != log` stays accurate.

---

## 3. Progress Card + Detail View

### 3a. ProgressEngine (AppServices.swift)

```swift
struct ExerciseProgressData: Identifiable {
    let id: UUID
    let name: String
    let muscleGroup: MuscleGroup
    let dataPoints: [(date: Date, e1RM: Double)]  // chronological
    var latestE1RM: Double { dataPoints.last?.e1RM ?? 0 }
    var trendPercent: Double {
        guard dataPoints.count >= 2,
              let first = dataPoints.first?.e1RM, first > 0 else { return 0 }
        return ((dataPoints.last!.e1RM - first) / first) * 100
    }
}

struct ProgressEngine {
    let sessions: [WorkoutSession]

    // Epley formula
    func e1RM(weight: Double, reps: Int) -> Double {
        guard reps > 0, weight > 0 else { return weight }
        return weight * (1.0 + Double(reps) / 30.0)
    }

    // Weekly volume (sets × reps × weight) per muscle group
    // Returns (current 4 weeks, previous 4 weeks) normalized 0–1
    func radarData() -> [MuscleGroup: (current: Double, previous: Double)] { ... }

    // Per-exercise e1RM over all logged sessions
    func exerciseProgressions() -> [ExerciseProgressData] { ... }
}
```

**Volume calculation:**
- "Current" = sessions in last 28 days
- "Previous" = sessions in days 29–56
- Volume per session per muscle group = sum of `sets × reps × weight` across all completed set logs for that group
- Normalization: divide each group's value by the max across all groups, so the radar spans 0–1

**e1RM per exercise:**
- Per session, find the set with the highest computed e1RM for each exercise name
- One data point per session date (not per set)
- Only exercises with ≥ 2 data points appear in the list

### 3b. RadarChartView (MainApp.swift)

Pure SwiftUI `Path`. No external libraries.

**Axes:** 7 — one per `MuscleGroup` case, evenly spaced at 360/7 ≈ 51.4° apart, starting from top (−90°)

**Two layers drawn per render:**
1. Previous period polygon — `FitnessUI.iosOrange.opacity(0.25)` fill + `FitnessUI.iosOrange` stroke, dashed
2. Current period polygon — `FitnessUI.iosBlue.opacity(0.25)` fill + `FitnessUI.iosBlue` stroke, solid

**Background grid:** 3 concentric reference polygons at 0.25, 0.5, 0.75 scale — `Color.secondary.opacity(0.2)` stroke, no fill

**Labels:** Placed at 1.2× radius using trigonometry, `.caption` font, `.secondary` color, centred

**Parameters:** `size: CGFloat` for the bounding frame; `data: [MuscleGroup: (current: Double, previous: Double)]`

**Minimum data guard:** If fewer than 2 sessions exist, show a placeholder message instead of an empty chart.

### 3c. ProgressCard (TodayView, MainApp.swift)

Inserted between `SectionHeader("Up Next")` and `SectionHeader("Log")`.

```
┌─────────────────────────────────────┐
│  [mini radar 60×60]  Strength       │
│                      Balance    ›   │
│                      ↑ 12% this mo  │
└─────────────────────────────────────┘
```

- Mini radar: `RadarChartView` at 60×60, no labels, no grid, just the two polygons
- Overall trend = average trendPercent across all exercises with data
- `NavigationLink` to `ProgressDetailView`

### 3d. ProgressDetailView (MainApp.swift)

```
PageHeader: "Progress"  subtitle: "Last 4 weeks"

[RadarChartView full size, ~240×240]
Legend: ● This period (blue)  ○ Previous (orange)

SectionHeader: "Exercise Trends"
[IOSCard]
  Bench Press      ↑ 8.2%   [Upper]
  Deadlift         ↑ 5.1%   [Lower]
  Squat            → 0.0%   [Lower]
  Pull-Ups         ↓ 2.3%   [Upper]
  ...
```

Each row: exercise name + muscle group badge + trend arrow + percentage. Sorted by absolute trend descending. Tapping a row could show the full e1RM history (stretch goal — exclude from v1 to keep scope tight).

**Empty state:** "Log at least 2 workouts to see progress."

---

## 4. Adaptive Design System

### FitnessUI color changes

| Token | Before | After |
|---|---|---|
| `background` | `Color.black` | `Color(.systemGroupedBackground)` |
| `card` | `Color(hex: "1C1C1E")` | `Color(.secondarySystemGroupedBackground)` |
| `separator` | `Color.white.opacity(0.08)` | Remove — use `Divider()` |
| Text primary | `.white` | `.primary` |
| Text secondary | `.white.opacity(0.5)` | `.secondary` |

Accent colors unchanged: `iosBlue`, `iosOrange`, `iosGreen`, `iosPurple`, `iosYellow`, `iosGray`, `iosRed`.

### FitnessApp changes
- Remove `.preferredColorScheme(.dark)`
- Remove `.environment(\.locale, Locale(identifier: "en_US"))` — let device locale apply (the decimal comma fix belongs in `numericValue()` which already handles it)

### ContentView changes
- Remove `UINavigationBar.appearance()` block entirely
- Remove `UITabBar.appearance()` block entirely
- Keep `.tint(FitnessUI.iosBlue)` on `TabView`

### Corner radius — global find & replace
All `.cornerRadius(x)` → `.clipShape(RoundedRectangle(cornerRadius: x, style: .continuous))`

### IOSCard
- Background: `Color(.secondarySystemGroupedBackground)` (already via `FitnessUI.card`)
- Add subtle shadow: `.shadow(color: .black.opacity(0.04), radius: 8, y: 2)` — visible in light, almost invisible in dark

### Toast redesign
```swift
// Before: blue capsule with white text
// After: material capsule with icon + adaptive text
HStack(spacing: 8) {
    Image(systemName: "checkmark.circle.fill")
        .foregroundStyle(FitnessUI.iosGreen)
    Text(message)
        .font(.subheadline.bold())
        .foregroundStyle(.primary)
}
.padding(.horizontal, 20)
.padding(.vertical, 12)
.background(.regularMaterial, in: Capsule())
.shadow(radius: 12)
```

### Reps input — wheel picker → TextField
In `ExerciseDetailLogView`, replace the `Picker(.wheel)` with:
```swift
TextField("0", text: $set.reps)
    .keyboardType(.numberPad)
    .multilineTextAlignment(.center)
    .frame(width: 60)
    .textFieldStyle(.roundedBorder)
```

### Section headers
Replace `.foregroundStyle(.white.opacity(0.5))` with `.foregroundStyle(.secondary)` throughout.

### Dividers
Replace `Divider().background(FitnessUI.separator).padding(.leading, 56)` with `Divider().padding(.leading, 56)`.

### ProtectionStore
Migrate `isEnabled` from `UserDefaults` into the JSON file alongside `rules`. Remove the `UserDefaults.standard.set/get` calls.

### DateFormatter caching
Add two static cached formatters to `FitnessUI`:
```swift
private static let longFormatter: DateFormatter = {
    let f = DateFormatter(); f.dateFormat = "EEEE, MMMM d"; return f
}()
private static let shortFormatter: DateFormatter = {
    let f = DateFormatter(); f.dateFormat = "MMM d"; return f
}()
```
`dateString(_:)` and `shortDateString(_:)` use these instead of allocating fresh.

### WorkoutFocus fix
Add explicit `focus: WorkoutFocus?` stored property to `WorkoutTemplate` (optional, defaults to `nil`). Computed `focus` var falls back to title-string detection only when stored value is `nil`. `PlanEditView` gets a `Picker("Focus")` with `.lower`/`.upper` options. Migration: existing templates with `nil` stored focus continue to work via the string fallback.

---

## Out of Scope (explicitly excluded)
- Rest timer
- Apple Watch
- Streak counter
- Splitting MainApp.swift into multiple files
- Google account sync

---

## Success Criteria
1. Reinstalling the app does not lose any workout history (iCloud sync working)
2. Opening an exercise logging view shows last session's weights in weight fields
3. Today tab shows a Progress card; tapping shows radar chart with two periods
4. App looks correct in both light and dark mode with no hardcoded black/white colours remaining
5. No regressions in existing features (protection logic, plan rotation, HealthKit steps)
