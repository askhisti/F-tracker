# Exercise Video Logging Design

**Date:** 2026-05-03  
**Status:** Approved for spec by user  
**Scope:** Workout logging cards, exercise detail media, full exercise video catalog, input ergonomics  
**Primary files expected:** `Fitness tracker/Views/WorkoutLoggingView.swift`, `Fitness tracker/Components/ExerciseIcon.swift`, `Fitness tracker/Illustrations/*`, new exercise media catalog/player files, test files

## Goal

The workout logging screen should be cleaner during an active workout while still supporting fast set logging. Each exercise should initially show only its upper identifying part: a sophisticated exercise icon, the exercise name, and completion state. Tapping anywhere on an exercise expands that exercise to show all set details.

The exercise detail screen should replace the current body-diagram hero area with a real instructional video for that exercise, plus one or two concise coaching sentences. The video must be a real bundled MP4 asset, not a sequence of still images or a SwiftUI pose animation.

The full exercise database must have complete video coverage. No catalog exercise may ship with a missing video or generic fallback.

## Current Context

The app is a SwiftUI iOS project. The workout logging surface is in `Fitness tracker/Views/WorkoutLoggingView.swift`.

Current relevant behavior:

- `WorkoutLoggingView` builds `ExerciseLog` values from `WorkoutTemplate.exercises`.
- Set count and target reps come from each `ExerciseTemplate`.
- `previousWeights(for:in:)` pre-fills weights from the last matching logged workout session.
- `bestE1RM(for:in:)` powers PR highlighting in set rows.
- `HevyExerciseBlock` currently shows icon, title, notes, set table, add set, completion control, PR badge, and plate calculator in one always-expanded card.
- `ExerciseDetailLogView` currently shows an icon, text metadata, and compact body diagram before the set editor.
- `ExerciseIcon` resolves through the existing SwiftUI vector illustration framework.
- `ExerciseDatabase.all` currently contains 118 catalog exercises.

## Requirements

### 1. Compact Expandable Exercise Cards

Each exercise in an active workout starts collapsed.

Collapsed state:

- Shows `ExerciseIcon` using the exercise's resolved illustration.
- Shows the exercise name.
- Shows a completion indicator if any set is complete.
- Does not show notes, target summary, set rows, previous/kg/reps headers, add-set button, PR badges, or plate calculator controls.

Expanded state:

- Shows the existing set table behavior:
  - set number
  - previous weight
  - editable weight
  - editable reps
  - completion checkmark
  - PR badge when current e1RM beats previous best
  - add set
  - plate calculator access for weighted exercises
- Preserves the current previous weight and PR/e1RM logic.
- Uses a wider reps input than the current 56-60 point field.
- Allows longer rep prescriptions such as `10 each side`, `6-8`, and `12/side` to be edited comfortably.

Interaction:

- Tapping anywhere on the exercise card toggles expansion.
- Interactive controls inside an expanded card keep their existing behavior and do not accidentally collapse the card.
- The expanded/collapsed state is local UI state. It does not change the saved workout data model.

### 2. Exercise Detail Instructional Video

`ExerciseDetailLogView` replaces the current hero strip/body diagram with a video instruction panel.

The panel contains:

- A real looping silent video for the exercise.
- One or two coaching sentences focused on correct execution.
- The exercise name and icon may remain in the detail screen header/navigation context, but the body diagram is removed from this screen.

Video behavior:

- Uses AVFoundation/AVKit playback, not static image swapping.
- Loops seamlessly.
- Plays muted by default.
- Pauses when the sheet/view disappears.
- Respects low-power/user environment where possible by keeping videos short and locally bundled.
- Uses the same polished visual direction as the desired reference: detailed figure, clear equipment, clean neutral background, and highlighted working muscles.

### 3. Full Exercise Media Catalog

Create a strict catalog mapping every exercise in `ExerciseDatabase.all` to:

- a stable video asset filename
- coaching text
- optional form cues, if useful later

No catalog fallback is allowed.

For catalog exercises:

- Every exercise must resolve to one `ExerciseMedia` entry.
- Every `ExerciseMedia.videoFilename` must correspond to a bundled `.mp4` file.
- Tests must fail when any catalog exercise is missing a media entry.
- Tests must fail when any catalog media entry references a missing file.
- Tests must fail when duplicate exercise keys or duplicate filenames create ambiguous mappings.

Custom user-created exercises can be handled separately. This design's strict no-fallback rule applies to the built-in catalog. For custom exercises, the UI should avoid pretending a custom video exists unless one is explicitly associated in a future feature.

### 4. Video Asset Production

Because no videos exist today, the implementation must define an asset production contract.

Expected asset shape:

- Format: `.mp4`
- Duration: short loop, roughly 4-8 seconds
- Audio: none or muted
- Framing: full movement visible, no cropping of hands, feet, bar path, or machine handles
- Visual style: polished instructional rendering, not raw SF Symbol or stick figure
- Background: clean and unobtrusive
- Motion: demonstrates correct form through a full rep or held position
- File naming: stable lowercase kebab-case derived from the exercise, for example `barbell-bench-press.mp4`

The app should include a manifest listing all 118 required asset filenames. The feature is not shippable until all 118 MP4 files are present and verified.

### 5. Icon Sophistication

The existing `ExerciseIcon` system should be improved toward the reference style:

- More detailed human figure proportions.
- More recognizable equipment.
- Better contrast on light and dark surfaces.
- Optional muscle highlight treatment where feasible.
- Keep the app's existing design-token color semantics.

The icon work should not block the video catalog contract. Icons and videos share visual direction, but videos are separate real media files.

### 6. Data Behavior Preservation

The following behavior must remain intact:

- Target set count comes from the workout template.
- Target reps come from the workout template.
- Previous weights are pulled from the last matching logged workout session.
- Extra sets continue to inherit sensible defaults.
- PR/e1RM highlighting remains based on previous logged sessions.
- Completed set logging, workout finish, summary, and persistence remain unchanged.
- Plate calculator remains available for weighted exercises.

No data model migration is required for the expandable UI. The new media catalog is additive.

## Proposed Architecture

### ExerciseMedia

Add a small value type:

```swift
struct ExerciseMedia: Hashable {
    let exerciseName: String
    let videoFilename: String
    let coachingText: String
}
```

### ExerciseMediaCatalog

Add a catalog type with exact lookup behavior:

```swift
enum ExerciseMediaCatalog {
    static let all: [ExerciseMedia]

    static func media(forExerciseName name: String) -> ExerciseMedia?
}
```

The implementation file contains one explicit entry per `ExerciseDatabase.all` exercise, generated from the required media manifest. The lookup should normalize case and whitespace, matching existing exercise-name resolution patterns. The catalog must be explicit enough that tests can prove coverage for `ExerciseDatabase.all`.

### ExerciseVideoPlayer

Add a SwiftUI wrapper around AVFoundation/AVKit:

- Owns an `AVQueuePlayer`.
- Owns an `AVPlayerLooper`.
- Loads the bundled video URL from `Bundle.main`.
- Starts playback on appear.
- Pauses and releases on disappear.
- Uses a clipped rounded rectangle matching design tokens.
- Has no fallback video for catalog exercises.

The production UI can show an error only in development/debug builds if a file is missing, but tests should prevent that path for catalog exercises.

### HevyExerciseBlock

Refactor the card into collapsed and expanded sections:

- Header area remains always visible.
- Set table moves behind `isExpanded`.
- Card-level tap toggles expansion.
- Controls inside expanded content use buttons/text fields normally.
- Expanded content keeps the existing equatable row strategy so typing in one set row does not redraw unrelated rows.

### Reps Input

Replace narrow fixed-width rep fields with a wider component:

- Active workout row target width: about 84-96 points, adjusted to fit the set table.
- Detail screen target width: about 96-120 points.
- Horizontal scrolling should allow longer rep text without truncating during editing.
- Keep numeric keyboard only if the field is constrained to numeric reps. Because current templates include values like `6-8` and `10 each side`, `.default` or a more permissive keyboard may be needed for reps.

## Testing Strategy

Tests should be added before implementation changes.

Coverage tests:

- Every `ExerciseDatabase.all` exercise has media.
- Every media entry maps to a catalog exercise or approved alias.
- Every video filename is unique.
- Every referenced `.mp4` exists in the test bundle/app bundle.
- Coaching text is non-empty and short enough for the detail panel.

Behavior tests:

- Existing previous-weight tests remain green.
- Existing best-e1RM/PR tests remain green.
- Add tests for any new pure lookup helpers.

Manual verification:

- Start a workout.
- Confirm every exercise card starts collapsed.
- Tap a card and confirm set rows expand.
- Edit reps and weight.
- Confirm previous weights still appear.
- Confirm PR badge still appears when expected.
- Open exercise detail and confirm the real video loops.
- Confirm no body diagram appears in the detail hero.

## Acceptance Criteria

1. Active workout exercise cards start collapsed with icon, exercise name, and completion state only.
2. Tapping anywhere on a card expands/collapses the set details.
3. Expanded set details preserve previous weights, target reps, target sets, PR/e1RM highlighting, completion, add-set, and plate calculator behavior.
4. Exercise detail shows a real looping video and one or two coaching sentences.
5. The current body diagram is removed from the exercise detail hero.
6. Reps fields are wider and comfortable for values like `10 each side`.
7. Every built-in catalog exercise has an explicit media entry.
8. Every built-in catalog exercise has a bundled MP4.
9. Tests fail if any catalog exercise is missing media or if any referenced video file is missing.
10. No generic video fallback is used for built-in catalog exercises.

## Out Of Scope

- Downloading videos from the network.
- Streaming instructional media.
- User-uploaded custom exercise videos.
- Changing workout persistence format.
- Changing the meaning of PR/e1RM.
- Replacing the current workout completion flow.

## Risks

### Asset Volume

The full catalog requires 118 MP4 files. This is a large asset-production task and may increase app size.

Mitigation: keep each video short, silent, compressed, and locally bundled. Add file-size review before release.

### Production Quality

The desired "perfect" videos cannot be created by normal SwiftUI UI code. They must be produced or generated as real media assets.

Mitigation: define the manifest and validation gates first, then produce the asset pack against that manifest.

### Gesture Conflicts

Card-level tap expansion can conflict with text fields and buttons in expanded content.

Mitigation: use explicit button/tap-hit areas and gesture priority so the collapsed card remains a full-card tap target, while expanded controls receive their own input normally. If full-card tapping in the expanded state cannot coexist with text fields and controls, that tradeoff requires user approval before changing the interaction model.

### Build/Test Environment

The current workspace is on Windows. iOS build verification likely needs to run on macOS with Xcode.

Mitigation: add pure Swift tests where possible and provide clear Xcode verification steps.

## Implementation Notes

The implementation should use TDD for pure logic first:

1. Write failing media coverage tests.
2. Add `ExerciseMedia` and `ExerciseMediaCatalog`.
3. Add all 118 media entries.
4. Add video file presence tests.
5. Add `ExerciseVideoPlayer`.
6. Refactor `ExerciseDetailLogView`.
7. Refactor `HevyExerciseBlock` to collapsed/expanded.
8. Improve reps input ergonomics.
9. Run existing tests and targeted UI checks.
