//
//  WorkoutLoggingView.swift
//  Fitness tracker
//
//  The most-used screen in the app, redesigned to consume the new
//  DesignTokens / ExerciseIcon system. Hosts:
//
//    • WorkoutLoggingView      — top-level logging surface
//    • TimerHeader             — sticky elapsed-time + finish CTA (perf-isolated)
//    • HevyExerciseBlock       — per-exercise card with sets table
//    • HevySetRow / EquatableSetRowContainer — equatable single-row redraw scope
//    • WorkoutCompletionView   — post-finish summary sheet
//    • WorkoutSummary          — value type fed to the completion sheet
//    • ExerciseDetailLogView   — detailed editor reachable from a block
//    • WorkoutSessionDetailView— historical session review
//    • ActivityDetailView      — single activity edit
//    • ActivityLoggingView     — log a new activity / wellness session
//
//  Migrated from MainApp.swift (Wave 2B). All visual chrome routes through
//  DesignTokens; all exercise visuals route through ExerciseIcon.
//
//  Reference: docs/superpowers/specs/2026-05-01-ui-overhaul-design.md §4.5, §5
//

import SwiftUI
import UIKit


// MARK: - Hevy Exercise Block

struct HevyExerciseBlock: View {
    @Binding var log: ExerciseLog
    let prevWeights: [String]
    let template: ExerciseTemplate?
    let bestPreviousE1RM: Double?

    @AppStorage("weightUnit") private var weightUnit: String = "kg"
    @State private var isExpanded = false
    @State private var showingDetail = false
    @State private var showingPlateCalculatorIndex: Int? = nil

    private func prevText(for idx: Int) -> String {
        let w = idx < prevWeights.count ? prevWeights[idx] : (prevWeights.last ?? "")
        guard !w.isEmpty else { return "–" }
        return "\(w) \(weightUnit)"
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header — exercise icon + name
            HStack(spacing: DesignTokens.Spacing.m) {
                ExerciseIcon(name: log.name, size: .medium)

                VStack(alignment: .leading, spacing: 2) {
                    Text(log.name)
                        .font(.titleMedium)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }

                Spacer()

                if log.completed {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(DesignTokens.Status.success)
                        .transition(.scale.combined(with: .opacity))
                }
                Button { showingDetail = true } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .padding(.leading, 4)
                        .frame(minWidth: 30, minHeight: 30)
                }
                .buttonStyle(.plain)

                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 18)
            }
            .padding(.horizontal, DesignTokens.Spacing.l)
            .padding(.top, DesignTokens.Spacing.m)
            .padding(.bottom, DesignTokens.Spacing.s)
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(DesignTokens.Motion.snap) {
                    isExpanded.toggle()
                }
            }

            if isExpanded {
                VStack(spacing: 0) {
                    if let template {
                        Text(template.notes.isEmpty
                             ? "\(template.targetSets) x \(template.targetReps)"
                             : template.notes)
                            .font(.captionMain)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, DesignTokens.Spacing.l)
                            .padding(.bottom, DesignTokens.Spacing.s)
                    }

            // Column headers
            HStack(spacing: 0) {
                Text("SET").frame(width: 44, alignment: .center)
                Text("PREVIOUS").frame(maxWidth: .infinity, alignment: .leading)
                Text(weightUnit.uppercased()).frame(width: 64, alignment: .center)
                Text("REPS").frame(width: 96, alignment: .center).padding(.leading, 6)
                Spacer().frame(width: 40)
            }
            .font(.system(size: 11, weight: .semibold))
            .tracking(0.4)
            .foregroundStyle(.secondary)
            .padding(.horizontal, DesignTokens.Spacing.m)
            .padding(.bottom, 6)

            Rectangle()
                .fill(DesignTokens.Surface.divider)
                .frame(height: DesignTokens.Stroke.hairline)
                .padding(.horizontal, DesignTokens.Spacing.s)

            // Set rows — wrapped in EquatableView so unrelated rows skip redraw.
            ForEach($log.setLogs) { $set in
                let setVal = $set.wrappedValue
                let idx = log.setLogs.firstIndex(where: { $0.id == setVal.id }) ?? 0
                let snapshot = SetRowSnapshot(
                    setNumber: setVal.setNumber,
                    completed: setVal.completed,
                    reps: setVal.reps,
                    weight: setVal.weight,
                    prevDisplay: prevText(for: idx),
                    exerciseType: log.type,
                    bestPreviousE1RM: bestPreviousE1RM,
                    weightUnit: weightUnit
                )
                EquatableView(content: EquatableSetRow(
                    snapshot: snapshot,
                    onWeightChange: { newValue in $set.weight.wrappedValue = newValue },
                    onRepsChange:   { newValue in $set.reps.wrappedValue   = newValue },
                    onToggleCompleted: {
                        withAnimation(DesignTokens.Motion.snap) {
                            $set.completed.wrappedValue.toggle()
                        }
                        if $set.completed.wrappedValue {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                    },
                    onShowPlateCalculator: {
                        showingPlateCalculatorIndex = idx
                    }
                ))
                if setVal.id != log.setLogs.last?.id {
                    Rectangle()
                        .fill(DesignTokens.Surface.divider)
                        .frame(height: DesignTokens.Stroke.hairline)
                        .padding(.horizontal, DesignTokens.Spacing.s)
                }
            }

            Rectangle()
                .fill(DesignTokens.Surface.divider)
                .frame(height: DesignTokens.Stroke.hairline)
                .padding(.horizontal, DesignTokens.Spacing.s)

            // Add Set
            Button {
                let nextNum = log.setLogs.count + 1
                let lastWeight = log.setLogs.last?.weight ?? ""
                log.setLogs.append(ExerciseSetLog(
                    setNumber: nextNum,
                    reps: template?.targetReps ?? "10",
                    weight: lastWeight
                ))
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .semibold))
                    Text("Add Set")
                }
                .font(.subhead.weight(.medium))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.m)
            }
            .buttonStyle(.plain)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(DesignTokens.Surface.card)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous)
                .stroke(isExpanded ? DesignTokens.Brand.blue500 : Color.clear, lineWidth: 2)
        )
        .cardSurface(cornerRadius: DesignTokens.Radius.l)
        .sheet(isPresented: $showingDetail) {
            NavigationStack {
                ExerciseDetailLogView(log: $log,
                                      template: template,
                                      bestPreviousE1RM: bestPreviousE1RM)
            }
            .presentationDetents([.large])
        }
        .sheet(item: Binding(
            get: { showingPlateCalculatorIndex.map { PlateSheetItem(setIndex: $0) } },
            set: { showingPlateCalculatorIndex = $0?.setIndex }
        )) { item in
            let weight = log.setLogs.indices.contains(item.setIndex)
                ? log.setLogs[item.setIndex].weight : ""
            PlateCalculatorView(targetWeight: weight, weightUnit: weightUnit)
                .presentationDetents([.medium])
        }
    }
}

private struct PlateSheetItem: Identifiable {
    let setIndex: Int
    var id: Int { setIndex }
}

// MARK: - Workout Logging View

struct WorkoutLoggingView: View {
    let template: WorkoutTemplate

    @EnvironmentObject var workoutStore: WorkoutStore
    @EnvironmentObject var toastManager: ToastManager
    @Environment(\.dismiss) var dismiss

    @State private var logs: [ExerciseLog]
    @State private var prevWeightsMap: [UUID: [String]] = [:]
    /// Memoized e1RM lookup — built once at init, updated when an exercise
    /// is added. Avoids the per-render scan over `workoutStore.sessions`.
    @State private var bestE1RMByName: [String: Double] = [:]
    @State private var notes: String = ""
    @State private var workoutSummary: WorkoutSummary? = nil
    @State private var showingExercisePicker = false
    @State private var showDiscardAlert = false
    @AppStorage("weightUnit") private var weightUnit: String = "kg"
    @FocusState private var isInputActive: Bool

    init(template: WorkoutTemplate, sessions: [WorkoutSession]) {
        self.template = template

        var prevMap = [UUID: [String]]()
        let builtLogs = template.exercises.map { ex -> ExerciseLog in
            var log = ExerciseLog(template: ex)
            let prev = previousWeights(for: ex, in: sessions)
            prevMap[log.id] = prev
            for i in log.setLogs.indices {
                log.setLogs[i].weight = i < prev.count ? prev[i] : (prev.last ?? "")
            }
            return log
        }
        _logs = State(initialValue: builtLogs)
        _prevWeightsMap = State(initialValue: prevMap)

        // Build the e1RM map once. Names are stable, so even if the user
        // adds an exercise later we just append to the map.
        var e1RMMap = [String: Double]()
        for ex in template.exercises {
            if e1RMMap[ex.name] == nil, let best = bestE1RM(for: ex.name, in: sessions) {
                e1RMMap[ex.name] = best
            }
        }
        _bestE1RMByName = State(initialValue: e1RMMap)
    }

    var body: some View {
        VStack(spacing: 0) {

            // Sticky timer header — stays pinned above the scroll view.
            // It owns its own ticker so the parent isn't invalidated each second.
            TimerHeader(
                title: template.title,
                estimatedMinutes: template.estimatedMinutes,
                canFinish: logs.contains { $0.completed },
                onFinish: { seconds in saveWorkout(elapsedSeconds: seconds) }
            )

            ScrollView {
                LazyVStack(spacing: DesignTokens.Spacing.m) {
                    ForEach($logs) { $log in
                        let logVal = $log.wrappedValue
                        HevyExerciseBlock(
                            log: $log,
                            prevWeights: prevWeightsMap[logVal.id] ?? [],
                            template: template.exercises.first { $0.id == logVal.exerciseId },
                            bestPreviousE1RM: bestE1RMByName[logVal.name]
                        )
                    }

                    // Outlined "Add Exercise" CTA — chest tint, no fill.
                    Button { showingExercisePicker = true } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .semibold))
                            Text("Add Exercise")
                                .font(.subhead.weight(.semibold))
                        }
                        .foregroundStyle(DesignTokens.Muscle.chest)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DesignTokens.Spacing.m + 2)
                        .background(
                            RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous)
                                .strokeBorder(DesignTokens.Muscle.chest,
                                              lineWidth: DesignTokens.Stroke.normal)
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(.top, DesignTokens.Spacing.xs)

                    SectionHeader(title: "Notes")
                    IOSCard {
                        TextField("How was the workout?", text: $notes, axis: .vertical)
                            .font(.bodyMain)
                            .lineLimit(3...6)
                            .padding(DesignTokens.Spacing.l)
                            .foregroundStyle(.primary)
                            .focused($isInputActive)
                    }

                    Button { showDiscardAlert = true } label: {
                        Text("Discard Workout")
                            .font(.subhead)
                            .foregroundStyle(DesignTokens.Status.danger)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, DesignTokens.Spacing.m)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, DesignTokens.Spacing.s)
                    .padding(.bottom, DesignTokens.Spacing.xxl)
                }
                .padding(.horizontal, DesignTokens.Spacing.l)
                .padding(.top, DesignTokens.Spacing.m)
            }
        }
        .background(DesignTokens.Surface.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .sheet(item: $workoutSummary) { summary in
            WorkoutCompletionView(summary: summary, onDone: { dismiss() })
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showingExercisePicker) {
            ExerciseSelectionView(isPresented: $showingExercisePicker) { selectedDef in
                let t = ExerciseTemplate(
                    name: selectedDef.name,
                    targetSets: 3,
                    targetReps: "10",
                    notes: "",
                    type: selectedDef.type,
                    muscleGroup: selectedDef.muscleGroup,
                    systemImage: selectedDef.systemImage
                )
                var newLog = ExerciseLog(template: t)
                let prev = previousWeights(for: t, in: workoutStore.sessions)
                for i in newLog.setLogs.indices {
                    newLog.setLogs[i].weight = i < prev.count ? prev[i] : (prev.last ?? "")
                }
                prevWeightsMap[newLog.id] = prev
                if bestE1RMByName[newLog.name] == nil,
                   let best = bestE1RM(for: newLog.name, in: workoutStore.sessions) {
                    bestE1RMByName[newLog.name] = best
                }
                logs.append(newLog)
            }
        }
        .alert("Discard Workout?", isPresented: $showDiscardAlert) {
            Button("Discard", role: .destructive) { dismiss() }
            Button("Cancel", role: .cancel) { }
        } message: { Text("This workout will not be saved.") }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isInputActive = false }
            }
        }
    }

    private func saveWorkout(elapsedSeconds: Int) {
        let duration = TimeInterval(elapsedSeconds)
        let completedLogs = logs.filter(\.completed)

        let totalVolume = completedLogs
            .flatMap(\.completedSetLogs)
            .reduce(0.0) { acc, set in
                let w = Double(set.weight.replacingOccurrences(of: ",", with: ".").prefix { $0.isNumber || $0 == "." }) ?? 0
                let r = Int(set.reps.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? 0
                return acc + (w * Double(r))
            }

        var newPRs: [(name: String, e1RM: Double)] = []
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
                newPRs.append((name: log.name, e1RM: best))
            }
        }

        let session = WorkoutSession(template: template,
                                     exerciseLogs: completedLogs,
                                     notes: notes,
                                     durationSeconds: elapsedSeconds)
        workoutStore.save(session)
        workoutSummary = WorkoutSummary(
            duration: duration,
            exerciseCount: completedLogs.count,
            totalVolume: totalVolume,
            weightUnit: weightUnit,
            prs: newPRs
        )
    }
}

// MARK: - Exercise Detail Log View

struct ExerciseDetailLogView: View {
    @Binding var log: ExerciseLog
    let template: ExerciseTemplate?
    let bestPreviousE1RM: Double?
    @Environment(\.dismiss) var dismiss

    @State private var draftLog: ExerciseLog
    @State private var showingUnsavedAlert = false
    @State private var showingPlateCalculator = false
    @State private var plateTargetWeight = ""
    @FocusState private var isInputActive: Bool

    @AppStorage("weightUnit") private var weightUnit: String = "kg"

    init(log: Binding<ExerciseLog>, template: ExerciseTemplate?, bestPreviousE1RM: Double? = nil) {
        self._log = log
        self.template = template
        self.bestPreviousE1RM = bestPreviousE1RM
        self._draftLog = State(initialValue: log.wrappedValue)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Instruction panel: real bundled video plus short coaching cue.
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.m) {
                HStack(spacing: DesignTokens.Spacing.m) {
                    ExerciseIcon(name: draftLog.name, size: .medium)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(draftLog.name)
                            .font(.titleMedium)
                            .foregroundStyle(.primary)
                        if let template {
                            Text("Target: \(template.targetSets) sets x \(template.targetReps)")
                                .font(.captionMain)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                }

                if let media = ExerciseMediaCatalog.media(forExerciseName: draftLog.name) {
                    ExerciseVideoPlayer(media: media)
                    Text(media.coachingText)
                        .font(.subhead)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, DesignTokens.Spacing.l)
            .padding(.vertical, DesignTokens.Spacing.l)
            .background(DesignTokens.Surface.card)

            Rectangle()
                .fill(DesignTokens.Surface.divider)
                .frame(height: DesignTokens.Stroke.hairline)

            List {
                Section {
                    HStack {
                        Text("SET").frame(width: 40, alignment: .leading)
                        Spacer()
                        Text("REPS").frame(width: 112, alignment: .center)
                        Spacer()
                        Text("WEIGHT").frame(width: 70, alignment: .center)
                    }
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(.vertical, DesignTokens.Spacing.s)
                    .listRowBackground(DesignTokens.Surface.card.opacity(0.5))

                    ForEach($draftLog.setLogs) { $set in
                        let setVal = $set.wrappedValue
                        HStack {
                            Button(action: {
                                if let index = draftLog.setLogs.firstIndex(where: { $0.id == setVal.id }) {
                                    deleteSet(at: IndexSet(integer: index))
                                }
                            }) {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundStyle(DesignTokens.Status.danger)
                                    .font(.title3)
                            }
                            .buttonStyle(.plain)

                            ZStack {
                                Circle()
                                    .fill(setVal.completed
                                          ? AnyShapeStyle(LinearGradient.energy(DesignTokens.Status.success))
                                          : AnyShapeStyle(Color.secondary.opacity(0.18)))
                                    .frame(width: 30, height: 30)
                                Text("\(setVal.setNumber)")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundStyle(setVal.completed ? .white : .secondary)
                            }
                            .frame(width: 36)

                            Spacer()

                            TextField("0", text: $set.reps)
                                .keyboardType(.default)
                                .multilineTextAlignment(.center)
                                .frame(width: 112)
                                .textFieldStyle(.roundedBorder)
                                .focused($isInputActive)

                            Spacer()

                            TextField(weightUnit, text: $set.weight)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 70)
                                .focused($isInputActive)

                            if template?.type == .weight || template?.type == nil {
                                Button(action: {
                                    plateTargetWeight = setVal.weight
                                    showingPlateCalculator = true
                                }) {
                                    Image(systemName: "scalemass")
                                        .font(.system(size: 15))
                                        .foregroundStyle(setVal.weight.isEmpty
                                                         ? Color.secondary.opacity(0.3)
                                                         : DesignTokens.Muscle.chest)
                                }
                                .buttonStyle(.plain)
                                .disabled(setVal.weight.isEmpty)
                            }

                            let setW = Double(setVal.weight.replacingOccurrences(of: ",", with: ".").prefix { $0.isNumber || $0 == "." }) ?? 0
                            let setR = Int(setVal.reps.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? 0
                            if setW > 0, setR > 0, let best = bestPreviousE1RM {
                                let current = setW * (1.0 + Double(setR) / 30.0)
                                if current > best {
                                    Text("PR")
                                        .font(.system(size: 11, weight: .black))
                                        .foregroundStyle(DesignTokens.Status.pr)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 4)
                                        .background(DesignTokens.Status.pr.opacity(0.18))
                                        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.xs, style: .continuous))
                                        .transition(.scale(scale: 0.5).combined(with: .opacity))
                                        .onAppear {
                                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                                        }
                                }
                            }
                        }
                        .listRowBackground(DesignTokens.Surface.card)
                    }
                    .onDelete(perform: deleteSet)

                    Button {
                        let nextSetNumber = draftLog.setLogs.count + 1
                        draftLog.setLogs.append(ExerciseSetLog(
                            setNumber: nextSetNumber,
                            completed: false,
                            reps: template?.targetReps ?? "",
                            weight: ""
                        ))
                    } label: {
                        Label("Add Set", systemImage: "plus.circle.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(DesignTokens.Muscle.chest)
                    }
                    .listRowBackground(DesignTokens.Surface.card)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
        }
        .background(DesignTokens.Surface.background.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(draftLog.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: handleBackButton) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.backward").fontWeight(.semibold)
                        Text("Back")
                    }
                }
                .foregroundStyle(DesignTokens.Muscle.chest)
            }
            ToolbarItem(placement: .principal) {
                Button("Clear") { clearDraft() }
                    .foregroundStyle(DesignTokens.Status.danger)
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isInputActive = false }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { saveAndDismiss() }
                    .foregroundStyle(DesignTokens.Muscle.chest)
            }
        }
        .sheet(isPresented: $showingPlateCalculator) {
            PlateCalculatorView(targetWeight: plateTargetWeight, weightUnit: weightUnit)
                .presentationDetents([.medium])
        }
        .alert("Unsaved Changes", isPresented: $showingUnsavedAlert) {
            Button("Discard", role: .destructive) { dismiss() }
            Button("Save") { saveAndDismiss() }
            Button("Cancel", role: .cancel) { }
        } message: { Text("You have unsaved changes. Do you want to save them before leaving?") }
    }

    private func deleteSet(at offsets: IndexSet) {
        draftLog.setLogs.remove(atOffsets: offsets)
        for i in 0..<draftLog.setLogs.count {
            let old = draftLog.setLogs[i]
            draftLog.setLogs[i] = ExerciseSetLog(
                id: old.id,
                setNumber: i + 1,
                completed: old.completed,
                reps: old.reps,
                weight: old.weight
            )
        }
    }

    private func clearDraft() {
        let target = template?.targetSets ?? 1
        draftLog.setLogs = (1...max(target, 1)).map {
            ExerciseSetLog(setNumber: $0, completed: false,
                           reps: template?.targetReps ?? "", weight: "")
        }
    }

    private func handleBackButton() {
        if draftLog != log { showingUnsavedAlert = true } else { dismiss() }
    }

    private func saveAndDismiss() {
        var hadNew = false
        for i in 0..<draftLog.setLogs.count {
            if !draftLog.setLogs[i].reps.isEmpty && !draftLog.setLogs[i].completed {
                draftLog.setLogs[i].completed = true
                hadNew = true
            }
        }
        if hadNew { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
        log = draftLog
        dismiss()
    }
}

// MARK: - Workout Session Detail View

struct WorkoutSessionDetailView: View {
    @State var session: WorkoutSession
    @EnvironmentObject var workoutStore: WorkoutStore
    @Environment(\.dismiss) var dismiss
    @FocusState private var isNotesFocused: Bool
    @AppStorage("weightUnit") private var weightUnit: String = "kg"

    var body: some View {
        List {
            Section("Summary") {
                LabeledContent("Date", value: WorkoutLoggingDateFormatter.long.string(from: session.date))
                LabeledContent("Work", value: "\(session.exerciseLogs.count) Exercises")
                if let dur = session.formattedDuration {
                    LabeledContent("Duration", value: dur)
                }
                if session.totalVolume > 0 {
                    LabeledContent(
                        "Volume",
                        value: String(format: "%.0f \(weightUnit)", session.totalVolume)
                    )
                }
            }
            .listRowBackground(DesignTokens.Surface.card)

            ForEach(session.exerciseLogs) { log in
                Section {
                    ForEach(log.completedSetLogs) { set in
                        HStack {
                            Text("Set \(set.setNumber)")
                                .font(.subhead)
                            Spacer()
                            Text("\(set.reps) reps")
                                .font(.subhead)
                                .foregroundStyle(.secondary)
                            if !set.weight.isEmpty {
                                Text("• \(set.weight) \(weightUnit)")
                                    .font(.subhead)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .listRowBackground(DesignTokens.Surface.card)
                } header: {
                    HStack(spacing: DesignTokens.Spacing.s) {
                        ExerciseIcon(name: log.name, size: .xs)
                        Text(log.name.uppercased())
                            .font(.captionMain.weight(.semibold))
                    }
                }
            }

            Section("Notes") {
                TextField("Add notes...", text: $session.notes, axis: .vertical)
                    .focused($isNotesFocused)
                    .onChange(of: session.notes) { _, _ in workoutStore.update(session) }
            }
            .listRowBackground(DesignTokens.Surface.card)

            Button("Delete Workout", role: .destructive) {
                workoutStore.delete(session); dismiss()
            }
            .listRowBackground(DesignTokens.Surface.card)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(DesignTokens.Surface.background.ignoresSafeArea())
        .navigationTitle("Details")
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isNotesFocused = false }
            }
        }
    }
}

// MARK: - Activity Detail View

struct ActivityDetailView: View {
    @State var activity: ActivityLog
    @EnvironmentObject var activityStore: ActivityStore
    @Environment(\.dismiss) var dismiss

    var body: some View {
        List {
            Section {
                ForEach(activity.type.fields) { field in
                    HStack {
                        Text(field.rawValue).font(.subhead)
                        Spacer()
                        TextField(field.placeholder, text: Binding(
                            get: { activity.values[field, default: ""] },
                            set: { newValue in
                                activity.values[field] = newValue
                                activityStore.update(activity)
                            }
                        ))
                        .multilineTextAlignment(.trailing)
                        .keyboardType(field == .notes ? .default : .decimalPad)
                    }
                    .listRowBackground(DesignTokens.Surface.card)
                }
            } header: {
                HStack(spacing: DesignTokens.Spacing.s) {
                    ActivityIcon(activity.type, size: .xs)
                    Text(activity.type.rawValue.uppercased())
                        .font(.captionMain.weight(.semibold))
                }
            }

            Button("Delete Activity", role: .destructive) {
                activityStore.delete(activity); dismiss()
            }
            .listRowBackground(DesignTokens.Surface.card)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(DesignTokens.Surface.background.ignoresSafeArea())
        .navigationTitle(activity.type.rawValue)
        .scrollDismissesKeyboard(.interactively)
    }
}

// MARK: - Activity Logging View

struct ActivityLoggingView: View {
    let sessionDate: Date
    let initialType: ActivityType

    @EnvironmentObject var activityStore: ActivityStore
    @EnvironmentObject var toastManager: ToastManager
    @Environment(\.dismiss) var dismiss

    @State private var selectedType: ActivityType
    @State private var values: [ActivityField: String] = [:]
    @FocusState private var isInputActive: Bool

    init(sessionDate: Date, initialType: ActivityType = .hike) {
        self.sessionDate = sessionDate
        self.initialType = initialType
        _selectedType = State(initialValue: initialType)
    }

    var availableTypes: [ActivityType] {
        if initialType == .sauna || initialType == .massage {
            return [.sauna, .massage]
        } else {
            return [.hike, .cycling, .bouldering, .swimming, .spinning, .yoga]
        }
    }

    var isWellness: Bool { initialType == .sauna || initialType == .massage }

    var body: some View {
        VStack(spacing: 0) {
            // Activity type selector — gradient badges instead of plain circles.
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DesignTokens.Spacing.xl) {
                    ForEach(availableTypes) { type in
                        VStack(spacing: DesignTokens.Spacing.s + 2) {
                            ZStack {
                                RoundedRectangle(cornerRadius: DesignTokens.Radius.hero, style: .continuous)
                                    .fill(LinearGradient.energy(DesignTokens.color(for: type)))
                                    .frame(width: 76, height: 76)
                                    .shadow(color: selectedType == type
                                            ? DesignTokens.color(for: type).opacity(0.45)
                                            : .clear,
                                            radius: 12, y: 4)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: DesignTokens.Radius.hero, style: .continuous)
                                            .strokeBorder(Color.white.opacity(selectedType == type ? 0.55 : 0),
                                                          lineWidth: 1.5)
                                    )
                                    .opacity(selectedType == type ? 1.0 : 0.55)
                                Image(systemName: type.systemImage)
                                    .font(.system(size: 30, weight: .semibold))
                                    .foregroundStyle(.white)
                            }
                            Text(type.rawValue)
                                .font(.subhead.weight(selectedType == type ? .bold : .medium))
                                .foregroundStyle(selectedType == type ? .primary : .secondary)
                        }
                        .onTapGesture {
                            withAnimation(DesignTokens.Motion.snap) {
                                selectedType = type
                            }
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                    }
                }
                .padding(.horizontal, DesignTokens.Spacing.xl)
                .padding(.vertical, DesignTokens.Spacing.xl)
            }
            .background(DesignTokens.Surface.card.opacity(0.5))

            ScrollView {
                VStack(spacing: DesignTokens.Spacing.xl) {
                    SectionHeader(title: "Metrics")
                    IOSCard {
                        VStack(spacing: 0) {
                            ForEach(selectedType.fields) { field in
                                HStack {
                                    Text(field.rawValue).font(.bodyMain)
                                    Spacer()
                                    TextField(field.placeholder, text: Binding(
                                        get: { values[field, default: ""] },
                                        set: { values[field] = $0 }
                                    ))
                                    .multilineTextAlignment(.trailing)
                                    .keyboardType(field == .notes ? .default : .decimalPad)
                                    .focused($isInputActive)
                                }
                                .frame(minHeight: 44)
                                .padding(.horizontal, DesignTokens.Spacing.l)
                                .padding(.vertical, DesignTokens.Spacing.m)
                                if field != selectedType.fields.last {
                                    Divider().padding(.leading)
                                }
                            }
                        }
                    }

                    Button(isWellness ? "Save Wellness Session" : "Save Activity") {
                        activityStore.save(ActivityLog(type: selectedType,
                                                       date: sessionDate,
                                                       values: values))
                        toastManager.show(isWellness
                                          ? "Wellness Saved!"
                                          : "Activity Saved Successfully!")
                        dismiss()
                    }
                    .font(.titleMedium)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DesignTokens.Spacing.l)
                    .background(LinearGradient.energy(DesignTokens.color(for: selectedType)))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous))
                    .ctaShadow(tint: DesignTokens.color(for: selectedType))
                    .padding(.horizontal, DesignTokens.Spacing.l)
                }
                .padding(.bottom, DesignTokens.Spacing.xxxl)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(isWellness ? "Log Wellness" : "Log Activity")
        .navigationBarTitleDisplayMode(.inline)
        .background(DesignTokens.Surface.background.ignoresSafeArea())
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isInputActive = false }
            }
        }
    }
}

// MARK: - Local date formatting helper
//
// Avoids depending on the legacy FitnessUI enum during the migration.

private enum WorkoutLoggingDateFormatter {
    static let long: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .full
        f.timeStyle = .none
        return f
    }()
}
