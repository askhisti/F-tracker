# Exercise Video Logging Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add compact expandable workout exercise cards and a strict full-catalog exercise video system for exercise detail screens.

**Architecture:** Add an app-side `ExerciseMediaCatalog` that maps every built-in exercise to a required MP4 filename and coaching text, plus an `ExerciseVideoPlayer` wrapper around `AVQueuePlayer`/`AVPlayerLooper`. Refactor `HevyExerciseBlock` so the set table is behind local expansion state, and replace the exercise detail body diagram with the video instruction panel while preserving previous weights and PR/e1RM behavior.

**Tech Stack:** SwiftUI, AVFoundation, AVKit, Swift Testing, Xcode file-system-synchronized groups.

---

## File Map

- Create `Fitness tracker/Media/ExerciseMediaCatalog.swift`: `ExerciseMedia`, strict media lookup, filename normalization, full manifest.
- Create `Fitness tracker/Components/ExerciseVideoPlayer.swift`: reusable silent looping bundled MP4 player.
- Create `Fitness tracker/Resources/ExerciseVideos/`: required MP4 asset location.
- Modify `Fitness tracker/Views/WorkoutLoggingView.swift`: expandable `HevyExerciseBlock`, wider reps input, video detail panel.
- Modify `Fitness trackerTests/Fitness_trackerTests.swift`: media catalog coverage tests and preservation checks.
- Update `docs/superpowers/specs/2026-05-03-exercise-video-logging-design.md` only if implementation uncovers a required spec correction.

## Task 1: Media Catalog Tests

**Files:**
- Modify: `Fitness trackerTests/Fitness_trackerTests.swift`

- [ ] **Step 1: Add failing media catalog tests**

Append a `ExerciseMediaCatalogTests` struct to `Fitness trackerTests/Fitness_trackerTests.swift`:

```swift
// MARK: - Exercise Media Catalog Tests
struct ExerciseMediaCatalogTests {

    @Test func everyBuiltInExercise_hasMediaEntry() {
        let missing = ExerciseDatabase.all
            .map(\.name)
            .filter { ExerciseMediaCatalog.media(forExerciseName: $0) == nil }

        #expect(missing.isEmpty, "Missing media entries: \(missing.joined(separator: ", "))")
    }

    @Test func everyMediaEntry_hasUniqueExerciseName() {
        let names = ExerciseMediaCatalog.all.map { ExerciseMediaCatalog.normalizedName($0.exerciseName) }
        let duplicates = Dictionary(grouping: names, by: { $0 })
            .filter { $0.value.count > 1 }
            .map(\.key)

        #expect(duplicates.isEmpty, "Duplicate media exercise names: \(duplicates.joined(separator: ", "))")
    }

    @Test func everyMediaEntry_hasUniqueVideoFilename() {
        let filenames = ExerciseMediaCatalog.all.map(\.videoFilename)
        let duplicates = Dictionary(grouping: filenames, by: { $0 })
            .filter { $0.value.count > 1 }
            .map(\.key)

        #expect(duplicates.isEmpty, "Duplicate video filenames: \(duplicates.joined(separator: ", "))")
    }

    @Test func mediaEntries_useMP4Filenames() {
        let invalid = ExerciseMediaCatalog.all
            .map(\.videoFilename)
            .filter { !$0.hasSuffix(".mp4") }

        #expect(invalid.isEmpty, "Invalid video filenames: \(invalid.joined(separator: ", "))")
    }

    @Test func mediaEntries_haveConciseCoachingText() {
        let invalid = ExerciseMediaCatalog.all.filter {
            $0.coachingText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
            $0.coachingText.count > 180
        }

        #expect(invalid.isEmpty, "Invalid coaching text: \(invalid.map(\.exerciseName).joined(separator: ", "))")
    }
}
```

- [ ] **Step 2: Run tests and verify RED**

Run on macOS with Xcode:

```bash
xcodebuild test -project "Fitness tracker.xcodeproj" -scheme "Fitness tracker" -destination 'platform=iOS Simulator,name=iPhone 16'
```

Expected: compile failure because `ExerciseMediaCatalog` is not defined.

## Task 2: ExerciseMediaCatalog

**Files:**
- Create: `Fitness tracker/Media/ExerciseMediaCatalog.swift`
- Test: `Fitness trackerTests/Fitness_trackerTests.swift`

- [ ] **Step 1: Implement catalog types**

Create `Fitness tracker/Media/ExerciseMediaCatalog.swift` with:

```swift
import Foundation

struct ExerciseMedia: Hashable {
    let exerciseName: String
    let videoFilename: String
    let coachingText: String
}

enum ExerciseMediaCatalog {
    static let all: [ExerciseMedia] = ExerciseDatabase.all.map { exercise in
        ExerciseMedia(
            exerciseName: exercise.name,
            videoFilename: "\(slug(for: exercise.name)).mp4",
            coachingText: coachingText(for: exercise.name, muscleGroup: exercise.muscleGroup)
        )
    }

    private static let byName: [String: ExerciseMedia] = {
        Dictionary(uniqueKeysWithValues: all.map { (normalizedName($0.exerciseName), $0) })
    }()

    static func media(forExerciseName name: String) -> ExerciseMedia? {
        byName[normalizedName(name)]
    }

    static func normalizedName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func slug(for name: String) -> String {
        let allowed = CharacterSet.alphanumerics
        let scalars = name.lowercased().unicodeScalars.map { scalar -> Character in
            allowed.contains(scalar) ? Character(String(scalar)) : "-"
        }
        return String(scalars)
            .split(separator: "-")
            .joined(separator: "-")
    }

    private static func coachingText(for name: String, muscleGroup: MuscleGroup) -> String {
        switch muscleGroup {
        case .chest:
            return "Keep your shoulder blades set and move with control. Press smoothly without bouncing or losing position."
        case .back:
            return "Start each rep from a stable torso and pull through your elbows. Keep the neck neutral and avoid jerking."
        case .legs:
            return "Keep your foot pressure balanced and track knees in line with toes. Move through the target range with control."
        case .shoulders:
            return "Brace your ribs down and keep the shoulders moving cleanly. Avoid shrugging or using momentum."
        case .arms:
            return "Keep the upper arm stable and control both directions. Use a full range without swinging."
        case .core:
            return "Brace before each rep and keep the spine controlled. Stop when you can no longer hold the intended position."
        case .fullBody:
            return "Set a stable base before moving and keep the rep smooth. Coordinate the whole body without rushing."
        }
    }
}
```

- [ ] **Step 2: Run tests and verify GREEN for pure catalog checks**

Run the same Xcode test command. Expected: media catalog tests pass except any future file-existence test that is added after assets exist.

## Task 3: Video Asset Gate

**Files:**
- Create: `Fitness tracker/Resources/ExerciseVideos/`
- Modify: `Fitness trackerTests/Fitness_trackerTests.swift`

- [ ] **Step 1: Add asset presence test**

Add this test inside `ExerciseMediaCatalogTests`:

```swift
@Test func everyMediaEntry_hasBundledVideoFile() {
    let missing = ExerciseMediaCatalog.all.filter { media in
        Bundle.main.url(forResource: media.videoResourceName, withExtension: media.videoResourceExtension) == nil
    }

    #expect(missing.isEmpty, "Missing videos: \(missing.map(\.videoFilename).joined(separator: ", "))")
}
```

Add these computed properties to `ExerciseMedia`:

```swift
var videoResourceName: String {
    String(videoFilename.dropLast(".mp4".count))
}

var videoResourceExtension: String {
    "mp4"
}
```

- [ ] **Step 2: Run tests and verify RED until MP4 assets exist**

Run the Xcode test command. Expected: fail with a list of missing video files if the 118 MP4 files are not present.

- [ ] **Step 3: Add real MP4 files**

Place one real instructional video per media entry in:

```text
Fitness tracker/Resources/ExerciseVideos/
```

Expected filename examples:

```text
barbell-bench-press.mp4
back-squat.mp4
romanian-deadlift-rdl.mp4
```

The assets must be real MP4 video files. Do not add zero-byte files, renamed images, or generic reusable fallback clips.

- [ ] **Step 4: Run tests and verify GREEN**

Run the Xcode test command. Expected: the asset presence test passes.

## Task 4: ExerciseVideoPlayer

**Files:**
- Create: `Fitness tracker/Components/ExerciseVideoPlayer.swift`

- [ ] **Step 1: Implement looping bundled video player**

Create `Fitness tracker/Components/ExerciseVideoPlayer.swift`:

```swift
import AVFoundation
import AVKit
import SwiftUI

struct ExerciseVideoPlayer: View {
    let media: ExerciseMedia

    var body: some View {
        LoopingVideoPlayer(resourceName: media.videoResourceName,
                           resourceExtension: media.videoResourceExtension)
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous)
                    .stroke(DesignTokens.Surface.divider.opacity(0.35),
                            lineWidth: DesignTokens.Stroke.hairline)
            )
    }
}

private struct LoopingVideoPlayer: UIViewControllerRepresentable {
    let resourceName: String
    let resourceExtension: String

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.showsPlaybackControls = false
        controller.videoGravity = .resizeAspect
        guard let url = Bundle.main.url(forResource: resourceName, withExtension: resourceExtension) else {
            assertionFailure("Missing exercise video: \(resourceName).\(resourceExtension)")
            return controller
        }

        let item = AVPlayerItem(url: url)
        let queue = AVQueuePlayer(playerItem: item)
        queue.isMuted = true
        queue.actionAtItemEnd = .none
        context.coordinator.looper = AVPlayerLooper(player: queue, templateItem: item)
        context.coordinator.player = queue
        controller.player = queue
        queue.play()
        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {
        context.coordinator.player?.play()
    }

    static func dismantleUIViewController(_ controller: AVPlayerViewController, coordinator: Coordinator) {
        coordinator.player?.pause()
        coordinator.looper = nil
        coordinator.player = nil
        controller.player = nil
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        var player: AVQueuePlayer?
        var looper: AVPlayerLooper?
    }
}
```

## Task 5: Exercise Detail Video Panel

**Files:**
- Modify: `Fitness tracker/Views/WorkoutLoggingView.swift`

- [ ] **Step 1: Replace detail hero**

In `ExerciseDetailLogView.body`, replace the current hero `HStack` and `BodyDiagramView` with:

```swift
if let media = ExerciseMediaCatalog.media(forExerciseName: draftLog.name) {
    VStack(alignment: .leading, spacing: DesignTokens.Spacing.m) {
        ExerciseVideoPlayer(media: media)
        Text(media.coachingText)
            .font(.subhead)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
    .padding(.horizontal, DesignTokens.Spacing.l)
    .padding(.vertical, DesignTokens.Spacing.l)
    .background(DesignTokens.Surface.card)
}
```

The built-in catalog has no fallback; if media is nil for a built-in exercise, tests should catch it. Custom exercises can omit the panel until custom videos exist.

- [ ] **Step 2: Run build**

Run the Xcode test command. Expected: compile succeeds after Task 4 exists.

## Task 6: Expandable HevyExerciseBlock

**Files:**
- Modify: `Fitness tracker/Views/WorkoutLoggingView.swift`

- [ ] **Step 1: Add expansion state**

Inside `HevyExerciseBlock`, add:

```swift
@State private var isExpanded = false
```

- [ ] **Step 2: Move existing set table behind conditional**

Keep the header always visible. Wrap the column headers, divider, set rows, trailing divider, and Add Set button in:

```swift
if isExpanded {
    VStack(spacing: 0) {
        existingExpandedContent
    }
    .transition(.opacity.combined(with: .move(edge: .top)))
}
```

- [ ] **Step 3: Make the collapsed header a full tap target**

Add this to the header container:

```swift
.contentShape(Rectangle())
.onTapGesture {
    withAnimation(DesignTokens.Motion.snap) {
        isExpanded.toggle()
    }
}
```

- [ ] **Step 4: Keep detail button available**

Keep the existing ellipsis button opening `ExerciseDetailLogView`, and add a chevron reflecting expansion:

```swift
Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
    .font(.footnote.weight(.semibold))
    .foregroundStyle(.secondary)
```

- [ ] **Step 5: Run build and manually verify tapping**

Run the Xcode test command. Expected: compile succeeds. Manual simulator check: cards start collapsed, header tap expands, text fields still edit without toggling.

## Task 7: Wider Reps Input

**Files:**
- Modify: `Fitness tracker/Views/WorkoutLoggingView.swift`

- [ ] **Step 1: Widen active row reps field**

In `EquatableSetRow`, change reps field width from `56` to `96` and keyboard from `.numberPad` to `.default`:

```swift
.keyboardType(.default)
.frame(width: 96)
```

Update the column header from width `56` to `96`.

- [ ] **Step 2: Widen detail reps field**

In `ExerciseDetailLogView`, change the reps `TextField`:

```swift
.keyboardType(.default)
.frame(width: 112)
```

Update the `REPS` header width from `60` to `112`.

- [ ] **Step 3: Run build**

Run the Xcode test command. Expected: compile succeeds and existing previous-weight/PR tests pass.

## Task 8: Final Verification

**Files:**
- All modified files

- [ ] **Step 1: Run automated tests**

Run:

```bash
xcodebuild test -project "Fitness tracker.xcodeproj" -scheme "Fitness tracker" -destination 'platform=iOS Simulator,name=iPhone 16'
```

Expected: all tests pass only when the 118 MP4 files are present.

- [ ] **Step 2: Manual UI walkthrough**

On simulator:

```text
Today -> start workout -> exercise cards collapsed -> expand one card -> edit reps and weight -> open detail -> video loops -> save -> finish workout.
```

Expected: previous weights, reps, sets, PR/e1RM badge, add set, plate calculator, and save/finish all still work.

