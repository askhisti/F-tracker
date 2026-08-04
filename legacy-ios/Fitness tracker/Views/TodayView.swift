//
//  TodayView.swift
//  Fitness tracker
//
//  The Today tab. Hero greeting, step ring, today's recommended workout
//  preview ("Up Next"), daily actions, progress summary, log shortcuts,
//  and a "Completed Today" rollup.
//
//  Refactored from the original `TodayView` block in MainApp.swift to
//  consume DesignTokens / ExerciseIcon / DesignSystemViews. Behaviour
//  (NavigationLinks, AppStorage keys, recommendation engine wiring,
//  protection banner) is preserved.
//
//  Reference: docs/superpowers/specs/2026-05-01-ui-overhaul-design.md §4.1, §5.
//

import SwiftUI
import Combine
import HealthKit
import Charts

// MARK: - TodayView

struct TodayView: View {
    @EnvironmentObject var planStore: PlanStore
    @EnvironmentObject var workoutStore: WorkoutStore
    @EnvironmentObject var activityStore: ActivityStore
    @EnvironmentObject var protectionStore: ProtectionStore
    @EnvironmentObject var stepService: HealthKitStepService

    @State private var manualOverrideTemplateId: UUID? = nil

    @AppStorage("isDynamicPlan") private var isDynamicPlan: Bool = true
    @AppStorage("cycleStartDate") private var cycleStartDateInterval: Double = Date().timeIntervalSince1970

    // Memoized recommendation. Recomputed only when one of the inputs in
    // `recommendationKey` changes — not on every body access. See §5.
    @State private var cachedRecommendation: TodayRecommendation = .placeholder

    // Memoized "today" filters: only refreshed when sessions/activities change
    // or the day rolls over.
    @State private var todaysWorkouts: [WorkoutSession] = []
    @State private var todaysActivities: [ActivityLog] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    HeroHeader(
                        greeting: greeting,
                        date: Date(),
                        focusTitle: cachedRecommendation.template.title,
                        estimatedMinutes: cachedRecommendation.template.estimatedMinutes,
                        kind: cachedRecommendation.template.kind,
                        streakDays: currentStreak(workouts: workoutStore.sessions,
                                                  activities: activityStore.activities)
                    )

                    SectionHeader(title: "Activity")
                    ActivityRingsCard(workouts: todaysWorkouts,
                                      activities: todaysActivities)

                    HomeMetricStrip(template: cachedRecommendation.template,
                                    completedWorkouts: todaysWorkouts)

                    RecentPRBanner(sessions: workoutStore.sessions)

                    if cachedRecommendation.protectionActive {
                        ProtectionBanner()
                    }

                    SectionHeader(title: "Up Next")
                    UpNextCard(
                        template: cachedRecommendation.template,
                        swapCandidates: cachedRecommendation.swaps,
                        onSwap: { manualOverrideTemplateId = $0.id }
                    )
                    .id(cachedRecommendation.template.id)

                    let actions = cachedRecommendation.template.dailyActions
                    if !actions.isEmpty {
                        DailyActionsCard(actions: actions)
                    }

                    SectionHeader(title: "Progress")
                    ProgressCard(engine: ProgressEngine(sessions: workoutStore.sessions))

                    SectionHeader(title: "Log")
                    IOSCard {
                        NavigationLink(destination: ActivityLoggingView(sessionDate: Date(), initialType: .hike)) {
                            IOSRow(icon: "figure.run",
                                   tint: DesignTokens.Activity.cycling,
                                   label: "Activity",
                                   disclosure: true)
                        }
                        .buttonStyle(.plain)

                        Divider().padding(.leading, 56)

                        NavigationLink(destination: ActivityLoggingView(sessionDate: Date(), initialType: .sauna)) {
                            IOSRow(icon: "heart.fill",
                                   tint: DesignTokens.Activity.sauna,
                                   label: "Wellness",
                                   disclosure: true)
                        }
                        .buttonStyle(.plain)
                    }

                    if !todaysWorkouts.isEmpty || !todaysActivities.isEmpty {
                        CompletedTodaySection(
                            workouts: todaysWorkouts,
                            activities: todaysActivities
                        )
                    }

                    Spacer(minLength: DesignTokens.Spacing.xxxl)
                }
            }
            .background(DesignTokens.Surface.background.ignoresSafeArea())
            .navigationBarHidden(true)
            .onAppear {
                refreshRecommendation()
                refreshTodaysFilters()
            }
            .onChange(of: workoutStore.sessions) { _, _ in
                manualOverrideTemplateId = nil
                refreshRecommendation()
                refreshTodaysFilters()
            }
            .onChange(of: activityStore.activities) { _, _ in
                refreshRecommendation()
                refreshTodaysFilters()
            }
            .onChange(of: manualOverrideTemplateId) { _, _ in
                refreshRecommendation()
            }
            .onChange(of: planStore.plan) { _, _ in
                refreshRecommendation()
            }
            .onChange(of: protectionStore.rules.count) { _, _ in
                refreshRecommendation()
            }
            .onChange(of: protectionStore.isEnabled) { _, _ in
                refreshRecommendation()
            }
            .onChange(of: isDynamicPlan) { _, _ in
                refreshRecommendation()
            }
        }
    }

    // MARK: - Derived state helpers

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good Morning" }
        if hour < 17 { return "Good Afternoon" }
        return "Good Evening"
    }

    private func refreshRecommendation() {
        let eng = WorkoutRecommendationEngine(
            plan: planStore.plan,
            sessions: workoutStore.sessions,
            activities: activityStore.activities,
            protectLowerBody: protectionStore.isEnabled,
            protectionRules: protectionStore.rules,
            isDynamicPlan: isDynamicPlan,
            cycleStartDate: Date(timeIntervalSince1970: cycleStartDateInterval)
        )
        let base = planStore.plan.template(for: Date(),
                                           cycleStartDate: Date(timeIntervalSince1970: cycleStartDateInterval))
        let rec: WorkoutTemplate
        if let id = manualOverrideTemplateId,
           let manual = planStore.plan.templates.first(where: { $0.id == id }) {
            rec = manual
        } else {
            rec = eng.recommendation(for: Date())
        }
        cachedRecommendation = TodayRecommendation(
            template: rec,
            swaps: eng.swapCandidates(for: Date(), current: rec),
            protectionActive: base.focus == .lower && rec.focus == .upper
        )
    }

    private func refreshTodaysFilters() {
        let cal = Calendar.current
        todaysWorkouts = workoutStore.sessions.filter { cal.isDateInToday($0.date) }
        todaysActivities = activityStore.activities.filter { cal.isDateInToday($0.date) }
    }
}

// Memoization payload for `TodayView.cachedRecommendation`.
private struct TodayRecommendation {
    let template: WorkoutTemplate
    let swaps: [WorkoutTemplate]
    let protectionActive: Bool

    static let placeholder = TodayRecommendation(
        template: WorkoutTemplate(cycleDay: 1, title: "Today",
                                  subtitle: "", kind: .rest, estimatedMinutes: nil),
        swaps: [],
        protectionActive: false
    )
}
