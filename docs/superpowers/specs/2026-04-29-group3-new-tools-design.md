# Group 3 — New Tools Design Spec
**Date:** 2026-04-29  
**Scope:** Plate calculator, custom exercises, body weight tracking  
**Files touched:** `AppServices.swift`, `WorkoutModels.swift`, `MainApp.swift`

## 1. Plate Calculator
A sheet accessible from barbell exercises in `ExerciseDetailLogView`. Triggered by a small barbell icon button next to the weight `TextField` — only visible for exercises of type `.weight` (not bodyweight or time-based).

Input: target weight (kg or lbs). Output: plates to load on each side of the bar.
Default bar weight: 20kg (Olympic barbell). Available plates: 25, 20, 15, 10, 5, 2.5, 1.25 kg (or lbs equivalent).
Algorithm: greedy descent — subtract bar weight, divide by 2, then repeatedly subtract the largest plate that fits, accumulating a list per side.
The sheet shows: "Each side: 2×20kg, 1×5kg, 1×2.5kg" with a visual summary.
Bar weight and available plate set are hardcoded (no configuration needed for v1).

## 2. Custom Exercises
Users can create their own exercises that appear alongside the built-in database in `ExerciseSelectionView`. 
Custom exercises are stored as `[ExerciseDefinition]` in a JSON file via `AppServices.swift` using the existing `resolvedURL` pattern. A new `CustomExerciseStore` manages this.
In `ExerciseSelectionView`, custom exercises appear in a "My Exercises" section at the top when searchText is empty, and mixed into search results when searching.
Creation UI: a "New Exercise" button in `ExerciseSelectionView` opens a sheet with name, muscle group picker, and exercise type picker. No systemImage picker needed — the smart `iconFor(exercise:)` mapper handles icons automatically.

## 3. Body Weight Tracking
A new `BodyWeightLog` struct: `{ id, date, weight: Double, unit: String }`, stored in `AppServices.swift` as `BodyWeightStore`.
Entry point: a card in `SettingsView` — "Body Weight" row that navigates to `BodyWeightView`.
`BodyWeightView` shows:
- A line chart (Swift Charts, iOS 16+) of weight over the last 90 days
- A list of recent entries (date + weight)
- A "Log Today" button that opens a simple sheet with a number field
- Delete by swipe on list rows

## Files
| File | Changes |
|---|---|
| `AppServices.swift` | `CustomExerciseStore`, `BodyWeightStore`, `BodyWeightLog` |
| `WorkoutModels.swift` | `BodyWeightLog` struct |
| `MainApp.swift` | `PlateCalculatorView`, `BodyWeightView`, `BodyWeightLogSheet`, updates to `ExerciseSelectionView`, `ExerciseDetailLogView`, `SettingsView`, `FitnessApp` env injection |
