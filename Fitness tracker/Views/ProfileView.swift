//
//  ProfileView.swift
//  Fitness tracker
//
//  Profile tab — renamed from SettingsView. Hosts the profile header,
//  the quick stats row, settings sections, and navigation into body
//  weight history and lower-body protection rules.
//
//  Migrated from MainApp.swift during Wave 2B and rebuilt to consume
//  DesignTokens / DesignSystemViews. Reference:
//  docs/superpowers/specs/2026-05-01-ui-overhaul-design.md §4.4
//

import SwiftUI
import Charts

// MARK: - ProfileView

struct ProfileView: View {
    // Stores
    @EnvironmentObject var workoutStore: WorkoutStore
    @EnvironmentObject var bodyWeightStore: BodyWeightStore
    @EnvironmentObject var protectionStore: ProtectionStore

    // User settings
    @AppStorage("dailyStepGoal") private var dailyStepGoal: Int = 8000
    @AppStorage("weightUnit") private var weightUnit: String = "kg"
    @AppStorage("isDynamicPlan") private var isDynamicPlan: Bool = true
    @AppStorage("cycleStartDate") private var cycleStartDateInterval: Double = Date().timeIntervalSince1970
    @AppStorage("displayName") private var displayName: String = ""

    // Cached stats — recomputed when the underlying session count changes.
    @State private var cachedStats: ProfileQuickStats = .empty
    @State private var lastStatsKey: Int = -1

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    PageHeader(title: "Profile", subtitle: nil)

                    // Header card with avatar, name, and quick-stats row.
                    profileHeaderCard

                    // Personalize
                    SectionHeader(title: "Personalise")
                    IOSCard {
                        stepGoalRow
                        Divider().padding(.leading, 56)
                        weightUnitRow
                        Divider().padding(.leading, 56)
                        NavigationLink(destination: BodyWeightView()) {
                            IOSRow(icon: "scalemass.fill",
                                   tint: DesignTokens.Muscle.chest,
                                   label: "Body Weight",
                                   sublabel: latestBodyWeightSublabel,
                                   disclosure: true)
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 56)
                        NavigationLink(destination: LowerBodyProtectionSettingsView()) {
                            IOSRow(icon: "shield.lefthalf.filled",
                                   tint: DesignTokens.Muscle.legs,
                                   label: "Lower Body Protection",
                                   sublabel: protectionStore.isEnabled ? "On" : "Off",
                                   disclosure: true)
                        }
                        .buttonStyle(.plain)
                    }

                    // Workout rotation
                    SectionHeader(title: "Workout Rotation")
                    IOSCard {
                        dynamicPlanToggleRow
                        if !isDynamicPlan {
                            Divider().padding(.leading, 56)
                            cycleStartDateRow
                        }
                    }
                    rotationFooterText
                        .padding(.horizontal, DesignTokens.Spacing.xl)
                        .padding(.top, DesignTokens.Spacing.xs)

                    // About
                    SectionHeader(title: "About")
                    IOSCard {
                        IOSRow(icon: "info.circle.fill",
                               tint: DesignTokens.Muscle.fullBody,
                               label: "Version",
                               value: "1.0.0")
                        Divider().padding(.leading, 56)
                        IOSRow(icon: "iphone",
                               tint: DesignTokens.Muscle.shoulders,
                               label: "Developed for iPhone 17")
                    }

                    Spacer(minLength: 40)
                }
            }
            .background(DesignTokens.Surface.background.ignoresSafeArea())
            .navigationBarHidden(true)
            .onAppear { refreshStatsIfNeeded() }
            .onChange(of: workoutStore.sessions.count) { _, _ in refreshStatsIfNeeded() }
            .onChange(of: weightUnit) { _, _ in refreshStatsIfNeeded(force: true) }
        }
    }

    // MARK: Header

    @ViewBuilder
    private var profileHeaderCard: some View {
        IOSCard {
            VStack(spacing: DesignTokens.Spacing.l) {
                HStack(spacing: DesignTokens.Spacing.l) {
                    avatarBadge
                    VStack(alignment: .leading, spacing: 2) {
                        Text(resolvedDisplayName)
                            .font(.titleLarge)
                            .foregroundStyle(.primary)
                        Text("Fitness Tracker")
                            .font(.subhead)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, DesignTokens.Spacing.l)
                .padding(.top, DesignTokens.Spacing.l)

                Divider().padding(.horizontal, DesignTokens.Spacing.l)

                HStack(spacing: 0) {
                    StatPill(value: cachedStats.workoutsThisWeekText,
                             label: "This Week",
                             tint: DesignTokens.Muscle.chest)
                    StatDivider()
                    StatPill(value: cachedStats.streakText,
                             label: "Streak",
                             tint: DesignTokens.Status.pr)
                    StatDivider()
                    StatPill(value: cachedStats.volumeText(unit: weightUnit),
                             label: "Volume \(monthShortName)",
                             tint: DesignTokens.Muscle.legs)
                }
                .padding(.bottom, DesignTokens.Spacing.l)
            }
        }
        .padding(.top, DesignTokens.Spacing.xs)
    }

    private var avatarBadge: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [DesignTokens.Brand.blue500, DesignTokens.Brand.orange500],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 64, height: 64)
            Text(initials)
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Profile avatar — \(resolvedDisplayName)")
    }

    // MARK: Setting rows

    private var stepGoalRow: some View {
        Stepper(value: $dailyStepGoal, in: 1000...50000, step: 500) {
            HStack(spacing: 14) {
                IconBadge(systemName: "figure.walk",
                          tint: DesignTokens.Muscle.arms)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Daily Step Goal")
                        .font(.titleMedium).fontWeight(.regular)
                        .foregroundStyle(.primary)
                    Text("\(dailyStepGoal) steps")
                        .font(.footnoteMain).foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.vertical, DesignTokens.Spacing.s)
    }

    private var weightUnitRow: some View {
        HStack(spacing: 14) {
            IconBadge(systemName: "scalemass",
                      tint: DesignTokens.Muscle.shoulders)
            Text("Weight Unit")
                .font(.titleMedium).fontWeight(.regular)
                .foregroundStyle(.primary)
            Spacer()
            Picker("Weight Unit", selection: $weightUnit) {
                Text("kg").tag("kg")
                Text("lbs").tag("lbs")
            }
            .pickerStyle(.segmented)
            .frame(width: 110)
        }
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.vertical, DesignTokens.Spacing.m)
    }

    private var dynamicPlanToggleRow: some View {
        Toggle(isOn: $isDynamicPlan) {
            HStack(spacing: 14) {
                IconBadge(systemName: "arrow.triangle.2.circlepath",
                          tint: DesignTokens.Muscle.chest)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dynamic Plan Rotation")
                        .font(.titleMedium).fontWeight(.regular)
                        .foregroundStyle(.primary)
                    Text(isDynamicPlan ? "Skipped workouts stay in queue" : "Strict calendar order")
                        .font(.footnoteMain).foregroundStyle(.secondary)
                }
            }
        }
        .tint(DesignTokens.Muscle.chest)
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.vertical, DesignTokens.Spacing.m)
    }

    private var cycleStartDateRow: some View {
        HStack(spacing: 14) {
            IconBadge(systemName: "calendar",
                      tint: DesignTokens.Muscle.back)
            Text("Cycle Start Date")
                .font(.titleMedium).fontWeight(.regular)
                .foregroundStyle(.primary)
            Spacer()
            DatePicker("",
                       selection: Binding(
                        get: { Date(timeIntervalSince1970: cycleStartDateInterval) },
                        set: { cycleStartDateInterval = $0.timeIntervalSince1970 }
                       ),
                       displayedComponents: .date)
                .labelsHidden()
        }
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.vertical, DesignTokens.Spacing.m)
    }

    @ViewBuilder
    private var rotationFooterText: some View {
        if isDynamicPlan {
            Text("Skipped workouts remain in the cycle queue so you never miss a training day.")
                .font(.captionMain).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text("The plan strictly follows the calendar starting from this date. Missed workouts are bypassed.")
                .font(.captionMain).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: Derived display values

    private var resolvedDisplayName: String {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Fitness Tracker" : trimmed
    }

    private var initials: String {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "FT" }
        let words = trimmed.split(separator: " ").prefix(2)
        let letters = words.compactMap { $0.first }.map { String($0) }
        return letters.joined().uppercased().isEmpty ? "FT" : letters.joined().uppercased()
    }

    private var latestBodyWeightSublabel: String? {
        guard let latest = bodyWeightStore.logs.first else { return nil }
        return String(format: "Latest: %.1f %@", latest.weight, latest.unit)
    }

    private var monthShortName: String {
        let f = DateFormatter()
        f.dateFormat = "MMM"
        return f.string(from: Date())
    }

    // MARK: Stats refresh

    private func refreshStatsIfNeeded(force: Bool = false) {
        let key = workoutStore.sessions.count
        guard force || key != lastStatsKey else { return }
        cachedStats = ProfileQuickStats.compute(from: workoutStore.sessions, weightUnit: weightUnit)
        lastStatsKey = key
    }
}

// MARK: - Quick stats model

struct ProfileQuickStats {
    let workoutsThisWeek: Int
    let currentStreak: Int
    let totalVolumeThisMonthKg: Double

    static let empty = ProfileQuickStats(workoutsThisWeek: 0, currentStreak: 0, totalVolumeThisMonthKg: 0)

    var workoutsThisWeekText: String { "\(workoutsThisWeek)" }
    var streakText: String { "\(currentStreak)" }

    func volumeText(unit: String) -> String {
        let value: Double
        if unit == "lbs" {
            value = totalVolumeThisMonthKg / 0.453592
        } else {
            value = totalVolumeThisMonthKg
        }
        // Compact display: 12,345 → "12.3k"
        if value >= 10_000 {
            return String(format: "%.1fk", value / 1000)
        } else if value >= 1_000 {
            return String(format: "%.1fk", value / 1000)
        } else {
            return "\(Int(value.rounded()))"
        }
    }

    static func compute(from sessions: [WorkoutSession], weightUnit: String) -> ProfileQuickStats {
        let cal = Calendar.current
        let now = Date()

        // Workouts this week
        let weekInterval = cal.dateInterval(of: .weekOfYear, for: now)
        let workoutsThisWeek: Int
        if let interval = weekInterval {
            workoutsThisWeek = sessions.filter { interval.contains($0.date) }.count
        } else {
            workoutsThisWeek = 0
        }

        // Current streak — consecutive days walking back from today with at
        // least one workout.
        let activeDays: Set<String> = Set(sessions.map { $0.calendarDate })
        var streak = 0
        var probe = cal.startOfDay(for: now)
        // Allow today to be empty without breaking the streak — start probing
        // from today; if today is missing fall back to yesterday.
        if !activeDays.contains(WorkoutSession.calendarDateString(for: probe)) {
            if let y = cal.date(byAdding: .day, value: -1, to: probe) { probe = y } else { probe = now }
        }
        while activeDays.contains(WorkoutSession.calendarDateString(for: probe)) {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: probe) else { break }
            probe = prev
        }

        // Total volume this month — sum of (weight * reps) across all
        // completed sets for sessions dated within the current month.
        let monthInterval = cal.dateInterval(of: .month, for: now)
        var volumeKg: Double = 0
        if let interval = monthInterval {
            for session in sessions where interval.contains(session.date) {
                for log in session.exerciseLogs {
                    for setLog in log.setLogs where setLog.completed {
                        let weight = parseDouble(setLog.weight)
                        let reps = parseDouble(setLog.reps)
                        guard weight > 0, reps > 0 else { continue }
                        // setLog weight is in the user's selected unit at log
                        // time; we store everything in kg-equivalent here.
                        let kg = weightUnit == "lbs" ? weight * 0.453592 : weight
                        volumeKg += kg * reps
                    }
                }
            }
        }

        return ProfileQuickStats(workoutsThisWeek: workoutsThisWeek,
                                 currentStreak: streak,
                                 totalVolumeThisMonthKg: volumeKg)
    }

    private static func parseDouble(_ raw: String) -> Double {
        let normalized = raw.replacingOccurrences(of: ",", with: ".")
        let cleaned = normalized.prefix { $0.isNumber || $0 == "." }
        return Double(cleaned) ?? 0
    }
}

// MARK: - LowerBodyProtectionSettingsView

struct LowerBodyProtectionSettingsView: View {
    @EnvironmentObject var protectionStore: ProtectionStore
    @State private var showingAddRule = false
    @State private var selectedActivityType: ActivityType = ActivityType.allCases.first!

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                SectionHeader(title: "Status")
                IOSCard {
                    Toggle(isOn: $protectionStore.isEnabled) {
                        HStack(spacing: 14) {
                            IconBadge(systemName: "shield.lefthalf.filled",
                                      tint: DesignTokens.Muscle.legs)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Enable Protection")
                                    .font(.titleMedium).fontWeight(.regular)
                                    .foregroundStyle(.primary)
                                Text("Automatically skip lower-body work after intense activities.")
                                    .font(.footnoteMain).foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                    }
                    .tint(DesignTokens.Muscle.chest)
                    .padding(.horizontal, DesignTokens.Spacing.l)
                    .padding(.vertical, DesignTokens.Spacing.m)
                }

                if protectionStore.isEnabled {
                    SectionHeader(title: "Activity Rules")
                    IOSCard {
                        if protectionStore.rules.isEmpty {
                            Text("No rules yet. Add one below to get started.")
                                .font(.subhead).foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, DesignTokens.Spacing.xxl)
                        } else {
                            ForEach(Array(protectionStore.rules.enumerated()), id: \.element.id) { index, rule in
                                ruleRow(at: index)
                                if index != protectionStore.rules.count - 1 {
                                    Divider().padding(.leading, 56)
                                }
                            }
                        }
                    }

                    Text("If any threshold is met, your next workout will avoid lower-body exercises.")
                        .font(.captionMain).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, DesignTokens.Spacing.xl)
                        .padding(.top, DesignTokens.Spacing.xs)

                    Button {
                        showingAddRule = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 18, weight: .semibold))
                            Text("Add Activity Rule")
                                .font(.titleMedium)
                        }
                        .foregroundStyle(DesignTokens.Muscle.chest)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DesignTokens.Spacing.m)
                    }
                    .padding(.horizontal, DesignTokens.Spacing.l)
                    .padding(.top, DesignTokens.Spacing.s)
                }

                Spacer(minLength: 40)
            }
        }
        .background(DesignTokens.Surface.background.ignoresSafeArea())
        .navigationTitle("Protection")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingAddRule) { addRuleSheet }
    }

    @ViewBuilder
    private func ruleRow(at index: Int) -> some View {
        let rule = protectionStore.rules[index]
        let activityType = ActivityType.allCases.first { $0.rawValue == rule.activityName }
        let tint = activityType.map { DesignTokens.color(for: $0) } ?? DesignTokens.Muscle.legs
        let icon = activityType?.systemImage ?? "shield.lefthalf.filled"

        NavigationLink(destination: EditRuleView(rule: $protectionStore.rules[index])) {
            IOSRow(icon: icon,
                   tint: tint,
                   label: rule.activityName,
                   sublabel: rule.summary,
                   disclosure: true)
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                protectionStore.rules.remove(at: index)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private var addRuleSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    SectionHeader(title: "Activity")
                    IOSCard {
                        Picker("Activity", selection: $selectedActivityType) {
                            ForEach(ActivityType.allCases) { type in
                                Text(type.rawValue).tag(type)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DesignTokens.Spacing.s)
                    }

                    Button {
                        protectionStore.rules.append(
                            ProtectionRule(activityName: selectedActivityType.rawValue)
                        )
                        showingAddRule = false
                    } label: {
                        Text("Create Rule")
                            .font(.titleMedium).fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, DesignTokens.Spacing.m)
                            .background(LinearGradient.energy(DesignTokens.Muscle.chest))
                            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous))
                            .ctaShadow(tint: DesignTokens.Muscle.chest)
                    }
                    .padding(.horizontal, DesignTokens.Spacing.l)
                    .padding(.top, DesignTokens.Spacing.l)

                    Spacer(minLength: 40)
                }
            }
            .background(DesignTokens.Surface.background.ignoresSafeArea())
            .navigationTitle("New Rule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showingAddRule = false }
                        .foregroundStyle(DesignTokens.Muscle.chest)
                }
            }
        }
    }
}

// MARK: - EditRuleView

struct EditRuleView: View {
    @Binding var rule: ProtectionRule

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                thresholdSection(title: "Distance Threshold",
                                 icon: "ruler", tint: DesignTokens.Muscle.back,
                                 toggleLabel: "Use Distance",
                                 enabled: $rule.useDistance,
                                 value: $rule.distanceThreshold,
                                 range: 1...500, step: 1, unit: "km")

                thresholdSection(title: "Elevation Gain Threshold",
                                 icon: "mountain.2.fill", tint: DesignTokens.Muscle.legs,
                                 toggleLabel: "Use Elevation",
                                 enabled: $rule.useElevation,
                                 value: $rule.elevationThreshold,
                                 range: 50...5000, step: 50, unit: "m")

                thresholdSection(title: "Duration Threshold",
                                 icon: "clock.fill", tint: DesignTokens.Muscle.core,
                                 toggleLabel: "Use Duration",
                                 enabled: $rule.useDuration,
                                 value: $rule.durationThreshold,
                                 range: 10...600, step: 10, unit: "mins")

                Spacer(minLength: 40)
            }
        }
        .background(DesignTokens.Surface.background.ignoresSafeArea())
        .navigationTitle(rule.activityName)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func thresholdSection(title: String, icon: String, tint: Color,
                                  toggleLabel: String, enabled: Binding<Bool>,
                                  value: Binding<Double>, range: ClosedRange<Double>,
                                  step: Double, unit: String) -> some View {
        SectionHeader(title: title)
        IOSCard {
            Toggle(isOn: enabled) {
                HStack(spacing: 14) {
                    IconBadge(systemName: icon, tint: tint)
                    Text(toggleLabel)
                        .font(.titleMedium).fontWeight(.regular)
                        .foregroundStyle(.primary)
                }
            }
            .tint(DesignTokens.Muscle.chest)
            .padding(.horizontal, DesignTokens.Spacing.l)
            .padding(.vertical, DesignTokens.Spacing.m)

            if enabled.wrappedValue {
                Divider().padding(.leading, 56)
                Stepper(value: value, in: range, step: step) {
                    Text("\(Int(value.wrappedValue)) \(unit)")
                        .font(.titleMedium).fontWeight(.regular)
                        .foregroundStyle(.primary)
                        .monospacedDigit()
                }
                .padding(.horizontal, DesignTokens.Spacing.l)
                .padding(.vertical, DesignTokens.Spacing.s)
            }
        }
    }
}

// MARK: - BodyWeightView

struct BodyWeightView: View {
    @EnvironmentObject var bodyWeightStore: BodyWeightStore
    @AppStorage("weightUnit") private var weightUnit: String = "kg"
    @State private var showingLogSheet = false
    @State private var newWeightText = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if bodyWeightStore.last90Days.count >= 2 {
                    SectionHeader(title: "Last 90 Days")
                    IOSCard {
                        chart
                            .padding(DesignTokens.Spacing.l)
                    }
                }

                SectionHeader(title: "History")
                IOSCard {
                    if bodyWeightStore.logs.isEmpty {
                        Text("No entries yet. Tap + to log your weight.")
                            .font(.subhead).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 32)
                    } else {
                        ForEach(bodyWeightStore.logs) { log in
                            historyRow(log: log)
                            if log.id != bodyWeightStore.logs.last?.id {
                                Divider().padding(.leading, 56)
                            }
                        }
                    }
                }

                Spacer(minLength: 40)
            }
        }
        .background(DesignTokens.Surface.background.ignoresSafeArea())
        .navigationTitle("Body Weight")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: { newWeightText = ""; showingLogSheet = true }) {
                    Image(systemName: "plus")
                        .foregroundStyle(DesignTokens.Muscle.chest)
                }
            }
        }
        .sheet(isPresented: $showingLogSheet) { logSheet }
    }

    @ViewBuilder
    private var chart: some View {
        let tint = DesignTokens.Muscle.chest
        Chart(bodyWeightStore.last90Days) { log in
            AreaMark(
                x: .value("Date", log.date),
                y: .value("Weight", log.weight)
            )
            .foregroundStyle(LinearGradient.areaFade(tint))
            .interpolationMethod(.catmullRom)

            LineMark(
                x: .value("Date", log.date),
                y: .value("Weight", log.weight)
            )
            .foregroundStyle(tint)
            .interpolationMethod(.catmullRom)
            .lineStyle(StrokeStyle(lineWidth: 2.5))

            PointMark(
                x: .value("Date", log.date),
                y: .value("Weight", log.weight)
            )
            .foregroundStyle(tint)
            .symbolSize(40)
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisValueLabel {
                    if let v = value.as(Double.self) {
                        Text(String(format: "%.0f", v)).font(.captionMain)
                    }
                }
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3]))
                    .foregroundStyle(DesignTokens.Surface.divider)
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) {
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    .font(.captionMain)
            }
        }
        .frame(height: 180)
    }

    @ViewBuilder
    private func historyRow(log: BodyWeightLog) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: DesignTokens.Radius.s, style: .continuous)
                    .fill(LinearGradient.energy(DesignTokens.Muscle.chest))
                    .frame(width: 32, height: 32)
                Image(systemName: "scalemass.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(formattedDate(log.date))
                    .font(.titleMedium).fontWeight(.regular)
                    .foregroundStyle(.primary)
                Text(relativeDate(log.date))
                    .font(.footnoteMain).foregroundStyle(.secondary)
            }
            Spacer()
            Text(String(format: "%.1f %@", log.weight, log.unit))
                .font(.titleMedium).fontWeight(.semibold)
                .foregroundStyle(.primary)
                .monospacedDigit()
        }
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.vertical, DesignTokens.Spacing.m)
    }

    private var logSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    SectionHeader(title: "Today's Weight")
                    IOSCard {
                        HStack(spacing: 12) {
                            IconBadge(systemName: "scalemass.fill",
                                      tint: DesignTokens.Muscle.chest)
                            TextField("0.0", text: $newWeightText)
                                .keyboardType(.decimalPad)
                                .font(.titleMedium)
                                .foregroundStyle(.primary)
                            Text(weightUnit)
                                .font(.titleMedium)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, DesignTokens.Spacing.l)
                        .padding(.vertical, DesignTokens.Spacing.m)
                    }
                    Spacer(minLength: 40)
                }
            }
            .background(DesignTokens.Surface.background.ignoresSafeArea())
            .navigationTitle("Log Weight")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showingLogSheet = false }
                        .foregroundStyle(DesignTokens.Muscle.chest)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveNewWeight() }
                        .foregroundStyle(DesignTokens.Muscle.chest)
                        .disabled(!isValidWeight)
                }
            }
            .presentationDetents([.height(260)])
        }
    }

    private var isValidWeight: Bool {
        let normalized = newWeightText.replacingOccurrences(of: ",", with: ".")
        guard let v = Double(normalized) else { return false }
        return v > 0
    }

    private func saveNewWeight() {
        let normalized = newWeightText.replacingOccurrences(of: ",", with: ".")
        if let w = Double(normalized), w > 0 {
            bodyWeightStore.add(BodyWeightLog(weight: w, unit: weightUnit))
            showingLogSheet = false
        }
    }

    private static let longFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEEE, MMMM d"; return f
    }()

    private func formattedDate(_ date: Date) -> String {
        Self.longFormatter.string(from: date)
    }

    private func relativeDate(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Today" }
        if cal.isDateInYesterday(date) { return "Yesterday" }
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .short
        return f.localizedString(for: date, relativeTo: Date())
    }
}
