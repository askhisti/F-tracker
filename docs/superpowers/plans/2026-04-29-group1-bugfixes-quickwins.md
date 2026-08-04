# Group 1 — Bug Fixes & Quick Wins Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix 2 bugs and add 5 small UX improvements across existing files with no new tabs or navigation.

**Architecture:** All changes are targeted edits to `AppServices.swift`, `WorkoutModels.swift`, and `MainApp.swift`. No new files. No new navigation destinations. Tests run with Cmd+U in Xcode.

**Tech Stack:** SwiftUI, Swift Testing (`import Testing`), iOS 17+

---

## File Map

| File | Changes |
|---|---|
| `AppServices.swift` | `ExerciseProgressData.id: String`; `exerciseProgressions()` id fix |
| `WorkoutModels.swift` | `ActivityField.unit` computed property; `ActivityLog.summary` priority truncation |
| `MainApp.swift` | `TodayView.todayRecommendation` tuple; `DailyActionsCard`; `WorkoutLoggingView` sublabel+init; `ExerciseDetailLogView` notes; `UpNextCard` duration |
| `Fitness trackerTests/Fitness_trackerTests.swift` | Tests for `ActivityField.unit` and `ActivityLog.summary` |

---

## Task 1: Fix ExerciseProgressData ID Jitter

**Files:**
- Modify: `AppServices.swift` (ExerciseProgressData struct + exerciseProgressions method)
- Modify: `Fitness trackerTests/Fitness_trackerTests.swift` (update existing test)

- [ ] **Step 1: Change `id` type in `ExerciseProgressData`**

In `AppServices.swift`, find the `ExerciseProgressData` struct and change:

```swift
// BEFORE
struct ExerciseProgressData: Identifiable {
    let id: UUID
    let name: String
    let muscleGroup: MuscleGroup
    let dataPoints: [(date: Date, e1RM: Double)]

// AFTER
struct ExerciseProgressData: Identifiable {
    let id: String   // exercise name — stable across renders
    let name: String
    let muscleGroup: MuscleGroup
    let dataPoints: [(date: Date, e1RM: Double)]
```

- [ ] **Step 2: Fix the creation call in `exerciseProgressions()`**

In `AppServices.swift`, inside `exerciseProgressions()`, find the `return byName.compactMap` closure and change:

```swift
// BEFORE
return ExerciseProgressData(id: UUID(), name: name, muscleGroup: muscleGroup, dataPoints: points)

// AFTER
return ExerciseProgressData(id: name, name: name, muscleGroup: muscleGroup, dataPoints: points)
```

- [ ] **Step 3: Update the broken test**

In `Fitness trackerTests/Fitness_trackerTests.swift`, find `exerciseProgressData_trendPercent_correctCalculation` and change:

```swift
// BEFORE
let data = ExerciseProgressData(id: UUID(), name: "Test", muscleGroup: .chest, dataPoints: dataPoints)

// AFTER
let data = ExerciseProgressData(id: "Test", name: "Test", muscleGroup: .chest, dataPoints: dataPoints)
```

- [ ] **Step 4: Build and run tests**

Press **Cmd+B** — zero errors. Press **Cmd+U** — all tests pass.

---

## Task 2: Cache WorkoutRecommendationEngine in TodayView

**Files:**
- Modify: `MainApp.swift` (TodayView private computed properties + body)

- [ ] **Step 1: Replace the four computed properties with one tuple**

In `MainApp.swift`, inside `TodayView`, find and **delete** these four computed properties:

```swift
private var engine: WorkoutRecommendationEngine { ... }
private var recommendedTemplate: WorkoutTemplate { ... }
private var swapCandidates: [WorkoutTemplate] { ... }
private var isProtectionActive: Bool { ... }
```

Replace them all with this single property:

```swift
private var todayRecommendation: (template: WorkoutTemplate, swaps: [WorkoutTemplate], protectionActive: Bool) {
    let eng = WorkoutRecommendationEngine(
        plan: planStore.plan,
        sessions: workoutStore.sessions,
        activities: activityStore.activities,
        protectLowerBody: protectionStore.isEnabled,
        protectionRules: protectionStore.rules,
        isDynamicPlan: isDynamicPlan,
        cycleStartDate: Date(timeIntervalSince1970: cycleStartDateInterval)
    )
    let base = planStore.plan.template(for: Date(), cycleStartDate: Date(timeIntervalSince1970: cycleStartDateInterval))
    let rec: WorkoutTemplate
    if let id = manualOverrideTemplateId,
       let manual = planStore.plan.templates.first(where: { $0.id == id }) {
        rec = manual
    } else {
        rec = eng.recommendation(for: Date())
    }
    return (rec, eng.swapCandidates(for: Date(), current: rec), base.focus == .lower && rec.focus == .upper)
}
```

- [ ] **Step 2: Update all call sites in TodayView.body**

In `TodayView.body`, replace every reference:

| Old | New |
|---|---|
| `isProtectionActive` | `todayRecommendation.protectionActive` |
| `recommendedTemplate` | `todayRecommendation.template` |
| `swapCandidates` | `todayRecommendation.swaps` |
| `.id(recommendedTemplate.id)` | `.id(todayRecommendation.template.id)` |

The `onSwap` closure sets `manualOverrideTemplateId` — leave unchanged.
The `.onChange(of: workoutStore.sessions.count)` — leave unchanged.

- [ ] **Step 3: Build**

Press **Cmd+B** — zero errors. Run app on simulator, confirm Today tab loads correctly.

---

## Task 3: ActivityField.unit + ActivityLog.summary Truncation

**Files:**
- Modify: `WorkoutModels.swift`
- Modify: `Fitness trackerTests/Fitness_trackerTests.swift`

- [ ] **Step 1: Write failing tests first**

Add to `Fitness_trackerTests.swift` inside a new `ActivitySummaryTests` struct:

```swift
struct ActivitySummaryTests {

    @Test func activityField_unit_distance() {
        #expect(ActivityField.distance.unit == "km")
    }

    @Test func activityField_unit_duration() {
        #expect(ActivityField.duration.unit == "min")
    }

    @Test func activityField_unit_labelField_isEmpty() {
        #expect(ActivityField.yogaStyle.unit == "")
        #expect(ActivityField.intensity.unit == "")
        #expect(ActivityField.gradeRange.unit == "")
    }

    @Test func hikeActivity_summary_showsDistanceAndElevation() {
        let log = ActivityLog(
            type: .hike,
            date: Date(),
            values: [.distance: "15", .elevationGain: "800", .duration: "180", .intensity: "hard"]
        )
        #expect(log.summary == "15 km · 800 m")
    }

    @Test func hikeActivity_summary_skipsEmptyFields() {
        let log = ActivityLog(type: .hike, date: Date(), values: [.distance: "10"])
        #expect(log.summary == "10 km")
    }

    @Test func saunaActivity_summary_showsDurationAndTemp() {
        let log = ActivityLog(type: .sauna, date: Date(), values: [.duration: "20", .temperature: "85"])
        #expect(log.summary == "20 min · 85 °C")
    }

    @Test func yogaActivity_summary_labelFieldNoUnit() {
        let log = ActivityLog(type: .yoga, date: Date(), values: [.yogaStyle: "vinyasa", .duration: "60"])
        #expect(log.summary == "vinyasa · 60 min")
    }
}
```

- [ ] **Step 2: Run tests — expect FAIL**

Press **Cmd+U**. Tests fail because `ActivityField.unit` doesn't exist yet.

- [ ] **Step 3: Add `unit` to `ActivityField` in `WorkoutModels.swift`**

Inside the `ActivityField` enum, add after the `placeholder` computed property:

```swift
var unit: String {
    switch self {
    case .distance:         return "km"
    case .duration:         return "min"
    case .elevationGain:    return "m"
    case .averageSpeed:     return "km/h"
    case .averageHeartRate: return "bpm"
    case .calories:         return "kcal"
    case .temperature:      return "°C"
    default:                return ""
    }
}
```

- [ ] **Step 4: Replace `ActivityLog.summary` in `WorkoutModels.swift`**

Find the existing `var summary: String` on `ActivityLog` and replace it entirely:

```swift
var summary: String {
    let priority: [ActivityField]
    switch type {
    case .hike:       priority = [.distance, .elevationGain, .duration]
    case .cycling:    priority = [.distance, .duration, .elevationGain]
    case .bouldering: priority = [.gradeRange, .duration, .attempts]
    case .swimming:   priority = [.distance, .duration, .swimStyle]
    case .spinning:   priority = [.duration, .averageHeartRate, .intensity]
    case .yoga:       priority = [.yogaStyle, .duration, .intensity]
    case .sauna:      priority = [.duration, .temperature]
    case .massage:    priority = [.massageType, .duration]
    }
    return priority
        .compactMap { field -> String? in
            guard let v = values[field], !v.isEmpty else { return nil }
            let u = field.unit
            return u.isEmpty ? v : "\(v) \(u)"
        }
        .prefix(2)
        .joined(separator: " · ")
}
```

- [ ] **Step 5: Run tests — expect all PASS**

Press **Cmd+U**. All `ActivitySummaryTests` pass.

---

## Task 4: Last Session Summary in WorkoutLoggingView

**Files:**
- Modify: `MainApp.swift` (WorkoutLoggingView struct)

- [ ] **Step 1: Add `previousSummaries` state to `WorkoutLoggingView`**

Inside `WorkoutLoggingView`, add after `@State private var notes: String = ""`:

```swift
@State private var previousSummaries: [UUID: String] = [:]
```

- [ ] **Step 2: Update `WorkoutLoggingView.init` to build summaries in one pass**

Replace the entire `init` of `WorkoutLoggingView`:

```swift
init(template: WorkoutTemplate, sessions: [WorkoutSession]) {
    self.template = template
    var summaries = [UUID: String]()
    let builtLogs = template.exercises.map { ex -> ExerciseLog in
        var log = ExerciseLog(template: ex)
        let prev = previousWeights(for: ex, in: sessions)
        for i in log.setLogs.indices {
            log.setLogs[i].weight = i < prev.count ? prev[i] : (prev.last ?? "")
        }
        let firstWeight = prev.first(where: { !$0.isEmpty }) ?? ""
        summaries[log.id] = prev.isEmpty
            ? "Target: \(ex.targetSets) × \(ex.targetReps)"
            : "Last: \(prev.count) × \(firstWeight.isEmpty ? ex.targetReps : firstWeight)"
        return log
    }
    _logs = State(initialValue: builtLogs)
    _previousSummaries = State(initialValue: summaries)
}
```

- [ ] **Step 3: Update the IOSRow sublabel in `WorkoutLoggingView.body`**

Find this line inside the `ForEach($logs)` in `WorkoutLoggingView.body`:

```swift
// BEFORE
sublabel: "\(logVal.completedSetLogs.count) sets",

// AFTER
sublabel: logVal.completed
    ? "\(logVal.completedSetLogs.count) sets done"
    : (previousSummaries[logVal.id] ?? ""),
```

- [ ] **Step 4: Build and manually test**

Press **Cmd+B**. Run on simulator. Log one workout with weights. Navigate to the same workout again — each exercise row should now show "Last: 3 × 80" instead of blank.

---

## Task 5: Exercise Notes Visible During Logging

**Files:**
- Modify: `MainApp.swift` (ExerciseDetailLogView sticky header)

- [ ] **Step 1: Add notes line to the sticky header**

In `ExerciseDetailLogView.body`, find the sticky header `VStack`:

```swift
// BEFORE
VStack(alignment: .leading, spacing: 6) {
    Text(draftLog.name)
        .font(.title2.bold())
        .foregroundStyle(.primary)
    if let template = template {
        Text("Target: \(template.targetSets) sets × \(template.targetReps)")
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }
}

// AFTER
VStack(alignment: .leading, spacing: 6) {
    Text(draftLog.name)
        .font(.title2.bold())
        .foregroundStyle(.primary)
    if let template = template {
        Text("Target: \(template.targetSets) sets × \(template.targetReps)")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        if !template.notes.isEmpty {
            Text(template.notes)
                .font(.caption)
                .foregroundStyle(FitnessUI.iosOrange)
                .padding(.top, 2)
        }
    }
}
```

- [ ] **Step 2: Build and verify**

Press **Cmd+B**. Open a workout, tap an exercise that has notes in the default plan (e.g. "Back Squat" has "Heavy. Full depth. 3 min rest."). Confirm the orange note appears below the target line.

---

## Task 6: DailyActionsCard on Today Tab

**Files:**
- Modify: `MainApp.swift` (add `DailyActionsCard` struct; update `TodayView.body`)

- [ ] **Step 1: Add `DailyActionsCard` struct**

In `MainApp.swift`, add this struct immediately before `// MARK: - 3. TODAY VIEW`:

```swift
struct DailyActionsCard: View {
    let actions: [DailyAction]
    @State private var expanded = false

    var body: some View {
        IOSCard {
            Button(action: {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    expanded.toggle()
                }
            }) {
                HStack {
                    IconBadge(systemName: "checkmark.circle", tint: FitnessUI.iosPurple)
                    Text("Daily Actions")
                        .font(.system(size: 17))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text("\(actions.count)")
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if expanded {
                Divider().padding(.leading, 56)
                ForEach(actions) { action in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(action.title)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.primary)
                        Text(action.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    if action.id != actions.last?.id {
                        Divider().padding(.leading, 16)
                    }
                }
            }
        }
    }
}
```

- [ ] **Step 2: Insert `DailyActionsCard` into `TodayView.body`**

In `TodayView.body`, find the block after `UpNextCard(...)` closes (the `.id(...)` line) and before `SectionHeader(title: "Progress")`. Insert:

```swift
let actions = todayRecommendation.template.dailyActions
if !actions.isEmpty {
    DailyActionsCard(actions: actions)
}
```

- [ ] **Step 3: Build and verify**

Press **Cmd+B**. Run app. Today tab should show a "Daily Actions" card below Up Next. Tap it — it expands to show the stretches and evening walk from the default plan. Tap again — collapses with spring animation.

---

## Task 7: Show estimatedMinutes in UpNextCard and WorkoutLoggingView

**Files:**
- Modify: `MainApp.swift` (UpNextCard body; WorkoutLoggingView toolbar)

- [ ] **Step 1: Update UpNextCard subtitle**

In `UpNextCard.body`, find:

```swift
// BEFORE
Text("\(template.focus == .lower ? "Lower" : "Upper") Body")
    .font(.system(size: 13)).foregroundStyle(.secondary)

// AFTER
Text("\(template.focus == .lower ? "Lower" : "Upper") Body\(template.estimatedMinutes.map { " · ~\($0) min" } ?? "")")
    .font(.system(size: 13)).foregroundStyle(.secondary)
```

- [ ] **Step 2: Replace WorkoutLoggingView navigation title with custom principal toolbar item**

In `WorkoutLoggingView.body`, find and **remove**:

```swift
.navigationTitle(template.title)
.navigationBarTitleDisplayMode(.inline)
```

Replace with:

```swift
.navigationBarTitleDisplayMode(.inline)
.toolbar {
    ToolbarItem(placement: .principal) {
        VStack(spacing: 1) {
            Text(template.title)
                .font(.headline)
                .foregroundStyle(.primary)
            if let mins = template.estimatedMinutes {
                Text("~\(mins) min")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
```

Note: The existing `.toolbar { ToolbarItemGroup(placement: .keyboard) ... }` stays. SwiftUI merges multiple `.toolbar` modifiers automatically.

- [ ] **Step 3: Build and verify**

Press **Cmd+B**. On Today tab, the UpNextCard should now read "Lower Body · ~55 min". Tap into a workout — the nav bar should show the workout title with "~55 min" underneath it.

---

## Self-Review

| Spec requirement | Covered by |
|---|---|
| Fix UUID jitter in progress list | Task 1 |
| Cache engine — build once per render | Task 2 |
| Truncate activity summary to 2 fields | Task 3 |
| Per-type field priority | Task 3 |
| `ActivityField.unit` property | Task 3 |
| Last session summary in exercise rows | Task 4 |
| Exercise notes visible during logging | Task 5 |
| DailyActionsCard on Today tab | Task 6 |
| estimatedMinutes in UpNextCard | Task 7 |
| estimatedMinutes in WorkoutLoggingView nav | Task 7 |
| Tests for unit + summary | Task 3 |
