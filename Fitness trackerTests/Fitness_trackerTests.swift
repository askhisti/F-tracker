import Foundation
import Testing
@testable import Fitness_tracker

// MARK: - Previous Weights Tests
struct PreviousWeightsTests {

    @Test func returnsEmpty_whenNoSessions() {
        let template = ExerciseTemplate(name: "Squat", targetSets: 3, targetReps: "8", notes: "")
        let result = previousWeights(for: template, in: [])
        #expect(result.isEmpty)
    }

    @Test func returnsWeights_matchingByExerciseId() {
        let template = ExerciseTemplate(name: "Squat", targetSets: 1, targetReps: "8", notes: "")
        var exLog = ExerciseLog(template: template)
        exLog.setLogs[0].completed = true
        exLog.setLogs[0].weight = "100"

        let wTemplate = WorkoutTemplate(cycleDay: 1, title: "Lower", subtitle: "", kind: .training, estimatedMinutes: 50, exercises: [template])
        let session = WorkoutSession(template: wTemplate, exerciseLogs: [exLog], notes: "")

        let result = previousWeights(for: template, in: [session])
        #expect(result == ["100"])
    }

    @Test func returnsWeights_matchingByName_whenIdDiffers() {
        let originalTemplate = ExerciseTemplate(name: "Bench Press", targetSets: 1, targetReps: "8", notes: "")
        let newTemplate = ExerciseTemplate(name: "Bench Press", targetSets: 4, targetReps: "6", notes: "")

        var exLog = ExerciseLog(template: originalTemplate)
        exLog.setLogs[0].completed = true
        exLog.setLogs[0].weight = "80"

        let wTemplate = WorkoutTemplate(cycleDay: 1, title: "Upper", subtitle: "", kind: .training, estimatedMinutes: 50, exercises: [originalTemplate])
        let session = WorkoutSession(template: wTemplate, exerciseLogs: [exLog], notes: "")

        let result = previousWeights(for: newTemplate, in: [session])
        #expect(result == ["80"])
    }

    @Test func returnsMultipleWeights_whenMultipleSetsCompleted() {
        let template = ExerciseTemplate(name: "Deadlift", targetSets: 3, targetReps: "5", notes: "")
        var exLog = ExerciseLog(template: template)
        exLog.setLogs[0].completed = true; exLog.setLogs[0].weight = "120"
        exLog.setLogs[1].completed = true; exLog.setLogs[1].weight = "125"
        exLog.setLogs[2].completed = true; exLog.setLogs[2].weight = "130"

        let wTemplate = WorkoutTemplate(cycleDay: 1, title: "Lower", subtitle: "", kind: .training, estimatedMinutes: 50, exercises: [template])
        let session = WorkoutSession(template: wTemplate, exerciseLogs: [exLog], notes: "")

        let prev = previousWeights(for: template, in: [session])
        #expect(prev == ["120", "125", "130"])
    }
}

// MARK: - Progress Engine Tests
struct ProgressEngineTests {

    @Test func e1RM_epleyFormula() {
        let engine = ProgressEngine(sessions: [])
        let result = engine.e1RM(weight: 100, reps: 10)
        let expected = 100.0 * (1.0 + 10.0 / 30.0)
        #expect(abs(result - expected) < 0.001)
    }

    @Test func e1RM_singleRep_returnsWeight() {
        let engine = ProgressEngine(sessions: [])
        #expect(abs(engine.e1RM(weight: 140, reps: 1) - 140 * (1 + 1.0/30.0)) < 0.001)
    }

    @Test func e1RM_zeroReps_returnsWeight() {
        let engine = ProgressEngine(sessions: [])
        #expect(engine.e1RM(weight: 80, reps: 0) == 80)
    }

    @Test func e1RM_zeroWeight_returnsZero() {
        let engine = ProgressEngine(sessions: [])
        #expect(engine.e1RM(weight: 0, reps: 10) == 0)
    }

    @Test func radarData_returnsAllMuscleGroups() {
        let engine = ProgressEngine(sessions: [])
        let data = engine.radarData()
        #expect(data.count == MuscleGroup.allCases.count)
    }

    @Test func radarData_allZero_whenNoSessions() {
        let engine = ProgressEngine(sessions: [])
        let data = engine.radarData()
        for group in MuscleGroup.allCases {
            #expect(data[group]?.current == 0)
            #expect(data[group]?.previous == 0)
        }
    }

    @Test func exerciseProgressions_requiresAtLeast2Sessions() {
        let template = ExerciseTemplate(name: "Squat", targetSets: 1, targetReps: "8", notes: "")
        var exLog = ExerciseLog(template: template)
        exLog.setLogs[0].completed = true
        exLog.setLogs[0].weight = "100"

        let wTemplate = WorkoutTemplate(cycleDay: 1, title: "Lower", subtitle: "", kind: .training, estimatedMinutes: 50, exercises: [template])
        let session = WorkoutSession(template: wTemplate, exerciseLogs: [exLog], notes: "")
        let engine = ProgressEngine(sessions: [session])
        #expect(engine.exerciseProgressions().isEmpty)
    }

    @Test func exerciseProgressions_trendPositive_whenWeightIncreases() {
        let template = ExerciseTemplate(name: "Squat", targetSets: 1, targetReps: "5", notes: "")
        let wTemplate = WorkoutTemplate(cycleDay: 1, title: "Lower", subtitle: "", kind: .training, estimatedMinutes: 50, exercises: [template])

        func makeSession(weight: String, daysAgo: Int) -> WorkoutSession {
            let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: Date())!
            var exLog = ExerciseLog(template: template)
            exLog.setLogs[0].completed = true
            exLog.setLogs[0].reps = "5"
            exLog.setLogs[0].weight = weight
            return WorkoutSession(template: wTemplate, exerciseLogs: [exLog], notes: "", date: date)
        }

        let sessions = [makeSession(weight: "80", daysAgo: 14), makeSession(weight: "100", daysAgo: 7)]
        let engine = ProgressEngine(sessions: sessions)
        let progressions = engine.exerciseProgressions()
        #expect(!progressions.isEmpty)
        #expect(progressions[0].trendPercent > 0)
    }

    @Test func exerciseProgressData_trendPercent_correctCalculation() {
        let dataPoints: [(date: Date, e1RM: Double)] = [
            (date: Calendar.current.date(byAdding: .day, value: -14, to: Date())!, e1RM: 100),
            (date: Date(), e1RM: 110)
        ]
        let data = ExerciseProgressData(id: "Test", name: "Test", muscleGroup: .chest, dataPoints: dataPoints)
        #expect(abs(data.trendPercent - 10.0) < 0.001)
    }
}

// MARK: - Best E1RM Tests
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
        let expected = 85.0 * (1.0 + 5.0 / 30.0)
        #expect(result != nil)
        #expect(abs(result! - expected) < 0.001)
    }

    @Test func returnsNil_forDifferentExerciseName() {
        let template = ExerciseTemplate(name: "Squat", targetSets: 1, targetReps: "5", notes: "")
        var exLog = ExerciseLog(template: template)
        exLog.setLogs[0].completed = true; exLog.setLogs[0].reps = "5"; exLog.setLogs[0].weight = "100"
        let wt = WorkoutTemplate(cycleDay: 1, title: "Lower", subtitle: "", kind: .training, estimatedMinutes: 50, exercises: [template])
        let session = WorkoutSession(template: wt, exerciseLogs: [exLog], notes: "")
        #expect(bestE1RM(for: "Bench Press", in: [session]) == nil)
    }
}

// MARK: - Activity Summary Tests
struct ActivitySummaryTests {

    @Test func activityField_unit_distance() {
        #expect(ActivityField.distance.unit == "km")
    }

    @Test func activityField_unit_duration() {
        #expect(ActivityField.duration.unit == "min")
    }

    @Test func activityField_unit_labelFields_empty() {
        #expect(ActivityField.yogaStyle.unit == "")
        #expect(ActivityField.intensity.unit == "")
        #expect(ActivityField.gradeRange.unit == "")
        #expect(ActivityField.notes.unit == "")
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

    @Test func emptyValues_summary_isEmpty() {
        let log = ActivityLog(type: .hike, date: Date(), values: [:])
        #expect(log.summary.isEmpty)
    }
}

// MARK: - Workout Recommendation Tests
struct WorkoutRecommendationEngineTests {

    @Test func dynamicPlan_skipsWorkoutCompletedEarlierOnSameDay() {
        let lower = WorkoutTemplate(cycleDay: 1, title: "Lower", subtitle: "", kind: .training, estimatedMinutes: 50, exercises: [], storedFocus: .lower)
        let upper = WorkoutTemplate(cycleDay: 2, title: "Upper", subtitle: "", kind: .training, estimatedMinutes: 45, exercises: [], storedFocus: .upper)
        let targetDate = Self.date(year: 2026, month: 5, day: 1, hour: 18)
        let completedDate = Self.date(year: 2026, month: 5, day: 1, hour: 10)
        let session = WorkoutSession(template: lower, exerciseLogs: [], notes: "", date: completedDate)

        let engine = WorkoutRecommendationEngine(
            plan: WorkoutPlan(templates: [lower, upper]),
            sessions: [session],
            activities: [],
            protectLowerBody: false,
            protectionRules: [],
            isDynamicPlan: true,
            cycleStartDate: targetDate
        )

        #expect(engine.recommendation(for: targetDate).id == upper.id)
    }

    @Test func calendarPlan_avoidsLowerBodyWhenLowerWasCompletedEarlierOnSameDay() {
        let lower = WorkoutTemplate(cycleDay: 1, title: "Lower", subtitle: "", kind: .training, estimatedMinutes: 50, exercises: [], storedFocus: .lower)
        let upper = WorkoutTemplate(cycleDay: 2, title: "Upper", subtitle: "", kind: .training, estimatedMinutes: 45, exercises: [], storedFocus: .upper)
        let targetDate = Self.date(year: 2026, month: 5, day: 1, hour: 18)
        let completedDate = Self.date(year: 2026, month: 5, day: 1, hour: 10)
        let session = WorkoutSession(template: lower, exerciseLogs: [], notes: "", date: completedDate)

        let engine = WorkoutRecommendationEngine(
            plan: WorkoutPlan(templates: [lower, upper]),
            sessions: [session],
            activities: [],
            protectLowerBody: false,
            protectionRules: [],
            isDynamicPlan: false,
            cycleStartDate: targetDate
        )

        #expect(engine.recommendation(for: targetDate).id == upper.id)
    }

    private static func date(year: Int, month: Int, day: Int, hour: Int) -> Date {
        var components = DateComponents()
        components.calendar = Calendar(identifier: .gregorian)
        components.timeZone = TimeZone(secondsFromGMT: 0)
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        return components.date!
    }
}

// MARK: - Exercise Metadata Tests
struct ExerciseMetadataTests {

    @Test func defaultPlanExercise_resolvesSpecificMuscleGroupAndIcon() {
        let template = ExerciseTemplate(name: "Back Squat", targetSets: 4, targetReps: "6-8", notes: "")

        #expect(template.muscleGroup == .legs)
        #expect(template.systemImage == "figure.strengthtraining.traditional")
    }

    @Test func defaultPlanCoreExercise_resolvesCoreMetadata() {
        let template = ExerciseTemplate(name: "Pallof Press", targetSets: 3, targetReps: "12 each side", notes: "")

        #expect(template.muscleGroup == .core)
        #expect(template.systemImage == "figure.core.training")
    }

    @Test func exerciseLog_usesResolvedTemplateMetadata() {
        let template = ExerciseTemplate(name: "Barbell Bench Press", targetSets: 3, targetReps: "5", notes: "")
        let log = ExerciseLog(template: template)

        #expect(log.muscleGroup == .chest)
        #expect(log.systemImage == "figure.strengthtraining.traditional")
    }

    @Test func defaultPlanExercises_doNotUseGenericFallbackMetadata() {
        let unresolved = WorkoutPlan.defaultPlan.templates
            .flatMap(\.exercises)
            .filter { $0.muscleGroup == .fullBody && $0.systemImage == "dumbbell.fill" }

        #expect(unresolved.isEmpty)
    }

    @Test func fallbackMuscleActivation_isNotEmptyForKnownGroup() {
        let activation = ExerciseMuscleMap.activation(for: "Custom Quad Work", muscleGroup: .legs)

        #expect(!activation.primary.isEmpty)
        #expect(activation.primary.contains(.quadRectus))
    }
}

// MARK: - Exercise Media Catalog Tests
struct ExerciseMediaCatalogTests {

    @Test func everyBuiltInExercise_hasMediaEntry() {
        let missing = ExerciseDatabase.all
            .map(\.name)
            .filter { ExerciseMediaCatalog.media(forExerciseName: $0) == nil }

        #expect(missing.isEmpty, "Missing media entries: \(missing.joined(separator: ", "))")
    }

    @Test func everyDefaultPlanExercise_hasMediaEntry() {
        let missing = WorkoutPlan.defaultPlan.templates
            .flatMap(\.exercises)
            .map(\.name)
            .filter { ExerciseMediaCatalog.media(forExerciseName: $0) == nil }

        #expect(missing.isEmpty, "Missing default plan media entries: \(missing.joined(separator: ", "))")
    }

    @Test func everyMediaEntry_hasUniqueExerciseName() {
        let names = ExerciseMediaCatalog.all.map { ExerciseMediaCatalog.normalizedName($0.exerciseName) }
        let duplicates = Dictionary(grouping: names, by: { $0 })
            .filter { $0.value.count > 1 }
            .map(\.key)

        #expect(duplicates.isEmpty, "Duplicate media exercise names: \(duplicates.joined(separator: ", "))")
    }

    @Test func everyMediaEntry_hasUniqueVideoFilename() {
        let filenames = ExerciseMediaCatalog.all.map(\.videoFilename)
        let duplicates = Dictionary(grouping: filenames, by: { $0 })
            .filter { $0.value.count > 1 }
            .map(\.key)

        #expect(duplicates.isEmpty, "Duplicate video filenames: \(duplicates.joined(separator: ", "))")
    }

    @Test func mediaEntries_useMP4Filenames() {
        let invalid = ExerciseMediaCatalog.all
            .map(\.videoFilename)
            .filter { !$0.hasSuffix(".mp4") }

        #expect(invalid.isEmpty, "Invalid video filenames: \(invalid.joined(separator: ", "))")
    }

    @Test func mediaEntries_haveConciseCoachingText() {
        let invalid = ExerciseMediaCatalog.all.filter {
            $0.coachingText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
            $0.coachingText.count > 180
        }

        #expect(invalid.isEmpty, "Invalid coaching text: \(invalid.map(\.exerciseName).joined(separator: ", "))")
    }

    @Test func everyMediaEntry_hasBundledVideoFile() {
        let missing = ExerciseMediaCatalog.all.filter { media in
            media.videoURL(in: .main) == nil
        }

        #expect(missing.isEmpty, "Missing videos: \(missing.map(\.videoFilename).joined(separator: ", "))")
    }
}
