# Group 3 — New Tools Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add plate calculator, custom exercises, and body weight tracking.

**Architecture:** Two new stores in `AppServices.swift` (CustomExerciseStore, BodyWeightStore). BodyWeightLog struct in `WorkoutModels.swift`. All views in `MainApp.swift`. FitnessApp injects two new environment objects.

**Tech Stack:** SwiftUI, Swift Charts (import Charts), JSON persistence via resolvedURL

---

## Task 1: BodyWeightLog struct + BodyWeightStore + CustomExerciseStore

**Files:** `WorkoutModels.swift`, `AppServices.swift`

- [ ] Add `BodyWeightLog` to `WorkoutModels.swift`, before `ActivityType`:

```swift
struct BodyWeightLog: Identifiable, Codable {
    let id: UUID
    let date: Date
    let calendarDate: String
    let weight: Double
    let unit: String

    init(weight: Double, unit: String, date: Date = Date()) {
        self.id = UUID()
        self.date = date
        self.calendarDate = WorkoutSession.calendarDateString(for: date)
        self.weight = weight
        self.unit = unit
    }
}
```

- [ ] Add `CustomExerciseStore` to `AppServices.swift` after `ProtectionStore`:

```swift
// MARK: - 11. CUSTOM EXERCISE STORE
@MainActor
final class CustomExerciseStore: ObservableObject {
    @Published private(set) var exercises: [ExerciseDefinition] = []
    private let fileName = "custom-exercises.json"

    func load() {
        guard let data = try? Data(contentsOf: storeURL) else { return }
        do { exercises = try JSONDecoder.fitness.decode([ExerciseDefinition].self, from: data) }
        catch { print("[CustomExerciseStore] Decode error: \(error)") }
    }

    func add(_ exercise: ExerciseDefinition) {
        exercises.append(exercise)
        persist()
    }

    func delete(at offsets: IndexSet) {
        exercises.remove(atOffsets: offsets)
        persist()
    }

    private func persist() {
        do {
            let data = try JSONEncoder.fitness.encode(exercises)
            try data.write(to: storeURL, options: [.atomic])
        } catch { print("[CustomExerciseStore] Persist error: \(error)") }
    }

    private var storeURL: URL { resolvedURL(for: fileName) }
}
```

- [ ] Add `BodyWeightStore` to `AppServices.swift` after `CustomExerciseStore`:

```swift
// MARK: - 12. BODY WEIGHT STORE
@MainActor
final class BodyWeightStore: ObservableObject {
    @Published private(set) var logs: [BodyWeightLog] = []
    private let fileName = "body-weight-logs.json"

    func load() {
        guard let data = try? Data(contentsOf: storeURL) else { return }
        do { logs = try JSONDecoder.fitness.decode([BodyWeightLog].self, from: data).sorted { $0.date > $1.date } }
        catch { print("[BodyWeightStore] Decode error: \(error)") }
    }

    func add(_ log: BodyWeightLog) {
        logs.insert(log, at: 0)
        logs.sort { $0.date > $1.date }
        persist()
    }

    func delete(at offsets: IndexSet) {
        logs.remove(atOffsets: offsets)
        persist()
    }

    var last90Days: [BodyWeightLog] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -90, to: Date())!
        return logs.filter { $0.date >= cutoff }.sorted { $0.date < $1.date }
    }

    private func persist() {
        do {
            let data = try JSONEncoder.fitness.encode(logs)
            try data.write(to: storeURL, options: [.atomic])
        } catch { print("[BodyWeightStore] Persist error: \(error)") }
    }

    private var storeURL: URL { resolvedURL(for: fileName) }
}
```

- [ ] Press **Cmd+B** — zero errors.

---

## Task 2: Inject new stores in FitnessApp

**Files:** `MainApp.swift`

- [ ] In `FitnessApp`, add two new `@StateObject` properties:

```swift
@StateObject private var customExerciseStore = CustomExerciseStore()
@StateObject private var bodyWeightStore = BodyWeightStore()
```

- [ ] In `FitnessApp.body`, add to the environment chain:

```swift
.environmentObject(customExerciseStore)
.environmentObject(bodyWeightStore)
```

- [ ] In the `.onAppear` block, add:

```swift
customExerciseStore.load()
bodyWeightStore.load()
```

- [ ] Press **Cmd+B** — zero errors.

---

## Task 3: Plate Calculator

**Files:** `MainApp.swift`

- [ ] Add `PlateCalculatorView` before `// MARK: - RADAR CHART VIEW`:

```swift
// MARK: - PLATE CALCULATOR
struct PlateCalculatorView: View {
    let targetWeight: String
    let weightUnit: String
    @Environment(\.dismiss) var dismiss

    private let barWeightKg = 20.0
    private let platesKg = [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25]

    private var calculationResult: (perSide: [(Double, Int)], remainder: Double)? {
        let normalized = targetWeight.replacingOccurrences(of: ",", with: ".")
        guard let target = Double(normalized.prefix { $0.isNumber || $0 == "." }), target > 0 else { return nil }

        let targetKg = weightUnit == "lbs" ? target * 0.453592 : target
        let barKg = weightUnit == "lbs" ? barWeightKg / 0.453592 * 0.453592 : barWeightKg
        var remaining = max(0, (targetKg - barKg) / 2.0)

        var perSide: [(Double, Int)] = []
        for plate in platesKg {
            let count = Int(remaining / plate)
            if count > 0 {
                let displayWeight = weightUnit == "lbs" ? plate / 0.453592 : plate
                perSide.append((displayWeight.rounded(toPlaces: 2), count))
                remaining -= Double(count) * plate
            }
        }
        return (perSide, remaining)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    SectionHeader(title: "Target: \(targetWeight) \(weightUnit)")

                    if let result = calculationResult {
                        IOSCard {
                            VStack(alignment: .leading, spacing: 0) {
                                HStack {
                                    IconBadge(systemName: "scalemass.fill", tint: FitnessUI.iosBlue)
                                    Text("Bar").font(.system(size: 17)).foregroundStyle(.primary)
                                    Spacer()
                                    Text("\(weightUnit == "lbs" ? "44" : "20") \(weightUnit)")
                                        .font(.system(size: 17)).foregroundStyle(.secondary)
                                }
                                .padding(.horizontal, 16).padding(.vertical, 12)

                                Divider().padding(.leading, 56)

                                ForEach(result.perSide, id: \.0) { plate, count in
                                    HStack {
                                        IconBadge(systemName: "circle.fill", tint: FitnessUI.iosOrange)
                                        Text("\(count)× \(formatWeight(plate)) \(weightUnit)")
                                            .font(.system(size: 17)).foregroundStyle(.primary)
                                        Spacer()
                                        Text("per side")
                                            .font(.system(size: 13)).foregroundStyle(.secondary)
                                    }
                                    .padding(.horizontal, 16).padding(.vertical, 12)
                                    if plate != result.perSide.last?.0 { Divider().padding(.leading, 56) }
                                }

                                if result.perSide.isEmpty {
                                    Text("Just the bar (\(weightUnit == "lbs" ? "44" : "20") \(weightUnit))")
                                        .font(.subheadline).foregroundStyle(.secondary)
                                        .padding(16)
                                }
                            }
                        }

                        if result.remainder > 0.05 {
                            IOSCard {
                                HStack {
                                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(FitnessUI.iosYellow)
                                    Text(String(format: "Nearest achievable: %.2f \(weightUnit)", Double(targetWeight.replacingOccurrences(of: ",", with: ".")) ?? 0 - result.remainder * 2))
                                        .font(.subheadline).foregroundStyle(.secondary)
                                }
                                .padding(16)
                            }
                            .padding(.top, 8)
                        }
                    } else {
                        IOSCard {
                            Text("Enter a valid weight to calculate plates.")
                                .font(.subheadline).foregroundStyle(.secondary)
                                .padding(20)
                        }
                    }

                    Spacer(minLength: 40)
                }
            }
            .background(FitnessUI.background.ignoresSafeArea())
            .navigationTitle("Plate Calculator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.foregroundStyle(FitnessUI.iosBlue)
                }
            }
        }
    }

    private func formatWeight(_ w: Double) -> String {
        w.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(w))" : String(format: "%.2g", w)
    }
}

private extension Double {
    func rounded(toPlaces places: Int) -> Double {
        let divisor = pow(10.0, Double(places))
        return (self * divisor).rounded() / divisor
    }
}
```

- [ ] Add plate calculator button in `ExerciseDetailLogView`. Find the weight TextField and add a button after the entire set `HStack`:

```swift
// In ExerciseDetailLogView, find the weight TextField block.
// Add a state variable at the top of ExerciseDetailLogView:
@State private var showingPlateCalculator = false
@State private var plateTargetWeight = ""
```

- [ ] Add the calculator sheet trigger. In `ExerciseDetailLogView`, find `.alert("Unsaved Changes"` and add before it:

```swift
.sheet(isPresented: $showingPlateCalculator) {
    PlateCalculatorView(targetWeight: plateTargetWeight, weightUnit: weightUnit)
        .presentationDetents([.medium])
}
```

- [ ] Add a small barbell button inside the set row HStack in `ExerciseDetailLogView`, after the weight TextField block (before the PR badge block):

```swift
// After: .focused($isInputActive)   and before the PR badge let block
Button(action: {
    plateTargetWeight = setVal.weight
    showingPlateCalculator = true
}) {
    Image(systemName: "scalemass")
        .font(.system(size: 16))
        .foregroundStyle(setVal.weight.isEmpty ? Color.secondary.opacity(0.4) : FitnessUI.iosBlue)
}
.buttonStyle(.plain)
.disabled(setVal.weight.isEmpty)
```

- [ ] Press **Cmd+B**. Test: open an exercise, enter a weight like "100" in a set, tap the scale icon — plate calculator sheet shows "2×20kg, 1×10kg per side".

---

## Task 4: Custom Exercises

**Files:** `MainApp.swift`

- [ ] Add `CustomExerciseFormView` before `ExerciseSelectionView`:

```swift
struct CustomExerciseFormView: View {
    @EnvironmentObject var customExerciseStore: CustomExerciseStore
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var muscleGroup: MuscleGroup = .fullBody
    @State private var exerciseType: ExerciseType = .weight
    @FocusState private var nameFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section("Exercise Details") {
                    TextField("Exercise name", text: $name)
                        .focused($nameFocused)
                    Picker("Muscle Group", selection: $muscleGroup) {
                        ForEach(MuscleGroup.allCases) { g in Text(g.rawValue).tag(g) }
                    }
                    Picker("Type", selection: $exerciseType) {
                        ForEach(ExerciseType.allCases) { t in Text(t.rawValue).tag(t) }
                    }
                }
                .listRowBackground(FitnessUI.card)
            }
            .scrollContentBackground(.hidden)
            .background(FitnessUI.background.ignoresSafeArea())
            .navigationTitle("New Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { nameFocused = true }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.foregroundStyle(FitnessUI.iosBlue)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                        customExerciseStore.add(ExerciseDefinition(
                            name: name.trimmingCharacters(in: .whitespaces),
                            muscleGroup: muscleGroup,
                            type: exerciseType
                        ))
                        dismiss()
                    }
                    .foregroundStyle(FitnessUI.iosBlue)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
```

- [ ] Update `ExerciseSelectionView` to consume `CustomExerciseStore`. Add to the struct:

```swift
@EnvironmentObject var customExerciseStore: CustomExerciseStore
@State private var showingAddCustom = false
```

- [ ] In `ExerciseSelectionView.body`, inside the `List` when `searchText.isEmpty`, add a "My Exercises" section before the muscle groups:

```swift
if !customExerciseStore.exercises.isEmpty {
    Section("My Exercises") {
        ForEach(customExerciseStore.exercises) { exercise in
            Button(action: { onSelect(exercise); isPresented = false }) {
                IOSRow(
                    icon: FitnessUI.iconFor(exercise: exercise.name, defaultIcon: exercise.systemImage),
                    tint: FitnessUI.iosPurple,
                    label: exercise.name,
                    sublabel: "\(exercise.muscleGroup.rawValue) · \(exercise.type.rawValue)"
                )
            }
            .listRowBackground(FitnessUI.card)
        }
        .onDelete { customExerciseStore.delete(at: $0) }
    }
}
```

- [ ] In the search results `ForEach`, also include custom exercises:

```swift
var filteredExercises: [ExerciseDefinition] {
    guard !searchText.isEmpty else { return [] }
    let all = ExerciseDatabase.all + customExerciseStore.exercises
    return all.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
}
```

- [ ] Add "New Exercise" toolbar button to `ExerciseSelectionView`:

```swift
// In the toolbar, alongside the Cancel button:
ToolbarItem(placement: .topBarTrailing) {
    Button(action: { showingAddCustom = true }) {
        Image(systemName: "plus").foregroundStyle(FitnessUI.iosBlue)
    }
}
```

- [ ] Add `.sheet` to `ExerciseSelectionView.body`:

```swift
.sheet(isPresented: $showingAddCustom) {
    CustomExerciseFormView()
}
```

- [ ] Press **Cmd+B**. Test: Plan → edit a workout → Add Exercise → tap "+" → create "Cable Hip Abduction" → it appears in "My Exercises" section and in search.

---

## Task 5: Body Weight Tracking

**Files:** `MainApp.swift`

- [ ] Add `BodyWeightView` before `// MARK: - 7. SETTINGS & PLAN`:

```swift
// MARK: - BODY WEIGHT VIEW
struct BodyWeightView: View {
    @EnvironmentObject var bodyWeightStore: BodyWeightStore
    @AppStorage("weightUnit") private var weightUnit: String = "kg"
    @State private var showingLogSheet = false
    @State private var newWeightText = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                PageHeader(title: "Body Weight", subtitle: nil)

                if bodyWeightStore.last90Days.count >= 2 {
                    SectionHeader(title: "Last 90 Days")
                    IOSCard {
                        BodyWeightChartView(logs: bodyWeightStore.last90Days, unit: weightUnit)
                            .frame(height: 180)
                            .padding(16)
                    }
                }

                SectionHeader(title: "History")
                IOSCard {
                    if bodyWeightStore.logs.isEmpty {
                        Text("No entries yet. Tap + to log your weight.")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 32)
                    } else {
                        ForEach(bodyWeightStore.logs) { log in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(FitnessUI.dateString(log.date))
                                        .font(.system(size: 17)).foregroundStyle(.primary)
                                }
                                Spacer()
                                Text(String(format: "%.1f \(log.unit)", log.weight))
                                    .font(.system(size: 17, weight: .semibold)).foregroundStyle(.primary)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 12)
                            if log.id != bodyWeightStore.logs.last?.id { Divider().padding(.leading, 16) }
                        }
                    }
                }

                Spacer(minLength: 40)
            }
        }
        .background(FitnessUI.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: { newWeightText = ""; showingLogSheet = true }) {
                    Image(systemName: "plus").foregroundStyle(FitnessUI.iosBlue)
                }
            }
        }
        .sheet(isPresented: $showingLogSheet) {
            NavigationStack {
                Form {
                    Section("Today's Weight") {
                        HStack {
                            TextField("0.0", text: $newWeightText)
                                .keyboardType(.decimalPad)
                            Text(weightUnit).foregroundStyle(.secondary)
                        }
                    }
                    .listRowBackground(FitnessUI.card)
                }
                .scrollContentBackground(.hidden)
                .background(FitnessUI.background.ignoresSafeArea())
                .navigationTitle("Log Weight")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { showingLogSheet = false }.foregroundStyle(FitnessUI.iosBlue)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            let normalized = newWeightText.replacingOccurrences(of: ",", with: ".")
                            if let w = Double(normalized), w > 0 {
                                bodyWeightStore.add(BodyWeightLog(weight: w, unit: weightUnit))
                                showingLogSheet = false
                            }
                        }
                        .foregroundStyle(FitnessUI.iosBlue)
                        .disabled(Double(newWeightText.replacingOccurrences(of: ",", with: ".")) == nil)
                    }
                }
            }
            .presentationDetents([.height(200)])
        }
    }
}

struct BodyWeightChartView: View {
    let logs: [BodyWeightLog]
    let unit: String

    var body: some View {
        if #available(iOS 16.0, *) {
            BodyWeightChartContent(logs: logs, unit: unit)
        } else {
            Text("Chart requires iOS 16+").font(.caption).foregroundStyle(.secondary)
        }
    }
}

@available(iOS 16.0, *)
struct BodyWeightChartContent: View {
    let logs: [BodyWeightLog]
    let unit: String

    var body: some View {
        Charts.Chart(logs) { log in
            Charts.LineMark(
                x: .value("Date", log.date),
                y: .value("Weight", log.weight)
            )
            .foregroundStyle(FitnessUI.iosBlue)
            .interpolationMethod(.catmullRom)

            Charts.PointMark(
                x: .value("Date", log.date),
                y: .value("Weight", log.weight)
            )
            .foregroundStyle(FitnessUI.iosBlue)
            .symbolSize(30)
        }
        .chartYAxis {
            Charts.AxisMarks(position: .leading)
        }
    }
}
```

Note: The chart uses `import Charts` which is already available in iOS 16+. Add `import Charts` at the top of `MainApp.swift`.

- [ ] Add `import Charts` at the top of `MainApp.swift`, after `import HealthKit`.

- [ ] Add `BodyWeightView` navigation link to `SettingsView`. In the "Personalise" section, before the "Lower Body Protection" link:

```swift
NavigationLink(destination: BodyWeightView()) {
    Text("Body Weight")
}
.listRowBackground(FitnessUI.card)
```

- [ ] Press **Cmd+B** — zero errors. Run app: Settings → Body Weight → tap + → enter weight → it appears in the list. After 2+ entries, a line chart appears.
