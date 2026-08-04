# Group 2 — Workout Experience Design Spec
**Date:** 2026-04-29  
**Scope:** 4 features — exercise search, duration timer, PR detection, completion summary  
**Files touched:** `AppServices.swift`, `MainApp.swift`

## 1. Exercise Search
`ExerciseSelectionView` gets `.searchable(text: $searchText)`. When `searchText` is empty the existing grouped muscle-group list shows. When non-empty, a flat filtered list of matching `ExerciseDefinition` items appears directly (skipping the muscle-group navigation step). Matching is case-insensitive prefix/contains on `name`.

## 2. Workout Duration Timer
`WorkoutLoggingView` gets `@State private var elapsedSeconds: Int = 0` and a `Timer.publish(every: 1, on: .main, in: .common).autoconnect()` received via `.onReceive`. The principal toolbar item (already showing title) gains a second line showing elapsed time as `"M:SS"`, replacing the static "~N min" estimate once the timer starts.

## 3. PR Detection Per Set
New file-level function in `AppServices.swift`:
```swift
func bestE1RM(for exerciseName: String, in sessions: [WorkoutSession]) -> Double?
```
`ExerciseDetailLogView` gains a `bestPreviousE1RM: Double?` parameter. Each set row computes current e1RM from its weight+reps values and shows a `⚡ PR` badge (yellow) when it exceeds the historical best. Real-time — updates as the user types.

## 4. Workout Completion Summary Sheet
Transient `WorkoutSummary` struct (not Codable, view-only):
```swift
struct WorkoutSummary {
    let duration: TimeInterval
    let exerciseCount: Int
    let totalVolume: Double     // sum of weight × reps
    let prs: [(name: String, e1RM: Double)]
}
```
`saveWorkout()` computes the summary before calling `workoutStore.save()`, sets `@State private var workoutSummary: WorkoutSummary? = nil`, which triggers a `.sheet`. The sheet shows a green header, stats row, PR list, and a "Done" button that dismisses the entire `WorkoutLoggingView`.

## Files
| File | Changes |
|---|---|
| `AppServices.swift` | Add `bestE1RM(for:in:)` |
| `MainApp.swift` | `ExerciseSelectionView` search; `WorkoutLoggingView` timer + summary sheet; `ExerciseDetailLogView` PR badge + new param |
