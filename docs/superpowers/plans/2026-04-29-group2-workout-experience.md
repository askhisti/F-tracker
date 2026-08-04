# Group 2 — Workout Experience Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add exercise search, workout timer, per-set PR detection, and a post-workout summary sheet.

**Architecture:** `bestE1RM(for:in:)` in `AppServices.swift`. All UI in `MainApp.swift`. `WorkoutSummary` is a transient struct in `MainApp.swift` (not persisted).

**Tech Stack:** SwiftUI, Timer.publish, Swift Testing

---

## Task 1: bestE1RM helper in AppServices.swift

- [ ] Add after `previousWeights(for:in:)`:

```swift
func bestE1RM(for exerciseName: String, in sessions: [WorkoutSession]) -> Double? {
    let allE1RMs = sessions
        .flatMap(\.exerciseLogs)
        .filter { $0.name == exerciseName }
        .flatMap(\.completedSetLogs)
        .compactMap { set -> Double? in
            let normalized = set.weight.replacingOccurrences(of: ",", with: ".")
            let w = Double(normalized.prefix { $0.isNumber || $0 == "." }) ?? 0
            let r = Int(set.reps.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? 0
            guard w > 0, r > 0 else { return nil }
            return w * (1.0 + Double(r) / 30.0)
        }
    return allE1RMs.max()
}
```

- [ ] Add tests to `Fitness_trackerTests.swift`:

```swift
struct BestE1RMTests {

    @Test func returnsNil_whenNoSessions() {
        #expect(bestE1RM(for: "Squat", in: []) == nil)
    }

    @Test func returnsHighestE1RM_acrossSets() {
        let template = ExerciseTemplate(name: "Bench", targetSets: 2, targetReps: "5", notes: "")
        var exLog = ExerciseLog(template: template)
        exLog.setLogs[0].completed = true; exLog.setLogs[0].reps = "5"; exLog.setLogs[0].weight = "80"
        exLog.setLogs[1].completed = true; exLog.setLogs[1].reps = "5"; exLog.setLogs[1].weight = "85"
        let wt = WorkoutTemplate(cycleDay: 1, title: "Upper", subtitle: "", kind: .training, estimatedMinutes: 50, exercises: [template])
        let session = WorkoutSession(template: wt, exerciseLogs: [exLog], notes: "")
        let result = bestE1RM(for: "Bench", in: [session])
        let expected = 85.0 * (1.0 + 5.0/30.0)
        #expect(result != nil)
        #expect(abs(result! - expected) < 0.001)
    }
}
```

- [ ] Press **Cmd+U** — tests pass.

---

## Task 2: Exercise Search

- [ ] In `MainApp.swift`, find `ExerciseSelectionView` and replace the entire struct:

```swift
struct ExerciseSelectionView: View {
    @Binding var isPresented: Bool
    var onSelect: (ExerciseDefinition) -> Void
    @State private var searchText = ""

    var filteredExercises: [ExerciseDefinition] {
        guard !searchText.isEmpty else { return [] }
        return ExerciseDatabase.all.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    var groupedExercises: [MuscleGroup: [ExerciseDefinition]] {
        Dictionary(grouping: ExerciseDatabase.all, by: { $0.muscleGroup })
    }

    var body: some View {
        NavigationStack {
            List {
                if searchText.isEmpty {
                    ForEach(MuscleGroup.allCases) { group in
                        if let exercises = groupedExercises[group], !exercises.isEmpty {
                            NavigationLink(destination: ExerciseListView(group: group, exercises: exercises, isPresented: $isPresented, onSelect: onSelect)) {
                                IOSRow(
                                    icon: group.systemImage,
                                    tint: FitnessUI.iosBlue,
                                    label: group.rawValue,
                                    sublabel: "\(exercises.count) exercises"
                                )
                            }
                            .listRowBackground(FitnessUI.card)
                        }
                    }
                } else {
                    ForEach(filteredExercises) { exercise in
                        Button(action: { onSelect(exercise); isPresented = false }) {
                            IOSRow(
                                icon: exercise.systemImage,
                                tint: FitnessUI.iosGray,
                                label: exercise.name,
                                sublabel: "\(exercise.muscleGroup.rawValue) · \(exercise.type.rawValue)"
                            )
                        }
                        .listRowBackground(FitnessUI.card)
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search exercises")
            .scrollContentBackground(.hidden)
            .background(FitnessUI.background.ignoresSafeArea())
            .navigationTitle("Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }.foregroundStyle(FitnessUI.iosBlue)
                }
            }
        }
    }
}
```

- [ ] Press **Cmd+B** — zero errors. Test: open Plan → tap a workout → Add Exercise → type "squat" → flat list of squat exercises appears instantly.

---

## Task 3: Workout Duration Timer

- [ ] In `MainApp.swift`, find `WorkoutLoggingView` and add state + timer after `@FocusState`:

```swift
@State private var elapsedSeconds: Int = 0
private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
```

- [ ] Replace the `.toolbar` block in `WorkoutLoggingView.body` (the one with the principal item) with:

```swift
.onReceive(timer) { _ in elapsedSeconds += 1 }
.toolbar {
    ToolbarItem(placement: .principal) {
        VStack(spacing: 1) {
            Text(template.title).font(.headline).foregroundStyle(.primary)
            Text(elapsedSeconds == 0
                 ? (template.estimatedMinutes.map { "~\($0) min" } ?? "")
                 : timerString)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
    ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { isInputActive = false } }
}
```

- [ ] Add `timerString` computed property to `WorkoutLoggingView`:

```swift
private var timerString: String {
    let m = elapsedSeconds / 60
    let s = elapsedSeconds % 60
    return String(format: "%d:%02d", m, s)
}
```

- [ ] Press **Cmd+B**. Run app, start a workout — nav bar subtitle should tick up every second starting from "~55 min" → "0:01" → "0:02" etc.

---

## Task 4: PR Detection Per Set

- [ ] In `MainApp.swift`, add `bestPreviousE1RM: Double?` parameter to `ExerciseDetailLogView`:

```swift
struct ExerciseDetailLogView: View {
    @Binding var log: ExerciseLog
    let template: ExerciseTemplate?
    let bestPreviousE1RM: Double?          // ADD THIS
    @Environment(\.dismiss) var dismiss
    // ... rest unchanged
    
    init(log: Binding<ExerciseLog>, template: ExerciseTemplate?, bestPreviousE1RM: Double? = nil) {
        self._log = log
        self.template = template
        self.bestPreviousE1RM = bestPreviousE1RM
        self._draftLog = State(initialValue: log.wrappedValue)
    }
```

- [ ] Update the call site in `WorkoutLoggingView.body` — find the `NavigationLink` to `ExerciseDetailLogView` and update:

```swift
NavigationLink(destination: ExerciseDetailLogView(
    log: $log,
    template: template.exercises.first { $0.id == logVal.exerciseId },
    bestPreviousE1RM: bestE1RM(for: logVal.name, in: workoutStore.sessions)
)) {
```

- [ ] Add PR badge inside the set row in `ExerciseDetailLogView`. Find the `ForEach($draftLog.setLogs)` block. After the weight `TextField`, add:

```swift
// After: TextField(weightUnit, text: $set.weight) ...
let w = Double(setVal.weight.replacingOccurrences(of: ",", with: ".").prefix { $0.isNumber || $0 == "." }) ?? 0
let r = Int(setVal.reps.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? 0
if w > 0, r > 0, let best = bestPreviousE1RM {
    let current = w * (1.0 + Double(r) / 30.0)
    if current > best {
        Text("⚡PR")
            .font(.caption.bold())
            .foregroundStyle(FitnessUI.iosYellow)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(FitnessUI.iosYellow.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
    }
}
```

- [ ] Press **Cmd+B**. Test: log a set heavier than any previous — the ⚡PR badge should appear next to that set row.

---

## Task 5: Workout Completion Summary Sheet

- [ ] Add `WorkoutSummary` struct to `MainApp.swift` just before `WorkoutLoggingView`:

```swift
struct WorkoutSummary {
    let duration: TimeInterval
    let exerciseCount: Int
    let totalVolume: Double
    let weightUnit: String
    let prs: [(name: String, e1RM: Double)]

    var formattedDuration: String {
        let m = Int(duration) / 60
        let s = Int(duration) % 60
        return s == 0 ? "\(m) min" : "\(m) min \(s) sec"
    }

    var formattedVolume: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return "\(formatter.string(from: NSNumber(value: totalVolume)) ?? "\(Int(totalVolume))") \(weightUnit)"
    }
}
```

- [ ] Add state to `WorkoutLoggingView`:

```swift
@State private var workoutSummary: WorkoutSummary? = nil
@AppStorage("weightUnit") private var weightUnit: String = "kg"
```

- [ ] Replace `saveWorkout()` in `WorkoutLoggingView`:

```swift
private func saveWorkout() {
    let duration = TimeInterval(elapsedSeconds)
    let completedLogs = logs.filter(\.completed)

    let totalVolume = completedLogs
        .flatMap(\.completedSetLogs)
        .reduce(0.0) { acc, set in
            let w = Double(set.weight.replacingOccurrences(of: ",", with: ".").prefix { $0.isNumber || $0 == "." }) ?? 0
            let r = Int(set.reps.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? 0
            return acc + (w * Double(r))
        }

    var newPRs: [(String, Double)] = []
    let historicalSessions = workoutStore.sessions
    for log in completedLogs {
        let hist = bestE1RM(for: log.name, in: historicalSessions)
        let sessionBest = log.completedSetLogs.compactMap { set -> Double? in
            let w = Double(set.weight.replacingOccurrences(of: ",", with: ".").prefix { $0.isNumber || $0 == "." }) ?? 0
            let r = Int(set.reps.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? 0
            guard w > 0, r > 0 else { return nil }
            return w * (1.0 + Double(r) / 30.0)
        }.max()
        if let best = sessionBest, (hist == nil || best > hist!) {
            newPRs.append((log.name, best))
        }
    }

    let session = WorkoutSession(template: template, exerciseLogs: completedLogs, notes: notes)
    workoutStore.save(session)
    toastManager.show("Workout Saved!")
    workoutSummary = WorkoutSummary(
        duration: duration,
        exerciseCount: completedLogs.count,
        totalVolume: totalVolume,
        weightUnit: weightUnit,
        prs: newPRs
    )
}
```

- [ ] Add `.sheet` to `WorkoutLoggingView.body` (after `.toolbar`):

```swift
.sheet(item: $workoutSummary) { summary in
    WorkoutCompletionView(summary: summary, onDone: { dismiss() })
        .presentationDetents([.medium, .large])
}
```

For `WorkoutSummary` to work with `.sheet(item:)` it must be `Identifiable`. Add conformance:

```swift
struct WorkoutSummary: Identifiable {
    let id = UUID()
    // ... rest of fields unchanged
```

- [ ] Add `WorkoutCompletionView` to `MainApp.swift` just before `WorkoutLoggingView`:

```swift
struct WorkoutCompletionView: View {
    let summary: WorkoutSummary
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(FitnessUI.iosGreen)
                    .padding(.top, 32)
                Text("Workout Complete!")
                    .font(.title2.bold())
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 24)

            IOSCard {
                HStack(spacing: 0) {
                    statCell(value: summary.formattedDuration, label: "Duration")
                    Divider().frame(height: 40)
                    statCell(value: "\(summary.exerciseCount)", label: "Exercises")
                    Divider().frame(height: 40)
                    statCell(value: summary.formattedVolume, label: "Volume")
                }
                .padding(.vertical, 16)
            }
            .padding(.top, 8)

            if !summary.prs.isEmpty {
                SectionHeader(title: "Personal Records")
                IOSCard {
                    ForEach(summary.prs, id: \.name) { pr in
                        HStack {
                            Text("⚡")
                            Text(pr.name).font(.system(size: 17)).foregroundStyle(.primary)
                            Spacer()
                            Text(String(format: "%.1f \(summary.weightUnit) e1RM", pr.e1RM))
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(FitnessUI.iosYellow)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        if pr.name != summary.prs.last?.name { Divider().padding(.leading, 16) }
                    }
                }
            }

            Spacer()

            Button(action: onDone) {
                Text("Done")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(FitnessUI.iosGreen)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .padding()
        }
        .background(FitnessUI.background.ignoresSafeArea())
    }

    @ViewBuilder
    private func statCell(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 20, weight: .bold, design: .rounded)).foregroundStyle(.primary)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
```

- [ ] Press **Cmd+B** — zero errors. Run: complete a workout → summary sheet slides up showing duration, exercise count, volume, and any PRs.
