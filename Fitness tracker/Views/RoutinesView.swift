//
//  RoutinesView.swift
//  Fitness tracker
//
//  Routines tab — rotation list, edit flow, exercise picker, custom-exercise
//  creation. Renamed from PlanView during the Wave 2 UI overhaul. Consumes
//  DesignTokens + the ExerciseIcon/ExerciseIllustration framework.
//
//  Reference: docs/superpowers/specs/2026-05-01-ui-overhaul-design.md §4.3
//

import SwiftUI

// MARK: - RoutinesView

/// Top-level Routines tab: rotation list with Hevy-style routine cards.
struct RoutinesView: View {
    @EnvironmentObject var planStore: PlanStore
    @State private var isEditing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    PageHeader(
                        title: "Routines",
                        subtitle: "Rotation",
                        rightAction: { planStore.addTemplate() },
                        rightIcon: "plus"
                    )

                    ActiveProgramCard(templateCount: planStore.plan.templates.count)

                    if planStore.plan.templates.isEmpty {
                        emptyState
                    } else if isEditing {
                        editableList
                    } else {
                        cardList
                    }

                    if !isEditing {
                        TemplatesSection()
                    }

                    Spacer(minLength: DesignTokens.Spacing.xxxl)
                }
            }
            .background(DesignTokens.Surface.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(isEditing ? "Done" : "Edit") {
                        withAnimation(DesignTokens.Motion.snap) { isEditing.toggle() }
                    }
                    .foregroundStyle(DesignTokens.Muscle.chest)
                }
            }
        }
    }

    @ViewBuilder
    private var cardList: some View {
        VStack(spacing: DesignTokens.Spacing.m) {
            ForEach(planStore.plan.templates) { template in
                NavigationLink(destination: PlanEditView(template: template)) {
                    RoutineCard(template: template)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.top, DesignTokens.Spacing.s)
    }

    @ViewBuilder
    private var editableList: some View {
        // List provides onMove/onDelete out of the box; we only switch to it
        // while editing so the default browse experience can stay card-shaped.
        List {
            ForEach(planStore.plan.templates) { template in
                RoutineCard(template: template)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: DesignTokens.Spacing.xs,
                                              leading: DesignTokens.Spacing.l,
                                              bottom: DesignTokens.Spacing.xs,
                                              trailing: DesignTokens.Spacing.l))
                    .listRowSeparator(.hidden)
            }
            .onDelete { planStore.deleteTemplates(at: $0) }
            .onMove { planStore.moveTemplates(from: $0, to: $1) }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.editMode, .constant(.active))
        .frame(minHeight: CGFloat(planStore.plan.templates.count) * 110 + 24)
    }

    @ViewBuilder
    private var emptyState: some View {
        IOSCard {
            VStack(spacing: DesignTokens.Spacing.s) {
                Text("No routines yet").font(.titleLarge).foregroundStyle(.primary)
                Text("Tap the + above to add your first workout day.")
                    .font(.subhead).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.vertical, DesignTokens.Spacing.xxl)
            .padding(.horizontal, DesignTokens.Spacing.l)
            .frame(maxWidth: .infinity)
        }
// MARK: - PlanEditView

/// Edit a single routine: rename, change focus, manage exercises.
struct PlanEditView: View {
    @EnvironmentObject private var planStore: PlanStore
    @Environment(\.dismiss) private var dismiss
    @State private var draft: WorkoutTemplate
    @FocusState private var isInputActive: Bool
    @State private var showingExercisePicker = false
    @State private var editingExerciseId: UUID? = nil

    init(template: WorkoutTemplate) {
        _draft = State(initialValue: template)
    }

    var body: some View {
        Form {
            Section("Plan Details") {
                TextField("Title", text: $draft.title).focused($isInputActive)
                TextField("Subtitle", text: $draft.subtitle).focused($isInputActive)
                if draft.kind == .training {
                    Picker("Focus", selection: Binding(
                        get: { draft.focus },
                        set: { draft.storedFocus = $0 }
                    )) {
                        Text("Upper Body").tag(WorkoutFocus.upper)
                        Text("Lower Body").tag(WorkoutFocus.lower)
                    }
                }
            }
            .listRowBackground(DesignTokens.Surface.card)

            if draft.kind == .training {
                Section("Exercises") {
                    ForEach($draft.exercises) { $exercise in
                        ExerciseDisclosureRow(
                            exercise: $exercise,
                            isInputActive: _isInputActive,
                            onChangeExerciseTapped: {
                                editingExerciseId = exercise.id
                                showingExercisePicker = true
                            }
                        )
                    }
                    .onDelete { draft.exercises.remove(atOffsets: $0) }
                    .onMove { draft.exercises.move(fromOffsets: $0, toOffset: $1) }

                    Button {
                        editingExerciseId = nil
                        showingExercisePicker = true
                    } label: {
                        HStack(spacing: DesignTokens.Spacing.s) {
                            Image(systemName: "plus.circle.fill")
                            Text("Add Exercise")
                        }
                        .foregroundStyle(DesignTokens.Muscle.chest)
                    }
                }
                .listRowBackground(DesignTokens.Surface.card)
            }
        }
        .scrollContentBackground(.hidden)
        .background(DesignTokens.Surface.background.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Edit Routine")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isInputActive = false }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { planStore.update(draft); dismiss() }
                    .foregroundStyle(DesignTokens.Muscle.chest)
            }
        }
        .sheet(isPresented: $showingExercisePicker) {
            ExerciseSelectionView(isPresented: $showingExercisePicker, onSelect: applySelection)
        }
    }

    private func applySelection(_ def: ExerciseDefinition) {
        if let id = editingExerciseId,
           let index = draft.exercises.firstIndex(where: { $0.id == id }) {
            draft.exercises[index].name = def.name
            draft.exercises[index].type = def.type
            draft.exercises[index].muscleGroup = def.muscleGroup
            draft.exercises[index].systemImage = def.systemImage
        } else {
            draft.exercises.append(
                ExerciseTemplate(
                    name: def.name, targetSets: 3, targetReps: "10", notes: "",
                    type: def.type, muscleGroup: def.muscleGroup,
                    systemImage: def.systemImage
                )
            )
        }
    }
}

// MARK: - ExerciseDisclosureRow

private struct ExerciseDisclosureRow: View {
    @Binding var exercise: ExerciseTemplate
    @FocusState var isInputActive: Bool
    let onChangeExerciseTapped: () -> Void

    var body: some View {
        DisclosureGroup {
            Button(action: onChangeExerciseTapped) {
                HStack {
                    Text("Change Exercise")
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
                }
                .foregroundStyle(DesignTokens.Muscle.chest)
            }
            Stepper(value: $exercise.targetSets, in: 1...12) {
                LabeledContent("Sets", value: "\(exercise.targetSets)")
            }
            TextField("Reps", text: $exercise.targetReps).focused($isInputActive)
            TextField("Notes", text: $exercise.notes, axis: .vertical).focused($isInputActive)
        } label: {
            HStack(spacing: DesignTokens.Spacing.m) {
                ExerciseIcon(
                    ExerciseIllustration.resolve(
                        name: exercise.name,
                        muscleGroup: exercise.muscleGroup,
                        exerciseType: exercise.type
                    ),
                    size: .small
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name).font(.titleMedium).foregroundStyle(.primary)
                    Text("\(exercise.targetSets) × \(exercise.targetReps)")
                        .font(.footnoteMain).foregroundStyle(.secondary)
                }
            }
        }
    }
}

// MARK: - CustomExerciseFormView

/// New custom-exercise form. The illustration archetype that will be used
/// updates live as the user picks a muscle group + exercise type.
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
                Section {
                    HStack(spacing: DesignTokens.Spacing.l) {
                        ExerciseIcon(previewIllustration, size: .large)
                            .animation(DesignTokens.Motion.snap, value: muscleGroup)
                            .animation(DesignTokens.Motion.snap, value: exerciseType)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(name.isEmpty ? "New Exercise" : name)
                                .font(.titleMedium).foregroundStyle(.primary).lineLimit(2)
                            Text("\(muscleGroup.rawValue) · \(exerciseType.rawValue)")
                                .font(.footnoteMain).foregroundStyle(.secondary)
                            Text(archetypeNote)
                                .font(.captionMain).foregroundStyle(.tertiary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, DesignTokens.Spacing.xs)
                } header: {
                    Text("Preview")
                }
                .listRowBackground(DesignTokens.Surface.card)

                Section("Exercise Details") {
                    TextField("Exercise name", text: $name).focused($nameFocused)
                    Picker("Muscle Group", selection: $muscleGroup) {
                        ForEach(MuscleGroup.allCases) { g in Text(g.rawValue).tag(g) }
                    }
                    Picker("Type", selection: $exerciseType) {
                        ForEach(ExerciseType.allCases) { t in Text(t.rawValue).tag(t) }
                    }
                }
                .listRowBackground(DesignTokens.Surface.card)
            }
            .scrollContentBackground(.hidden)
            .background(DesignTokens.Surface.background.ignoresSafeArea())
            .navigationTitle("New Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { nameFocused = true }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(DesignTokens.Muscle.chest)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let trimmed = name.trimmingCharacters(in: .whitespaces)
                        guard !trimmed.isEmpty else { return }
                        customExerciseStore.add(
                            ExerciseDefinition(name: trimmed,
                                               muscleGroup: muscleGroup,
                                               type: exerciseType)
                        )
                        dismiss()
                    }
                    .foregroundStyle(DesignTokens.Muscle.chest)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    /// If the user has typed a name that maps to a catalog illustration,
    /// preview that; otherwise show the muscle-group archetype directly so
    /// changing the muscle-group picker animates the badge.
    private var previewIllustration: ExerciseIllustration {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty {
            return ExerciseIllustration.resolve(
                name: trimmed, muscleGroup: muscleGroup, exerciseType: exerciseType
            )
        }
        return ExerciseIllustration(
            source: .archetype(muscleGroup),
            muscleGroup: muscleGroup,
            exerciseType: exerciseType,
            displayName: "New Exercise"
        )
    }

    private var archetypeNote: String {
        switch previewIllustration.source {
        case .named:
            return "Matched to a bespoke illustration"
        case .archetype(let g):
            return "Will use the \(g.rawValue.lowercased()) archetype"
        }
    }
}

// MARK: - ExerciseSelectionView

/// Modal exercise picker: search + browse-by-muscle-group + add-custom.
struct ExerciseSelectionView: View {
    @Binding var isPresented: Bool
    var onSelect: (ExerciseDefinition) -> Void

    @EnvironmentObject var customExerciseStore: CustomExerciseStore
    @State private var searchText = ""
    @State private var showingAddCustom = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    if searchText.isEmpty { browseContent } else { searchContent }
                    Spacer(minLength: DesignTokens.Spacing.xxxl)
                }
            }
            .background(DesignTokens.Surface.background.ignoresSafeArea())
            .searchable(text: $searchText, prompt: "Search exercises")
            .navigationTitle("Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                        .foregroundStyle(DesignTokens.Muscle.chest)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAddCustom = true } label: {
                        Image(systemName: "plus").foregroundStyle(DesignTokens.Muscle.chest)
                    }
                }
            }
            .sheet(isPresented: $showingAddCustom) { CustomExerciseFormView() }
        }
    }

    @ViewBuilder
    private var browseContent: some View {
        if !customExerciseStore.exercises.isEmpty {
            SectionHeader(title: "My Exercises")
            IOSCard {
                pickerRows(customExerciseStore.exercises, disclosure: false)
            }
        }

        SectionHeader(title: "Browse by Muscle Group")
        IOSCard {
            let groups = MuscleGroup.allCases.filter { !(groupedExercises[$0]?.isEmpty ?? true) }
            ForEach(Array(groups.enumerated()), id: \.element) { index, group in
                let count = groupedExercises[group]?.count ?? 0
                NavigationLink(
                    destination: ExerciseListView(
                        group: group,
                        exercises: groupedExercises[group] ?? [],
                        isPresented: $isPresented,
                        onSelect: onSelect
                    )
                ) {
                    IOSRow(
                        icon: group.systemImage,
                        tint: DesignTokens.color(for: group),
                        label: group.rawValue,
                        sublabel: "\(count) exercises",
                        disclosure: true
                    )
                }
                .buttonStyle(.plain)
                if index < groups.count - 1 { Divider().padding(.leading, 56) }
            }
        }
    }

    @ViewBuilder
    private var searchContent: some View {
        let results = filteredExercises
        if results.isEmpty {
            IOSCard {
                Text("No exercises match \"\(searchText)\".")
                    .font(.subhead).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(DesignTokens.Spacing.xl)
            }
            .padding(.top, DesignTokens.Spacing.l)
        } else {
            SectionHeader(title: "\(results.count) result\(results.count == 1 ? "" : "s")")
            IOSCard { pickerRows(results, disclosure: false) }
        }
    }

    @ViewBuilder
    private func pickerRows(_ exercises: [ExerciseDefinition], disclosure: Bool) -> some View {
        ForEach(Array(exercises.enumerated()), id: \.element.id) { index, exercise in
            Button {
                onSelect(exercise)
                isPresented = false
            } label: {
                ExerciseRow(
                    illustration: ExerciseIllustration.resolve(
                        name: exercise.name,
                        muscleGroup: exercise.muscleGroup,
                        exerciseType: exercise.type
                    ),
                    label: exercise.name,
                    sublabel: "\(exercise.muscleGroup.rawValue) · \(exercise.type.rawValue)",
                    disclosure: disclosure
                )
            }
            .buttonStyle(.plain)
            if index < exercises.count - 1 { Divider().padding(.leading, 56) }
        }
    }

    private var filteredExercises: [ExerciseDefinition] {
        let all = ExerciseDatabase.all + customExerciseStore.exercises
        return all.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    private var groupedExercises: [MuscleGroup: [ExerciseDefinition]] {
        Dictionary(grouping: ExerciseDatabase.all, by: { $0.muscleGroup })
    }
}

// MARK: - ExerciseListView

/// Browse-by-muscle-group screen pushed from ExerciseSelectionView.
struct ExerciseListView: View {
    let group: MuscleGroup
    let exercises: [ExerciseDefinition]
    @Binding var isPresented: Bool
    var onSelect: (ExerciseDefinition) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                SectionHeader(title: "\(exercises.count) Exercises")
                IOSCard {
                    ForEach(Array(exercises.enumerated()), id: \.element.id) { index, exercise in
                        Button {
                            onSelect(exercise)
                            isPresented = false
                        } label: {
                            ExerciseRow(
                                illustration: ExerciseIllustration.resolve(
                                    name: exercise.name,
                                    muscleGroup: exercise.muscleGroup,
                                    exerciseType: exercise.type
                                ),
                                label: exercise.name,
                                sublabel: exercise.type.rawValue,
                                disclosure: true
                            )
                        }
                        .buttonStyle(.plain)
                        if index < exercises.count - 1 { Divider().padding(.leading, 56) }
                    }
                }
                Spacer(minLength: DesignTokens.Spacing.xxxl)
            }
        }
        .background(DesignTokens.Surface.background.ignoresSafeArea())
        .navigationTitle(group.rawValue)
        .navigationBarTitleDisplayMode(.inline)
    }
}
