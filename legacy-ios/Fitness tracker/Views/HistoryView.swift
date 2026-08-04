//
//  HistoryView.swift
//  Fitness tracker
//
//  History tab — calendar of logged workouts and activities, with filter
//  pills (All / Workouts / Activities / Wellness), a redesigned month grid
//  that surfaces workout days with a muscle-group gradient ring, and a
//  sessions list that uses the new ExerciseIcon / ActivityIcon visuals.
//
//  Migrated from MainApp.swift (formerly `CalendarLogView`) during Wave 2B.
//  Reference: docs/superpowers/specs/2026-05-01-ui-overhaul-design.md §4.2.
//

import SwiftUI

// MARK: - HistoryFilter

/// Wellness vs Activities split is intentional: sauna and massage are
/// recovery items, not athletic efforts, and read better grouped separately.
enum HistoryFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case workouts = "Workouts"
    case activities = "Activities"
    case wellness = "Wellness"

    var id: String { rawValue }

    static let wellnessTypes: Set<ActivityType> = [.sauna, .massage]

    var includesWorkouts: Bool { self == .all || self == .workouts }

    func includes(_ activityType: ActivityType) -> Bool {
        switch self {
        case .all:        return true
        case .workouts:   return false
        case .activities: return !Self.wellnessTypes.contains(activityType)
        case .wellness:   return Self.wellnessTypes.contains(activityType)
        }
    }
}


// MARK: - HistoryView

/// History tab root. Renders the filter bar, the calendar, and a
/// per-day list of workouts and activities. Calendar selection drives the
/// list. Tapping a session pushes the existing session/activity detail
/// views (declared in the Workout Logging file at module scope).
struct HistoryView: View {
    @State private var date = Date()
    @State private var filter: HistoryFilter = .all
    @EnvironmentObject var workoutStore: WorkoutStore
    @EnvironmentObject var activityStore: ActivityStore
    @EnvironmentObject var stepService: HealthKitStepService

    @State private var stepsForSelectedDate: Int = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 0) {
                    PageHeader(title: "History", subtitle: nil)

                    HistoryFilterBar(selection: $filter)

                    IOSCard {
                        CustomCalendarView(
                            selectedDate: $date,
                            dayTints: dayTints
                        )
                    }

                    SectionHeader(title: longDateString(date))
                    StepGoalCard(date: date, historicalSteps: stepsForSelectedDate)
                        .padding(.bottom, DesignTokens.Spacing.l)

                    daySessionsSection
                }
                .padding(.bottom, DesignTokens.Spacing.xxxl)
            }
            .background(DesignTokens.Surface.background.ignoresSafeArea())
            .navigationBarHidden(true)
            .onChange(of: date) { _, newDate in
                Task { stepsForSelectedDate = await stepService.fetchSteps(for: newDate) }
            }
            .onAppear {
                Task { stepsForSelectedDate = await stepService.fetchSteps(for: date) }
            }
        }
    }

    // MARK: derived data

    /// `[yyyy-MM-dd: tint]` for the calendar's gradient rings. First entry of
    /// the day wins; respects the active filter so narrowing fades others.
    private var dayTints: [String: Color] {
        var result: [String: Color] = [:]
        if filter.includesWorkouts {
            for session in workoutStore.sessions where result[session.calendarDate] == nil {
                result[session.calendarDate] = sessionTint(session)
            }
        }
        for activity in activityStore.activities
        where filter.includes(activity.type) && result[activity.calendarDate] == nil {
            result[activity.calendarDate] = DesignTokens.color(for: activity.type)
        }
        return result
    }

    @ViewBuilder
    private var daySessionsSection: some View {
        let dateString = WorkoutSession.calendarDateString(for: date)
        let sessions = filter.includesWorkouts
            ? workoutStore.sessions.filter { $0.calendarDate == dateString }
            : []
        let activities = activityStore.activities(on: dateString)
            .filter { filter.includes($0.type) }

        if sessions.isEmpty && activities.isEmpty {
            IOSCard {
                Text(emptyStateText)
                    .font(.subhead)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, DesignTokens.Spacing.xxl + 4)
            }
        } else {
            IOSCard {
                ForEach(sessions) { session in
                    sessionRow(session)
                    if session.id != sessions.last?.id || !activities.isEmpty {
                        Divider().padding(.leading, 56)
                    }
                }
                ForEach(activities) { activity in
                    activityRow(activity)
                    if activity.id != activities.last?.id {
                        Divider().padding(.leading, 56)
                    }
                }
            }
        }
    }

    // MARK: row builders

    @ViewBuilder
    private func sessionRow(_ session: WorkoutSession) -> some View {
        NavigationLink(destination: WorkoutSessionDetailView(session: session)) {
            ExerciseRow(
                illustration: sessionIllustration(session),
                label: session.workoutTitle,
                sublabel: sessionSubtitle(session),
                disclosure: true
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func activityRow(_ activity: ActivityLog) -> some View {
        NavigationLink(destination: ActivityDetailView(activity: activity)) {
            HStack(spacing: 14) {
                ActivityIcon(activity.type, size: .small)
                VStack(alignment: .leading, spacing: 2) {
                    Text(activity.type.rawValue)
                        .font(.titleMedium).fontWeight(.regular)
                        .foregroundStyle(.primary)
                    if !activity.summary.isEmpty {
                        Text(activity.summary)
                            .font(.footnoteMain)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, DesignTokens.Spacing.l)
            .padding(.vertical, DesignTokens.Spacing.m)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: helpers

    /// Dominant-muscle-group illustration for the session (most-frequent wins,
    /// ties broken by first appearance); empty sessions fall back to title.
    private func sessionIllustration(_ session: WorkoutSession) -> ExerciseIllustration {
        guard !session.exerciseLogs.isEmpty else {
            return ExerciseIllustration.resolve(name: session.workoutTitle)
        }
        var counts: [MuscleGroup: Int] = [:]
        var firstIndex: [MuscleGroup: Int] = [:]
        for (idx, log) in session.exerciseLogs.enumerated() {
            counts[log.muscleGroup, default: 0] += 1
            if firstIndex[log.muscleGroup] == nil { firstIndex[log.muscleGroup] = idx }
        }
        let dominant = counts.sorted { lhs, rhs in
            if lhs.value != rhs.value { return lhs.value > rhs.value }
            return (firstIndex[lhs.key] ?? Int.max) < (firstIndex[rhs.key] ?? Int.max)
        }.first?.key ?? .fullBody
        return ExerciseIllustration(
            source: .archetype(dominant),
            muscleGroup: dominant,
            exerciseType: session.exerciseLogs.first?.type ?? .weight,
            displayName: session.workoutTitle
        )
    }

    private func sessionTint(_ session: WorkoutSession) -> Color {
        DesignTokens.color(for: sessionIllustration(session).muscleGroup)
    }

    private func sessionSubtitle(_ session: WorkoutSession) -> String {
        let count = session.exerciseLogs.count
        if count == 0 { return "No exercises logged" }

        var parts: [String] = []
        if let dur = session.formattedDuration { parts.append(dur) }
        let volume = session.totalVolume
        if volume > 0 {
            let volStr = volume >= 1_000
                ? String(format: "%.1fk vol", volume / 1_000)
                : "\(Int(volume)) vol"
            parts.append(volStr)
        }
        parts.append(count == 1 ? "1 exercise" : "\(count) exercises")
        return parts.joined(separator: " · ")
    }

    private var emptyStateText: String {
        switch filter {
        case .all:        return "No activities logged."
        case .workouts:   return "No workouts logged."
        case .activities: return "No activities logged."
        case .wellness:   return "No wellness sessions logged."
        }
    }

    private func longDateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMMM d"
        return f.string(from: date)
    }
}
