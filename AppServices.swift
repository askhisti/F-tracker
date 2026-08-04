import Foundation
import Combine
import HealthKit
import SwiftUI

// MARK: - 1. JSON CODING EXTENSIONS
extension JSONEncoder {
    static var fitness: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

extension JSONDecoder {
    static var fitness: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

// MARK: - 2. LOCAL STORAGE URL RESOLVER
private func resolvedURL(for fileName: String) -> URL {
    FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent(fileName)
}

// MARK: - 3. WORKOUT DATA HELPERS
func previousWeights(for template: ExerciseTemplate, in sessions: [WorkoutSession]) -> [String] {
    guard let match = sessions.lazy
        .flatMap(\.exerciseLogs)
        .first(where: { $0.exerciseId == template.id || $0.name == template.name })
    else { return [] }
    return match.completedSetLogs.map(\.weight)
}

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

// MARK: - 4. WORKOUT STORE
@MainActor
final class WorkoutStore: ObservableObject {
    @Published private(set) var sessions: [WorkoutSession] = []
    private let fileName = "workout-sessions.json"

    func load() {
        guard let data = try? Data(contentsOf: storeURL) else { return }
        do {
            sessions = sort(try JSONDecoder.fitness.decode([WorkoutSession].self, from: data))
        } catch {
            print("[WorkoutStore] Decode error: \(error)")
        }
    }

    func save(_ session: WorkoutSession) {
        sessions.insert(session, at: 0)
        sessions = sort(sessions)
        persist()
    }

    func update(_ session: WorkoutSession) {
        if let idx = sessions.firstIndex(where: { $0.id == session.id }) {
            sessions[idx] = session
            sessions = sort(sessions)
            persist()
        }
    }

    func delete(_ session: WorkoutSession) {
        sessions.removeAll { $0.id == session.id }
        persist()
    }

    private func sort(_ sessions: [WorkoutSession]) -> [WorkoutSession] {
        sessions.sorted {
            if $0.date == $1.date { return $0.loggedAt > $1.loggedAt }
            return $0.date > $1.date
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

    private var storeURL: URL { resolvedURL(for: fileName) }
}

// MARK: - 5. ACTIVITY STORE
@MainActor
final class ActivityStore: ObservableObject {
    @Published private(set) var activities: [ActivityLog] = []
    private let fileName = "activity-logs.json"

    func load() {
        guard let data = try? Data(contentsOf: storeURL) else { return }
        do {
            activities = sort(try JSONDecoder.fitness.decode([ActivityLog].self, from: data))
        } catch {
            print("[ActivityStore] Decode error: \(error)")
        }
    }

    func save(_ activity: ActivityLog) {
        activities.insert(activity, at: 0)
        activities = sort(activities)
        persist()
    }

    func update(_ activity: ActivityLog) {
        if let idx = activities.firstIndex(where: { $0.id == activity.id }) {
            activities[idx] = activity
            activities = sort(activities)
            persist()
        }
    }

    func delete(_ activity: ActivityLog) {
        activities.removeAll { $0.id == activity.id }
        persist()
    }

    func activities(on calendarDate: String) -> [ActivityLog] {
        activities.filter { $0.calendarDate == calendarDate }
    }

    private func sort(_ activities: [ActivityLog]) -> [ActivityLog] {
        activities.sorted {
            if $0.date == $1.date { return $0.loggedAt > $1.loggedAt }
            return $0.date > $1.date
        }
    }

    private func persist() {
        do {
            let data = try JSONEncoder.fitness.encode(activities)
            try data.write(to: storeURL, options: [.atomic])
        } catch {
            print("[ActivityStore] Persist error: \(error)")
        }
    }

    private var storeURL: URL { resolvedURL(for: fileName) }
}

// MARK: - 6. PLAN STORE
@MainActor
final class PlanStore: ObservableObject {
    @Published private(set) var plan: WorkoutPlan = .defaultPlan
    private let fileName = "workout-plan.json"

    func load() {
        guard let data = try? Data(contentsOf: storeURL) else { return }
        do {
            plan = try JSONDecoder.fitness.decode(WorkoutPlan.self, from: data)
        } catch {
            print("[PlanStore] Decode error: \(error)")
        }
    }

    func update(_ template: WorkoutTemplate) {
        guard let index = plan.templates.firstIndex(where: { $0.id == template.id }) else { return }
        plan.templates[index] = template
        persist()
    }

    func addTemplate() {
        let newDay = plan.templates.count + 1
        let newTemplate = WorkoutTemplate(
            id: UUID(), cycleDay: newDay, title: "New Plan Day", subtitle: "Tap to edit",
            kind: .training, estimatedMinutes: 45, exercises: [], dailyActions: []
        )
        plan.templates.append(newTemplate)
        persist()
    }

    func deleteTemplates(at offsets: IndexSet) {
        plan.templates.remove(atOffsets: offsets)
        reindexCycleDays()
        persist()
    }

    func moveTemplates(from source: IndexSet, to destination: Int) {
        plan.templates.move(fromOffsets: source, toOffset: destination)
        reindexCycleDays()
        persist()
    }

    private func reindexCycleDays() {
        for i in 0..<plan.templates.count {
            let old = plan.templates[i]
            plan.templates[i] = WorkoutTemplate(
                id: old.id, cycleDay: i + 1, title: old.title, subtitle: old.subtitle,
                kind: old.kind, estimatedMinutes: old.estimatedMinutes,
                exercises: old.exercises, dailyActions: old.dailyActions,
                storedFocus: old.storedFocus
            )
        }
    }

    private func persist() {
        do {
            let data = try JSONEncoder.fitness.encode(plan)
            try data.write(to: storeURL, options: [.atomic])
        } catch {
            print("[PlanStore] Persist error: \(error)")
        }
    }

    private var storeURL: URL { resolvedURL(for: fileName) }
}

// MARK: - 7. HEALTHKIT STEP SERVICE
@MainActor
final class HealthKitStepService: ObservableObject {
    @Published private(set) var todaySteps: Int = 0
    @Published private(set) var isAvailable: Bool = true
    @AppStorage("dailyStepGoal") var dailyGoal: Int = 8000

    private let healthStore = HKHealthStore()

    var progress: Double {
        min(Double(todaySteps) / Double(dailyGoal), 1)
    }

    func requestAuthorization() async {
        guard HKHealthStore.isHealthDataAvailable(),
              let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else {
            isAvailable = false
            return
        }
        do {
            try await healthStore.requestAuthorization(toShare: [], read: [stepType])
        } catch {
            isAvailable = false
        }
    }

    func refreshTodaySteps() async {
        self.todaySteps = await fetchSteps(for: Date())
    }

    func fetchSteps(for date: Date) async -> Int {
        guard HKHealthStore.isHealthDataAvailable(),
              let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return 0 }

        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else { return 0 }

        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: endOfDay, options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: stepType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, statistics, _ in
                let count = statistics?.sumQuantity()?.doubleValue(for: HKUnit.count()) ?? 0
                continuation.resume(returning: Int(count))
            }
            healthStore.execute(query)
        }
    }
}

// MARK: - 8. PROTECTION RULES
struct ProtectionRule: Identifiable, Codable, Equatable {
    var id = UUID()
    var activityName: String
    var useDistance: Bool = false
    var distanceThreshold: Double = 0
    var useElevation: Bool = false
    var elevationThreshold: Double = 0
    var useDuration: Bool = false
    var durationThreshold: Double = 0

    var summary: String {
        var parts: [String] = []
        if useDistance { parts.append(">\(Int(distanceThreshold))km") }
        if useElevation { parts.append(">\(Int(elevationThreshold))m") }
        if useDuration { parts.append(">\(Int(durationThreshold))min") }
        if parts.isEmpty { return "Any logged session triggers rest" }
        return parts.joined(separator: " OR ")
    }
}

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
        let url = resolvedURL(for: fileName)
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder.fitness.decode(ProtectionData.self, from: data) {
            isEnabled = decoded.isEnabled
            rules = decoded.rules
            return
        }

        // Migrate from old split storage (UserDefaults + old JSON file)
        let hadOldSetting = UserDefaults.standard.object(forKey: "protectLowerBody") != nil
        let oldEnabled = hadOldSetting ? UserDefaults.standard.bool(forKey: "protectLowerBody") : true
        let oldURL = resolvedURL(for: "protection-rules.json")
        let oldRules: [ProtectionRule]
        if let data = try? Data(contentsOf: oldURL),
           let decoded = try? JSONDecoder().decode([ProtectionRule].self, from: data) {
            oldRules = decoded
        } else {
            oldRules = [
                ProtectionRule(activityName: "Hike", useDistance: true, distanceThreshold: 10, useElevation: true, elevationThreshold: 500),
                ProtectionRule(activityName: "Cycling", useDistance: true, distanceThreshold: 50),
                ProtectionRule(activityName: "Spinning")
            ]
        }
        isEnabled = oldEnabled
        rules = oldRules
        persist()
    }

    func persist() {
        let data = ProtectionData(isEnabled: isEnabled, rules: rules)
        if let encoded = try? JSONEncoder.fitness.encode(data) {
            try? encoded.write(to: resolvedURL(for: fileName), options: [.atomic])
        }
    }
}

// MARK: - 9. CUSTOM EXERCISE STORE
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

// MARK: - 10. BODY WEIGHT STORE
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

// MARK: - 11. RECOMMENDATION ENGINE
struct WorkoutRecommendationEngine {
    let plan: WorkoutPlan
    let sessions: [WorkoutSession]
    let activities: [ActivityLog]

    let protectLowerBody: Bool
    let protectionRules: [ProtectionRule]
    let isDynamicPlan: Bool
    let cycleStartDate: Date

    var trainingTemplates: [WorkoutTemplate] {
        plan.templates.filter { $0.kind == .training }
    }

    func recommendation(for date: Date) -> WorkoutTemplate {
        let baseRecommendation: WorkoutTemplate

        if isDynamicPlan {
            let pending = pendingTemplates(upTo: date)
            baseRecommendation = pending.first ?? trainingTemplates.first ?? plan.templates.first!
        } else {
            let allTemplates = plan.templates
            if allTemplates.isEmpty { return WorkoutTemplate(cycleDay: 1, title: "Empty Plan", subtitle: "", kind: .rest, estimatedMinutes: 0) }

            let start = Calendar.current.startOfDay(for: cycleStartDate)
            let target = Calendar.current.startOfDay(for: date)
            let daysElapsed = Calendar.current.dateComponents([.day], from: start, to: target).day ?? 0
            let index = ((daysElapsed % allTemplates.count) + allTemplates.count) % allTemplates.count
            baseRecommendation = allTemplates[index]
        }

        var recommended = baseRecommendation

        if shouldAvoidLowerBody(on: date),
           recommended.focus == .lower,
           let upper = trainingTemplates.first(where: { $0.focus == .upper && $0.id != recommended.id }) {
            recommended = upper
        }

        if lastCompletedStrength(before: date)?.focus == .lower,
           recommended.focus == .lower,
           let upper = trainingTemplates.first(where: { $0.focus == .upper && $0.id != recommended.id }) {
            recommended = upper
        }

        return recommended
    }

    func swapCandidates(for date: Date, current: WorkoutTemplate) -> [WorkoutTemplate] {
        var candidates = trainingTemplates.filter { $0.id != current.id }
        let avoidLower = shouldAvoidLowerBody(on: date) || (lastCompletedStrength(before: date)?.focus == .lower)
        if avoidLower { candidates = candidates.filter { $0.focus != .lower } }
        return candidates
    }

    func pendingTemplates() -> [WorkoutTemplate] {
        pendingTemplates(upTo: nil)
    }

    private func pendingTemplates(upTo date: Date?) -> [WorkoutTemplate] {
        let templates = trainingTemplates
        guard !templates.isEmpty else { return [] }

        var pending = templates
        let relevantSessions = sessions
            .filter { session in
                guard let date else { return true }
                let targetDay = Calendar.current.startOfDay(for: date)
                let sessionDay = Calendar.current.startOfDay(for: session.date)
                return sessionDay <= targetDay
            }
            .sorted(by: { $0.date < $1.date })

        for session in relevantSessions {
            guard let template = template(for: session, in: templates) else { continue }
            if pending.isEmpty { pending = templates }
            if let index = pending.firstIndex(where: { $0.id == template.id }) {
                pending.remove(at: index)
            }
        }
        return pending.isEmpty ? templates : pending
    }

    private func lastCompletedStrength(before date: Date) -> WorkoutTemplate? {
        let selectedDay = Calendar.current.startOfDay(for: date)
        return sessions
            .filter { Calendar.current.startOfDay(for: $0.date) <= selectedDay }
            .sorted { $0.date > $1.date }
            .compactMap { template(for: $0, in: trainingTemplates) }
            .first
    }

    private func shouldAvoidLowerBody(on date: Date) -> Bool {
        guard protectLowerBody else { return false }
        guard let previousDay = Calendar.current.date(byAdding: .day, value: -1, to: date) else { return false }
        let previousCalendarDate = WorkoutSession.calendarDateString(for: previousDay)

        let yesterdaysActivities = activities.filter { $0.calendarDate == previousCalendarDate }

        for activity in yesterdaysActivities {
            if let rule = protectionRules.first(where: { $0.activityName == activity.type.rawValue }) {
                let dist = numericValue(activity.values[.distance])
                let elev = numericValue(activity.values[.elevationGain])
                let dur = numericValue(activity.values[.duration])

                if rule.useDistance && dist >= rule.distanceThreshold { return true }
                if rule.useElevation && elev >= rule.elevationThreshold { return true }
                if rule.useDuration && dur >= rule.durationThreshold { return true }
                if !rule.useDistance && !rule.useElevation && !rule.useDuration { return true }
            }
        }
        return false
    }

    private func numericValue(_ string: String?) -> Double {
        guard let text = string else { return 0 }
        let normalized = text.replacingOccurrences(of: ",", with: ".")
        return Double(normalized.prefix { $0.isNumber || $0 == "." }) ?? 0
    }

    private func template(for session: WorkoutSession, in templates: [WorkoutTemplate]) -> WorkoutTemplate? {
        if let templateId = session.templateId, let template = templates.first(where: { $0.id == templateId }) {
            return template
        }
        return templates.first { $0.cycleDay == session.cycleDay || $0.title == session.workoutTitle }
    }
}

// MARK: - 10. PROGRESS ENGINE

struct ExerciseProgressData: Identifiable {
    let id: String   // exercise name — stable across renders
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
            return ExerciseProgressData(id: name, name: name, muscleGroup: muscleGroup, dataPoints: points)
        }.sorted { abs($0.trendPercent) > abs($1.trendPercent) }
    }
}
