# Fitness Tracker Feature Upgrade — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add iCloud sync, previous-weight pre-fill, muscle group progress radar chart, and an adaptive light/dark design system to the existing SwiftUI fitness tracker.

**Architecture:** All new logic lands in the existing 4 source files (`AppServices.swift`, `MainApp.swift`, `WorkoutModels.swift`, entitlements). A file-level `resolvedURL(for:)` function replaces each store's private `storeURL` property and handles iCloud/local fallback + one-time migration. A new `ProgressEngine` struct in `AppServices.swift` computes e1RM and volume. All new views live in `MainApp.swift`.

**Tech Stack:** SwiftUI, HealthKit, Foundation (FileManager iCloud API), Swift Canvas (radar chart), XCTest

---

## File Map

| File | Changes |
|---|---|
| `AppServices.swift` | Add `resolvedURL(for:)`, update 4 stores, add `ProgressEngine`, consolidate `ProtectionStore` to JSON |
| `MainApp.swift` | Pre-fill weights in `WorkoutLoggingView`, add `RadarChartView`, `ProgressCard`, `ProgressDetailView`, insert into `TodayView`, full design system sweep |
| `WorkoutModels.swift` | Add `storedFocus: WorkoutFocus?` to `WorkoutTemplate` |
| `Fitness tracker.entitlements` | Add iCloud container key (via Xcode UI — see Task 1) |
| `Fitness trackerTests/Fitness_trackerTests.swift` | Unit tests for `ProgressEngine` and `previousWeights` |

---

## Task 1: Xcode iCloud Capability (Manual — No Code)

**Files:** Xcode project settings only

- [ ] **Step 1: Open the project in Xcode**

Open `Fitness tracker.xcodeproj` on your Mac.

- [ ] **Step 2: Add iCloud capability**

1. Select the `Fitness tracker` target in the project navigator
2. Click the **Signing & Capabilities** tab
3. Click **+ Capability** (top left)
4. Search for **iCloud** and double-click it
5. Under **Services**, tick **iCloud Documents**
6. Under **Containers**, click **+** and accept the default container name (e.g. `iCloud.com.yourname.FitnessTracker`)

Xcode automatically updates `Fitness tracker.entitlements` — you do not need to edit it manually.

- [ ] **Step 3: Verify entitlements**

Open `Fitness tracker/Fitness tracker.entitlements`. You should see:
```xml
<key>com.apple.developer.ubiquity-container-identifiers</key>
<array>
    <string>iCloud.$(PRODUCT_BUNDLE_IDENTIFIER)</string>
</array>
```

- [ ] **Step 4: Build to confirm no errors**

Press **Cmd+B**. The project must build cleanly before proceeding.

---

## Task 2: iCloud Documents Sync

**Files:**
- Modify: `AppServices.swift` (all store classes + top of file)

- [ ] **Step 1: Add the shared URL resolver at the top of AppServices.swift**

Add this file-level private function immediately after the `JSONDecoder` extension (around line 22), before the `WorkoutStore` class:

```swift
private func resolvedURL(for fileName: String) -> URL {
    let local = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent(fileName)

    guard let containerURL = FileManager.default.url(forUbiquityContainerIdentifier: nil) else {
        return local
    }

    let iCloudDocs = containerURL.appendingPathComponent("Documents")
    let iCloudFile = iCloudDocs.appendingPathComponent(fileName)

    do {
        try FileManager.default.createDirectory(at: iCloudDocs, withIntermediateDirectories: true)
    } catch {
        print("[FitnessTracker] iCloud dir error: \(error)")
        return local
    }

    if FileManager.default.fileExists(atPath: local.path),
       !FileManager.default.fileExists(atPath: iCloudFile.path) {
        try? FileManager.default.copyItem(at: local, to: iCloudFile)
        print("[FitnessTracker] Migrated \(fileName) to iCloud")
    }

    return iCloudFile
}
```

- [ ] **Step 2: Update WorkoutStore**

Replace the existing `private var storeURL: URL { ... }` at the bottom of `WorkoutStore`:

```swift
// BEFORE:
private var storeURL: URL {
    FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(fileName)
}

// AFTER:
private var storeURL: URL { resolvedURL(for: fileName) }
```

Also add error printing to `load()` and `persist()`:

```swift
func load() {
    guard let data = try? Data(contentsOf: storeURL) else { return }
    do {
        sessions = sort(try JSONDecoder.fitness.decode([WorkoutSession].self, from: data))
    } catch {
        print("[WorkoutStore] Decode error: \(error)")
    }
}

private func persist() {
    do {
        let data = try JSONEncoder.fitness.encode(sessions)
        try data.write(to: storeURL, options: [.atomic])
    } catch {
        print("[WorkoutStore] Persist error: \(error)")
    }
}
```

- [ ] **Step 3: Update ActivityStore identically**

Replace `private var storeURL: URL { ... }` in `ActivityStore`:
```swift
private var storeURL: URL { resolvedURL(for: fileName) }
```

Add error printing to `load()` and `persist()` (same pattern as WorkoutStore above, substituting `[ActivityLog]` and `[ActivityStore]` in error messages).

- [ ] **Step 4: Update PlanStore identically**

Replace `private var storeURL: URL { ... }` in `PlanStore`:
```swift
private var storeURL: URL { resolvedURL(for: fileName) }
```

Add error printing to `load()` and `persist()`.

- [ ] **Step 5: Consolidate ProtectionStore to JSON**

Replace the entire `ProtectionStore` class with:

```swift
@MainActor
final class ProtectionStore: ObservableObject {
    @Published var isEnabled: Bool = true { didSet { persist() } }
    @Published var rules: [ProtectionRule] = [] { didSet { persist() } }
    private let fileName = "protection-settings.json"

    private struct ProtectionData: Codable {
        var isEnabled: Bool
        var rules: [ProtectionRule]
    }

    func load() {
        // Try new unified format first
        let url = resolvedURL(for: fileName)
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder.fitness.decode(ProtectionData.self, from: data) {
            isEnabled = decoded.isEnabled
            rules = decoded.rules
            return
        }

        // Migrate from old split storage (UserDefaults + old JSON file)
        let oldEnabled = UserDefaults.standard.object(forKey: "protectLowerBody")
            .flatMap { $0 as? Bool } ?? true
        let oldURL = resolvedURL(for: "protection-rules.json")
        let oldRules = (try? JSONDecoder().decode([ProtectionRule].self, from: Data(contentsOf: oldURL))) ?? [
            ProtectionRule(activityName: "Hike", useDistance: true, distanceThreshold: 10, useElevation: true, elevationThreshold: 500),
            ProtectionRule(activityName: "Cycling", useDistance: true, distanceThreshold: 50),
            ProtectionRule(activityName: "Spinning")
        ]
        isEnabled = oldEnabled
        rules = oldRules
        persist() // Save in new format immediately
    }

    func persist() {
        let data = ProtectionData(isEnabled: isEnabled, rules: rules)
        if let encoded = try? JSONEncoder.fitness.encode(data) {
            try? encoded.write(to: resolvedURL(for: fileName), options: [.atomic])
        }
    }

    private var storeURL: URL { resolvedURL(for: fileName) }
}
```

- [ ] **Step 6: Build and test**

Press **Cmd+B**. Must compile with zero errors.

Run on the simulator or device. Open the app — existing data should load normally (migration runs on first open). Check the console for `[FitnessTracker] Migrated` messages.

---

## Task 3: WorkoutFocus Stored Property Fix

**Files:**
- Modify: `WorkoutModels.swift` (WorkoutTemplate struct)
- Modify: `MainApp.swift` (PlanEditView)

- [ ] **Step 1: Add storedFocus to WorkoutTemplate in WorkoutModels.swift**

In `WorkoutTemplate`, add the new stored property and update the computed `focus`:

```swift
struct WorkoutTemplate: Identifiable, Codable, Hashable {
    let id: UUID
    let cycleDay: Int
    var title: String
    var subtitle: String
    let kind: WorkoutKind
    var estimatedMinutes: Int?
    var exercises: [ExerciseTemplate]
    var dailyActions: [DailyAction]
    var storedFocus: WorkoutFocus?   // NEW — nil means use title-string fallback

    var focus: WorkoutFocus {
        storedFocus ?? (title.localizedCaseInsensitiveContains("Lower") ? .lower : .upper)
    }

    init(
        id: UUID = UUID(),
        cycleDay: Int,
        title: String,
        subtitle: String,
        kind: WorkoutKind,
        estimatedMinutes: Int?,
        exercises: [ExerciseTemplate] = [],
        dailyActions: [DailyAction] = [],
        storedFocus: WorkoutFocus? = nil
    ) {
        self.id = id
        self.cycleDay = cycleDay
        self.title = title
        self.subtitle = subtitle
        self.kind = kind
        self.estimatedMinutes = estimatedMinutes
        self.exercises = exercises
        self.dailyActions = dailyActions
        self.storedFocus = storedFocus
    }
}
```

`storedFocus` is optional so existing JSON (which has no `storedFocus` key) decodes to `nil` automatically — no migration needed.

- [ ] **Step 2: Add Focus picker to PlanEditView in MainApp.swift**

Inside `PlanEditView.body`, in the `Section("Plan Details")` block, add after the Subtitle TextField:

```swift
if draft.kind == .training {
    Picker("Focus", selection: Binding(
        get: { draft.focus },
        set: { draft.storedFocus = $0 }
    )) {
        Text("Upper Body").tag(WorkoutFocus.upper)
        Text("Lower Body").tag(WorkoutFocus.lower)
    }
    .listRowBackground(FitnessUI.card)
}
```

- [ ] **Step 3: Build and verify**

Press **Cmd+B**. Run the app. Open Plan → tap a workout day → confirm "Focus" picker appears and selecting Lower/Upper persists after Save.

---

## Task 4: Previous Weights Pre-fill

**Files:**
- Modify: `AppServices.swift` (add helper function)
- Modify: `MainApp.swift` (WorkoutLoggingView + UpNextCard)

- [ ] **Step 1: Add previousWeights helper to AppServices.swift**

Add this file-level function after `resolvedURL(for:)`:

```swift
func previousWeights(for template: ExerciseTemplate, in sessions: [WorkoutSession]) -> [String] {
    guard let match = sessions.lazy
        .flatMap(\.exerciseLogs)
        .first(where: { $0.exerciseId == template.id || $0.name == template.name })
    else { return [] }
    return match.completedSetLogs.map(\.weight)
}
```

- [ ] **Step 2: Write unit test**

In `Fitness trackerTests/Fitness_trackerTests.swift`, replace the file contents with:

```swift
import XCTest
@testable import Fitness_tracker

final class PreviousWeightsTests: XCTestCase {

    func test_returnsEmpty_whenNoSessions() {
        let template = ExerciseTemplate(name: "Squat", targetSets: 3, targetReps: "8", notes: "")
        let result = previousWeights(for: template, in: [])
        XCTAssertTrue(result.isEmpty)
    }

    func test_returnsWeights_matchingByExerciseId() {
        let template = ExerciseTemplate(name: "Squat", targetSets: 3, targetReps: "8", notes: "")
        let setLog = ExerciseSetLog(setNumber: 1, completed: true, reps: "8", weight: "100")
        let exLog = ExerciseLog(id: UUID(), exerciseId: template.id, name: template.name,
                                section: "Main", setLogs: [setLog], type: .weight,
                                muscleGroup: .legs, systemImage: "dumbbell.fill")
        let wTemplate = WorkoutTemplate(cycleDay: 1, title: "Lower A", subtitle: "", kind: .training, estimatedMinutes: 50, exercises: [template])
        let session = WorkoutSession(template: wTemplate, exerciseLogs: [exLog], notes: "")
        let result = previousWeights(for: template, in: [session])
        XCTAssertEqual(result, ["100"])
    }

    func test_returnsWeights_matchingByName_whenIdDiffers() {
        let originalTemplate = ExerciseTemplate(name: "Bench Press", targetSets: 3, targetReps: "8", notes: "")
        let newTemplate = ExerciseTemplate(name: "Bench Press", targetSets: 4, targetReps: "6", notes: "")
        let setLog = ExerciseSetLog(setNumber: 1, completed: true, reps: "8", weight: "80")
        let exLog = ExerciseLog(id: UUID(), exerciseId: originalTemplate.id, name: originalTemplate.name,
                                section: "Main", setLogs: [setLog], type: .weight,
                                muscleGroup: .chest, systemImage: "dumbbell.fill")
        let wTemplate = WorkoutTemplate(cycleDay: 1, title: "Upper A", subtitle: "", kind: .training, estimatedMinutes: 50, exercises: [originalTemplate])
        let session = WorkoutSession(template: wTemplate, exerciseLogs: [exLog], notes: "")
        let result = previousWeights(for: newTemplate, in: [session])
        XCTAssertEqual(result, ["80"])
    }
}
```

- [ ] **Step 3: Run tests — expect PASS**

Press **Cmd+U** in Xcode. All 3 tests must pass before continuing.

- [ ] **Step 4: Update WorkoutLoggingView to accept sessions**

In `MainApp.swift`, change `WorkoutLoggingView`:

```swift
struct WorkoutLoggingView: View {
    let template: WorkoutTemplate

    @EnvironmentObject var workoutStore: WorkoutStore
    @EnvironmentObject var toastManager: ToastManager
    @Environment(\.dismiss) var dismiss

    @State private var logs: [ExerciseLog]
    @State private var notes: String = ""
    @FocusState private var isInputActive: Bool

    init(template: WorkoutTemplate, sessions: [WorkoutSession]) {
        self.template = template
        _logs = State(initialValue: template.exercises.map { ex in
            var log = ExerciseLog(template: ex)
            let prev = previousWeights(for: ex, in: sessions)
            for i in log.setLogs.indices {
                log.setLogs[i].weight = i < prev.count ? prev[i] : (prev.last ?? "")
            }
            return log
        })
    }
    // rest of body unchanged
}
```

- [ ] **Step 5: Update UpNextCard to supply sessions**

`UpNextCard` needs to pass sessions to `WorkoutLoggingView`. Add `@EnvironmentObject`:

```swift
struct UpNextCard: View {
    let template: WorkoutTemplate
    var swapCandidates: [WorkoutTemplate] = []
    var onSwap: ((WorkoutTemplate) -> Void)? = nil

    @EnvironmentObject var workoutStore: WorkoutStore   // ADD THIS

    var body: some View {
        IOSCard {
            HStack(spacing: 12) {
                NavigationLink(destination: WorkoutLoggingView(template: template, sessions: workoutStore.sessions)) {  // PASS sessions
                    // ... rest unchanged
```

- [ ] **Step 6: Build and manually test**

Build (**Cmd+B**). Log a workout with weights (e.g. Bench Press × 80kg). Navigate back to Today. Tap the same workout again — weight fields should be pre-filled with 80kg.

---

## Task 5: ProgressEngine

**Files:**
- Modify: `AppServices.swift` (add structs + engine at end of file)
- Modify: `Fitness trackerTests/Fitness_trackerTests.swift` (add tests)

- [ ] **Step 1: Add ExerciseProgressData struct to AppServices.swift**

Add at the end of `AppServices.swift`, after `ProtectionStore`:

```swift
// MARK: - 8. PROGRESS ENGINE

struct ExerciseProgressData: Identifiable {
    let id: UUID
    let name: String
    let muscleGroup: MuscleGroup
    let dataPoints: [(date: Date, e1RM: Double)]

    var latestE1RM: Double { dataPoints.last?.e1RM ?? 0 }

    var trendPercent: Double {
        guard dataPoints.count >= 2,
              let first = dataPoints.first?.e1RM, first > 0 else { return 0 }
        return ((dataPoints.last!.e1RM - first) / first) * 100.0
    }
}
```

- [ ] **Step 2: Add ProgressEngine struct**

Add immediately after `ExerciseProgressData`:

```swift
struct ProgressEngine {
    let sessions: [WorkoutSession]

    func e1RM(weight: Double, reps: Int) -> Double {
        guard reps > 0, weight > 0 else { return weight }
        return weight * (1.0 + Double(reps) / 30.0)
    }

    private func parseWeight(_ string: String) -> Double {
        let normalized = string.replacingOccurrences(of: ",", with: ".")
        return Double(normalized.prefix { $0.isNumber || $0 == "." }) ?? 0
    }

    private func parseReps(_ string: String) -> Int {
        Int(string.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? 0
    }

    func radarData() -> [MuscleGroup: (current: Double, previous: Double)] {
        let now = Date()
        let fourWeeksAgo = Calendar.current.date(byAdding: .day, value: -28, to: now)!
        let eightWeeksAgo = Calendar.current.date(byAdding: .day, value: -56, to: now)!

        let currentSessions = sessions.filter { $0.date >= fourWeeksAgo }
        let previousSessions = sessions.filter { $0.date >= eightWeeksAgo && $0.date < fourWeeksAgo }

        func volume(for sessions: [WorkoutSession]) -> [MuscleGroup: Double] {
            var result = [MuscleGroup: Double]()
            for session in sessions {
                for log in session.exerciseLogs {
                    let v = log.completedSetLogs.reduce(0.0) { acc, set in
                        let w = parseWeight(set.weight)
                        let r = parseReps(set.reps)
                        return acc + (Double(r) * max(w, 1.0))
                    }
                    result[log.muscleGroup, default: 0] += v
                }
            }
            return result
        }

        let currentVol = volume(for: currentSessions)
        let previousVol = volume(for: previousSessions)
        let allValues = Array(currentVol.values) + Array(previousVol.values)
        let maxVal = allValues.max() ?? 1

        var result = [MuscleGroup: (current: Double, previous: Double)]()
        for group in MuscleGroup.allCases {
            result[group] = (
                current: (currentVol[group, default: 0]) / maxVal,
                previous: (previousVol[group, default: 0]) / maxVal
            )
        }
        return result
    }

    func exerciseProgressions() -> [ExerciseProgressData] {
        var byName = [String: (MuscleGroup, [(date: Date, e1RM: Double)])]()

        for session in sessions.sorted(by: { $0.date < $1.date }) {
            for log in session.exerciseLogs {
                let bestE1RM = log.completedSetLogs.compactMap { set -> Double? in
                    let w = parseWeight(set.weight)
                    let r = parseReps(set.reps)
                    guard r > 0 else { return nil }
                    return e1RM(weight: w, reps: r)
                }.max()
                guard let best = bestE1RM, best > 0 else { continue }
                if byName[log.name] == nil { byName[log.name] = (log.muscleGroup, []) }
                byName[log.name]?.1.append((date: session.date, e1RM: best))
            }
        }

        return byName.compactMap { name, value in
            let (muscleGroup, points) = value
            guard points.count >= 2 else { return nil }
            return ExerciseProgressData(id: UUID(), name: name, muscleGroup: muscleGroup, dataPoints: points)
        }.sorted { abs($0.trendPercent) > abs($1.trendPercent) }
    }
}
```

- [ ] **Step 3: Write ProgressEngine tests**

Add to `Fitness_trackerTests.swift`, after `PreviousWeightsTests`:

```swift
final class ProgressEngineTests: XCTestCase {

    func test_e1RM_epleyFormula() {
        let engine = ProgressEngine(sessions: [])
        let result = engine.e1RM(weight: 100, reps: 10)
        XCTAssertEqual(result, 100 * (1 + 10.0 / 30.0), accuracy: 0.001)
    }

    func test_e1RM_singleRep_returnsWeight() {
        let engine = ProgressEngine(sessions: [])
        XCTAssertEqual(engine.e1RM(weight: 140, reps: 1), 140, accuracy: 0.001)
    }

    func test_e1RM_zeroReps_returnsWeight() {
        let engine = ProgressEngine(sessions: [])
        XCTAssertEqual(engine.e1RM(weight: 80, reps: 0), 80, accuracy: 0.001)
    }

    func test_radarData_returnsAllMuscleGroups() {
        let engine = ProgressEngine(sessions: [])
        let data = engine.radarData()
        XCTAssertEqual(data.count, MuscleGroup.allCases.count)
    }

    func test_exerciseProgressions_requiresAtLeast2Sessions() {
        let template = ExerciseTemplate(name: "Squat", targetSets: 3, targetReps: "8", notes: "")
        let setLog = ExerciseSetLog(setNumber: 1, completed: true, reps: "8", weight: "100")
        let exLog = ExerciseLog(id: UUID(), exerciseId: template.id, name: template.name,
                                section: "Main", setLogs: [setLog], type: .weight,
                                muscleGroup: .legs, systemImage: "dumbbell.fill")
        let wTemplate = WorkoutTemplate(cycleDay: 1, title: "Lower", subtitle: "", kind: .training, estimatedMinutes: 50, exercises: [template])
        let session = WorkoutSession(template: wTemplate, exerciseLogs: [exLog], notes: "")
        let engine = ProgressEngine(sessions: [session])
        XCTAssertTrue(engine.exerciseProgressions().isEmpty, "Need 2+ sessions for trend")
    }

    func test_exerciseProgressions_trendPositive_whenWeightIncreases() {
        let template = ExerciseTemplate(name: "Squat", targetSets: 3, targetReps: "8", notes: "")
        let wTemplate = WorkoutTemplate(cycleDay: 1, title: "Lower", subtitle: "", kind: .training, estimatedMinutes: 50, exercises: [template])

        func makeSession(weight: String, daysAgo: Int) -> WorkoutSession {
            let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: Date())!
            let setLog = ExerciseSetLog(setNumber: 1, completed: true, reps: "5", weight: weight)
            let exLog = ExerciseLog(id: UUID(), exerciseId: template.id, name: template.name,
                                    section: "Main", setLogs: [setLog], type: .weight,
                                    muscleGroup: .legs, systemImage: "dumbbell.fill")
            return WorkoutSession(template: wTemplate, exerciseLogs: [exLog], notes: "", date: date)
        }

        let sessions = [makeSession(weight: "80", daysAgo: 14), makeSession(weight: "100", daysAgo: 7)]
        let engine = ProgressEngine(sessions: sessions)
        let progressions = engine.exerciseProgressions()
        XCTAssertFalse(progressions.isEmpty)
        XCTAssertGreaterThan(progressions[0].trendPercent, 0)
    }
}
```

- [ ] **Step 4: Run tests — expect all PASS**

Press **Cmd+U**. All tests in both test classes must pass.

---

## Task 6: RadarChartView

**Files:**
- Modify: `MainApp.swift` (add RadarChartView after the base UI components section, around line 330)

- [ ] **Step 1: Add RadarChartView to MainApp.swift**

Add after the `IOSRow` extension (after line 325, before `// MARK: - 3. TODAY VIEW`):

```swift
// MARK: - RADAR CHART VIEW
struct RadarChartView: View {
    let data: [MuscleGroup: (current: Double, previous: Double)]
    var showLabels: Bool = true
    var size: CGFloat = 240

    private let groups = MuscleGroup.allCases

    var body: some View {
        ZStack {
            Canvas { context, canvasSize in
                let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                let radius = min(canvasSize.width, canvasSize.height) / 2 * 0.65

                // Background grid rings
                for fraction in stride(from: 0.25, through: 1.0, by: 0.25) {
                    let gridPath = polygonPath(
                        center: center, radius: radius * fraction,
                        values: groups.map { _ in 1.0 }
                    )
                    context.stroke(gridPath, with: .color(.secondary.opacity(0.2)), lineWidth: 0.5)
                }

                // Previous period — orange dashed
                let prevValues = groups.map { data[$0]?.previous ?? 0 }
                let prevPath = polygonPath(center: center, radius: radius, values: prevValues)
                context.fill(prevPath, with: .color(FitnessUI.iosOrange.opacity(0.12)))
                context.stroke(prevPath, with: .color(FitnessUI.iosOrange),
                               style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))

                // Current period — blue solid
                let currValues = groups.map { data[$0]?.current ?? 0 }
                let currPath = polygonPath(center: center, radius: radius, values: currValues)
                context.fill(currPath, with: .color(FitnessUI.iosBlue.opacity(0.25)))
                context.stroke(currPath, with: .color(FitnessUI.iosBlue),
                               style: StrokeStyle(lineWidth: 2))
            }
            .frame(width: size, height: size)

            if showLabels {
                GeometryReader { geo in
                    let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
                    let labelRadius = min(geo.size.width, geo.size.height) / 2 * 0.88

                    ForEach(Array(groups.enumerated()), id: \.offset) { i, group in
                        let angle = Angle.degrees(-90 + Double(i) * 360.0 / Double(groups.count))
                        let x = center.x + CGFloat(cos(angle.radians)) * labelRadius
                        let y = center.y + CGFloat(sin(angle.radians)) * labelRadius

                        Text(group.rawValue)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(width: 58)
                            .position(x: x, y: y)
                    }
                }
                .frame(width: size, height: size)
            }
        }
    }

    private func polygonPath(center: CGPoint, radius: CGFloat, values: [Double]) -> Path {
        Path { path in
            for (i, value) in values.enumerated() {
                let angle = Angle.degrees(-90 + Double(i) * 360.0 / Double(values.count))
                let r = radius * CGFloat(max(value, 0.03))
                let point = CGPoint(
                    x: center.x + CGFloat(cos(angle.radians)) * r,
                    y: center.y + CGFloat(sin(angle.radians)) * r
                )
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.closeSubpath()
        }
    }
}
```

- [ ] **Step 2: Build and check**

Press **Cmd+B**. Must compile cleanly. `RadarChartView` is not yet wired to any view — that's fine.

---

## Task 7: Progress UI (Card + Detail View + TodayView)

**Files:**
- Modify: `MainApp.swift` (add ProgressCard, ProgressDetailView, update TodayView)

- [ ] **Step 1: Add trendBadge helper and ProgressDetailView**

Add after `RadarChartView` and before `// MARK: - 3. TODAY VIEW`:

```swift
// MARK: - PROGRESS VIEWS
struct ProgressDetailView: View {
    let engine: ProgressEngine
    @AppStorage("weightUnit") private var weightUnit: String = "kg"

    var body: some View {
        let radarData = engine.radarData()
        let progressions = engine.exerciseProgressions()

        ScrollView {
            VStack(spacing: 0) {
                PageHeader(title: "Progress", subtitle: "Last 4 weeks vs previous")

                IOSCard {
                    VStack(spacing: 12) {
                        RadarChartView(data: radarData, showLabels: true, size: 260)
                            .padding(.top, 8)
                        HStack(spacing: 20) {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(FitnessUI.iosBlue)
                                    .frame(width: 8, height: 8)
                                Text("This period")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            HStack(spacing: 6) {
                                Circle()
                                    .strokeBorder(FitnessUI.iosOrange, lineWidth: 1.5)
                                    .frame(width: 8, height: 8)
                                Text("Previous period")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.bottom, 12)
                    }
                    .frame(maxWidth: .infinity)
                }

                SectionHeader(title: "Exercise Trends")

                if progressions.isEmpty {
                    IOSCard {
                        Text("Log at least 2 workouts of the same type to see exercise trends.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 32)
                            .padding(.horizontal, 16)
                    }
                } else {
                    IOSCard {
                        ForEach(progressions) { progression in
                            HStack(spacing: 12) {
                                IconBadge(systemName: progression.muscleGroup.systemImage, tint: FitnessUI.iosBlue)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(progression.name)
                                        .font(.system(size: 17))
                                        .foregroundStyle(.primary)
                                    Text(String(format: "%.1f \(weightUnit) e1RM", progression.latestE1RM))
                                        .font(.system(size: 13))
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                trendBadge(for: progression.trendPercent)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            if progression.id != progressions.last?.id {
                                Divider().padding(.leading, 56)
                            }
                        }
                    }
                }

                Spacer(minLength: 40)
            }
        }
        .background(FitnessUI.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func trendBadge(for percent: Double) -> some View {
        let isUp = percent > 0.5
        let isDown = percent < -0.5
        let color: Color = isUp ? FitnessUI.iosGreen : (isDown ? FitnessUI.iosRed : FitnessUI.iosGray)
        let icon = isUp ? "arrow.up.right" : (isDown ? "arrow.down.right" : "minus")
        HStack(spacing: 3) {
            Image(systemName: icon).font(.caption.bold())
            Text(String(format: "%.1f%%", abs(percent))).font(.system(size: 13, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

struct ProgressCard: View {
    let engine: ProgressEngine

    private var overallTrend: Double {
        let p = engine.exerciseProgressions()
        guard !p.isEmpty else { return 0 }
        return p.map(\.trendPercent).reduce(0, +) / Double(p.count)
    }

    var body: some View {
        let radarData = engine.radarData()
        let hasData = !engine.exerciseProgressions().isEmpty

        NavigationLink(destination: ProgressDetailView(engine: engine)) {
            IOSCard {
                HStack(spacing: 16) {
                    if hasData {
                        RadarChartView(data: radarData, showLabels: false, size: 60)
                            .padding(4)
                    } else {
                        Image(systemName: "chart.radar")
                            .font(.system(size: 28))
                            .foregroundStyle(FitnessUI.iosBlue)
                            .frame(width: 60, height: 60)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Strength Balance")
                            .font(.system(size: 17))
                            .foregroundStyle(.primary)
                        if hasData && abs(overallTrend) > 0.5 {
                            HStack(spacing: 4) {
                                Image(systemName: overallTrend >= 0 ? "arrow.up.right" : "arrow.down.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(overallTrend >= 0 ? FitnessUI.iosGreen : FitnessUI.iosRed)
                                Text(String(format: "%.1f%% this month", abs(overallTrend)))
                                    .font(.system(size: 13))
                                    .foregroundStyle(.secondary)
                            }
                        } else {
                            Text("Log workouts to see trends")
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
        .buttonStyle(.plain)
    }
}
```

- [ ] **Step 2: Insert ProgressCard into TodayView**

In `TodayView.body`, locate the line `SectionHeader(title: "Log")`. Insert before it:

```swift
SectionHeader(title: "Progress")
ProgressCard(engine: ProgressEngine(sessions: workoutStore.sessions))
```

- [ ] **Step 3: Build and run**

Press **Cmd+B** then **Cmd+R**. On Today tab you should see a "Strength Balance" card. Tap it — the detail view opens with the radar chart. With fewer than 2 sessions the chart shows empty rings and the text "Log at least 2 workouts…".

---

## Task 8: Adaptive Design System

**Files:**
- Modify: `MainApp.swift` (FitnessUI, all views)

This task is a sweep of cosmetic changes. Apply them in the order listed. Build after each sub-step to catch issues early.

- [ ] **Step 1: Update FitnessUI background and card colors + cache formatters**

Replace the `FitnessUI` enum's first block and `dateString`/`shortDateString` methods:

```swift
enum FitnessUI {
    static let background = Color(.systemGroupedBackground)
    static let card = Color(.secondarySystemGroupedBackground)

    static let iosBlue = Color(hex: "0A84FF")
    static let iosOrange = Color(hex: "FF9F0A")
    static let iosGreen = Color(hex: "30D158")
    static let iosPurple = Color(hex: "BF5AF2")
    static let iosYellow = Color(hex: "FFD60A")
    static let iosGray = Color(hex: "636366")
    static let iosRed = Color(hex: "FF375F")

    // ... keep color(for:) and iconFor(exercise:) methods unchanged ...

    private static let longFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEEE, MMMM d"; return f
    }()
    private static let shortFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMM d"; return f
    }()
    static func dateString(_ date: Date) -> String { longFormatter.string(from: date) }
    static func shortDateString(_ date: Date) -> String { shortFormatter.string(from: date) }
}
```

Remove the `separator` token — it is no longer used.

- [ ] **Step 2: Remove preferredColorScheme and locale override from FitnessApp**

In `FitnessApp.body`, remove these two lines:
```swift
.preferredColorScheme(.dark)          // DELETE
.environment(\.locale, Locale(identifier: "en_US"))   // DELETE
```

- [ ] **Step 3: Remove UIKit appearance overrides from ContentView.init()**

Delete the entire `init()` of `ContentView`:
```swift
// DELETE the entire init() block:
init() {
    let navApp = UINavigationBarAppearance()
    // ...
    let tabApp = UITabBarAppearance()
    // ...
}
```

The `.tint(FitnessUI.iosBlue)` on `TabView` (already present) is sufficient.

- [ ] **Step 4: Redesign Toast**

In `FitnessApp.body`, replace the toast overlay block:

```swift
// BEFORE
if let message = toastManager.message {
    VStack {
        Spacer()
        Text(message)
            .font(.subheadline.bold())
            .foregroundColor(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(FitnessUI.iosBlue)
            .clipShape(Capsule())
            .shadow(color: FitnessUI.iosBlue.opacity(0.3), radius: 10)
            .padding(.bottom, 80)
            .transition(.move(edge: .bottom).combined(with: .opacity))
    }
    .zIndex(100)
}

// AFTER
if let message = toastManager.message {
    VStack {
        Spacer()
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
        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
        .padding(.bottom, 80)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
    .zIndex(100)
}
```

- [ ] **Step 5: Update IOSCard**

```swift
// BEFORE
struct IOSCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        VStack(spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(FitnessUI.card)
            .cornerRadius(16)
            .padding(.horizontal, 16)
    }
}

// AFTER
struct IOSCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        VStack(spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(FitnessUI.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
            .padding(.horizontal, 16)
    }
}
```

- [ ] **Step 6: Update text colors in base components**

In `PageHeader`:
- `.foregroundStyle(.white.opacity(0.5))` → `.foregroundStyle(.secondary)`
- `.foregroundStyle(.white)` → `.foregroundStyle(.primary)`

In `SectionHeader`:
- `.foregroundStyle(.white.opacity(0.5))` → `.foregroundStyle(.secondary)`

In `IOSRow`:
- `.foregroundStyle(.white)` (label text) → `.foregroundStyle(.primary)`
- `.foregroundStyle(.white.opacity(0.5))` → `.foregroundStyle(.secondary)`
- `.foregroundStyle(.white.opacity(0.3))` (chevron) → `.foregroundStyle(.tertiary)`

In `IconBadge`: no change — colored badges look correct in both modes.

- [ ] **Step 7: Replace all .cornerRadius with .clipShape throughout MainApp.swift**

Do a find-and-replace (**Cmd+Shift+H** in Xcode) on `MainApp.swift`:

Find: `.cornerRadius(12)`
Replace: `.clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))`

Find: `.cornerRadius(16)`  
Replace: `.clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))`

Verify no other `.cornerRadius(` calls remain (search for `.cornerRadius(`).

- [ ] **Step 8: Replace all Dividers**

Find: `Divider().background(FitnessUI.separator).padding(.leading, 56)`
Replace: `Divider().padding(.leading, 56)`

Find: `Divider().background(FitnessUI.separator)`
Replace: `Divider()`

Find: `Divider().background(Color.white.opacity(0.1))`
Replace: `Divider()`

- [ ] **Step 9: Update StepGoalCard text colors**

In `StepGoalCard`:
- `Text("Steps Today"...)` and `Text("Steps on...")`: `.foregroundStyle(.secondary)` (was `.white.opacity(0.6)`)
- Step count `Text("\(displayedSteps)")`: `.foregroundStyle(.primary)` (was `.white`)
- Goal text `Text("/ \(stepService.dailyGoal)")`: `.foregroundStyle(.secondary)` (was `.white.opacity(0.5)`)

- [ ] **Step 10: Update UpNextCard text colors**

In `UpNextCard`:
- Template title `Text(template.title)`: `.foregroundStyle(.primary)`
- Focus subtitle: `.foregroundStyle(.secondary)`

- [ ] **Step 11: Replace wheel picker with TextField in ExerciseDetailLogView**

Find the `Picker("Reps", ...)` block in `ExerciseDetailLogView` and replace with:

```swift
// BEFORE: entire Picker block
Picker("Reps", selection: Binding(
    get: { Int(setVal.reps.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? 0 },
    set: { $set.wrappedValue.reps = String($0) }
)) {
    ForEach(0...150, id: \.self) { i in Text("\(i)").tag(i) }
}
.pickerStyle(.wheel)
.frame(width: 60, height: 60)
.clipped()

// AFTER
TextField("0", text: $set.reps)
    .keyboardType(.numberPad)
    .multilineTextAlignment(.center)
    .frame(width: 60)
    .textFieldStyle(.roundedBorder)
    .focused($isInputActive)
```

- [ ] **Step 12: Update SettingsView list row backgrounds**

`.listRowBackground(FitnessUI.card)` will now use the adaptive `secondarySystemGroupedBackground` automatically — no change needed to the calls. But the `List` itself needs:

```swift
.background(FitnessUI.background.ignoresSafeArea())
```
This line already exists — verify it's present.

- [ ] **Step 13: Update LowerBodyProtectionSettingsView banner**

In `TodayView`, the protection banner uses hardcoded blue:
```swift
// Find this block and update background:
.background(FitnessUI.iosBlue.opacity(0.12))   // keep — semantic blue works fine in both modes
.overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(FitnessUI.iosBlue.opacity(0.3), lineWidth: 0.5))
// The .cornerRadius(12) should already be replaced in Step 7
```

Also update the text:
- `Text("**Lower Body Protection Active.**\n...")` `.foregroundStyle(.primary)` (was `.white.opacity(0.85)`)

- [ ] **Step 14: Update ActivityLoggingView activity selector**

In the horizontal scroll activity selector, the `Text(type.rawValue)` label:
- `.foregroundStyle(selectedType == type ? .white : .white.opacity(0.5))`
→ `.foregroundStyle(selectedType == type ? .white : .secondary)`

(White text on a coloured circle when selected is fine and intentional.)

- [ ] **Step 15: Final build and light/dark mode test**

Press **Cmd+B**. Zero errors required.

Run on simulator. Go to **Settings → Developer → Dark Appearance** to toggle between light and dark. Verify:
- All backgrounds adapt (no black areas in light mode)
- All text is readable in both modes
- Accent colors (blue rings, orange highlights) look correct
- Cards have subtle shadow in light mode
- Toast shows with material blur in both modes
- Radar chart labels are readable

---

## Self-Review Checklist (completed inline)

| Requirement | Covered by |
|---|---|
| iCloud Documents sync + migration | Task 2 |
| ProtectionStore UserDefaults → JSON | Task 2, Step 5 |
| WorkoutFocus stored property fix | Task 3 |
| Previous weights pre-filled | Task 4 |
| ProgressEngine e1RM (Epley) | Task 5 |
| Radar chart current vs previous | Task 6 + 7 |
| Exercise trend list with % change | Task 7 |
| ProgressCard on Today tab | Task 7, Step 2 |
| Empty state (< 2 sessions) | Task 7, Step 1 |
| Adaptive light/dark colors | Task 8 |
| Continuous corner radii | Task 8, Step 7 |
| Toast redesign with material | Task 8, Step 4 |
| Reps wheel → TextField | Task 8, Step 11 |
| DateFormatter caching | Task 8, Step 1 |
| Remove UIKit appearance overrides | Task 8, Step 3 |
| Unit tests for ProgressEngine | Task 5, Step 3 |
| Unit tests for previousWeights | Task 4, Step 2 |
