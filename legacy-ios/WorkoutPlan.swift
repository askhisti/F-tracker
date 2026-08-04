import Foundation

struct WorkoutPlan: Codable, Hashable {
    var templates: [WorkoutTemplate]

    func template(for date: Date, cycleStartDate: Date, calendar: Calendar = .current) -> WorkoutTemplate {
        guard !templates.isEmpty else {
            return Self.defaultPlan.templates[0]
        }

        let start = calendar.startOfDay(for: cycleStartDate)
        let today = calendar.startOfDay(for: date)
        let daysElapsed = calendar.dateComponents([.day], from: start, to: today).day ?? 0
        let cycleIndex = ((daysElapsed % templates.count) + templates.count) % templates.count
        return templates[cycleIndex]
    }

    static let defaultPlan = WorkoutPlan(templates: [
        WorkoutTemplate(
            cycleDay: 1,
            title: "Lower A",
            subtitle: "Squat focus",
            kind: .training,
            estimatedMinutes: 55,
            exercises: [
                ExerciseTemplate(name: "Back Squat", targetSets: 4, targetReps: "6-8", notes: "Heavy. Full depth. 3 min rest."),
                ExerciseTemplate(name: "Bulgarian Split Squat", targetSets: 3, targetReps: "10 each leg", notes: "90s rest. Most hiking-specific exercise."),
                ExerciseTemplate(name: "Leg Press", targetSets: 3, targetReps: "12", notes: "Feet shoulder-width. Controlled descent."),
                ExerciseTemplate(name: "Walking Lunge", targetSets: 3, targetReps: "12 each leg", notes: "Weighted dumbbells. No knee caving."),
                ExerciseTemplate(name: "Eccentric Step-Down", section: "Knee Prehab", targetSets: 3, targetReps: "12 each leg", notes: "Stand on step, lower slowly 4 seconds on right leg only. Key for descent."),
                ExerciseTemplate(name: "Terminal Knee Extension", section: "Knee Prehab", targetSets: 3, targetReps: "20 each leg", notes: "Band behind knee. VMO isolation."),
                ExerciseTemplate(name: "Clamshells with Band", section: "Knee Prehab", targetSets: 3, targetReps: "20 each side", notes: "Hip abductors. Reduces medial knee load."),
                ExerciseTemplate(name: "Dead Bug", section: "Core", targetSets: 3, targetReps: "10 each side", notes: "Lower back glued to floor throughout."),
                ExerciseTemplate(name: "Plank", section: "Core", targetSets: 3, targetReps: "45 sec", notes: "Squeeze glutes. No hip sag.")
            ],
            dailyActions: dailyNonNegotiables
        ),
        WorkoutTemplate(
            cycleDay: 2,
            title: "Upper A",
            subtitle: "Push primary",
            kind: .training,
            estimatedMinutes: 58,
            exercises: [
                ExerciseTemplate(name: "Barbell Bench Press", targetSets: 4, targetReps: "5-6", notes: "Heavy. 3 min rest."),
                ExerciseTemplate(name: "Barbell Bent-Over Row", targetSets: 4, targetReps: "8-10", notes: "Same weight session as bench. 2 min rest."),
                ExerciseTemplate(name: "Incline DB Press", targetSets: 3, targetReps: "10-12", notes: "30 degree incline. 90s rest."),
                ExerciseTemplate(name: "Seated Cable Row", targetSets: 3, targetReps: "12", notes: "Full stretch each rep. 60s rest."),
                ExerciseTemplate(name: "DB Lateral Raise", targetSets: 3, targetReps: "15", notes: "Controlled descent. 60s rest."),
                ExerciseTemplate(name: "Face Pulls", targetSets: 3, targetReps: "20", notes: "External rotation. Shoulder health and posture."),
                ExerciseTemplate(name: "Tricep Pushdown", targetSets: 3, targetReps: "12-15", notes: "Elbows locked at sides."),
                ExerciseTemplate(name: "Barbell or DB Curl", targetSets: 3, targetReps: "10-12", notes: "3-second negative on the way down."),
                ExerciseTemplate(name: "Ab Wheel Rollout", section: "Core", targetSets: 3, targetReps: "8-10", notes: "From knees. Brace hard."),
                ExerciseTemplate(name: "Side Plank", section: "Core", targetSets: 3, targetReps: "30 sec each", notes: "Hip abductor activation for knee stability.")
            ],
            dailyActions: dailyNonNegotiables
        ),
        WorkoutTemplate(
            cycleDay: 3,
            title: "Rest",
            subtitle: "Mobility and walking",
            kind: .rest,
            estimatedMinutes: nil,
            dailyActions: restDayActions + dailyNonNegotiables
        ),
        WorkoutTemplate(
            cycleDay: 4,
            title: "Lower B",
            subtitle: "Hinge focus",
            kind: .training,
            estimatedMinutes: 60,
            exercises: [
                ExerciseTemplate(name: "Deadlift", targetSets: 4, targetReps: "5", notes: "Heavy. 3 min rest."),
                ExerciseTemplate(name: "Romanian Deadlift", targetSets: 3, targetReps: "10-12", notes: "Hamstring stretch at bottom. 90s rest."),
                ExerciseTemplate(name: "Step-Ups", targetSets: 3, targetReps: "12 each leg", notes: "40-50cm box. 3-second lowering phase. Trains hiking descent."),
                ExerciseTemplate(name: "Single-Leg Glute Bridge", targetSets: 3, targetReps: "15 each leg", notes: "Glute activation reduces pes anserine stress."),
                ExerciseTemplate(name: "Leg Curl", targetSets: 3, targetReps: "12", notes: "Hamstring isolation. Controls knee on descent."),
                ExerciseTemplate(name: "Calf Raise Single-Leg", targetSets: 4, targetReps: "20", notes: "Slow lowering. Ankle stability for hiking."),
                ExerciseTemplate(name: "Tibialis Anterior Raise", targetSets: 3, targetReps: "20", notes: "Sit on bench edge, flex foot upward. Helps front ankle pain."),
                ExerciseTemplate(name: "Wall Sit at 45 degrees", section: "Knee Prehab", targetSets: 3, targetReps: "45 sec", notes: "VMO endurance without compressing bursa."),
                ExerciseTemplate(name: "Lateral Band Walk", section: "Knee Prehab", targetSets: 2, targetReps: "15 steps each way", notes: "Light band at ankles. Hip abductor endurance for long descents."),
                ExerciseTemplate(name: "Bird Dog", section: "Core", targetSets: 3, targetReps: "10 each side", notes: "Anti-rotation. Critical for trail stability."),
                ExerciseTemplate(name: "Hanging Knee Raise", section: "Core", targetSets: 3, targetReps: "12-15", notes: "Posterior pelvic tilt. Controlled.")
            ],
            dailyActions: dailyNonNegotiables
        ),
        WorkoutTemplate(
            cycleDay: 5,
            title: "Upper B",
            subtitle: "Pull primary",
            kind: .training,
            estimatedMinutes: 58,
            exercises: [
                ExerciseTemplate(name: "Weighted Pull-Ups or Lat Pulldown", targetSets: 4, targetReps: "6-8", notes: "Heavy. 3 min rest. Add weight when bodyweight pull-ups are easy."),
                ExerciseTemplate(name: "Barbell Overhead Press", targetSets: 4, targetReps: "6-8", notes: "Standing. Core braced throughout. 2 min rest."),
                ExerciseTemplate(name: "DB Single-Arm Row", targetSets: 3, targetReps: "10-12", notes: "Full range. 90s rest."),
                ExerciseTemplate(name: "Dips", targetSets: 3, targetReps: "10-12", notes: "Weighted if easy. Lean forward slightly for chest."),
                ExerciseTemplate(name: "Rear Delt Fly", targetSets: 3, targetReps: "15", notes: "Hinged over. Posture muscle for backpack load."),
                ExerciseTemplate(name: "Hammer Curl", targetSets: 3, targetReps: "12", notes: "Works brachialis. Elbow stability on poles."),
                ExerciseTemplate(name: "Overhead Tricep Extension", targetSets: 3, targetReps: "12", notes: "Long head stretch."),
                ExerciseTemplate(name: "DB Shrugs", targetSets: 3, targetReps: "15", notes: "Upper trap support for backpack load."),
                ExerciseTemplate(name: "Pallof Press", section: "Core", targetSets: 3, targetReps: "12 each side", notes: "Cable or band. Anti-rotation under lateral load."),
                ExerciseTemplate(name: "Russian Twist", section: "Core", targetSets: 3, targetReps: "20 total", notes: "Feet off floor. Slow rotation.")
            ],
            dailyActions: dailyNonNegotiables
        ),
        WorkoutTemplate(
            cycleDay: 6,
            title: "Rest",
            subtitle: "Mobility and walking",
            kind: .rest,
            estimatedMinutes: nil,
            dailyActions: restDayActions + dailyNonNegotiables
        )
    ])

    private static let dailyNonNegotiables = [
        DailyAction(title: "Supine hamstring stretch", detail: "2 x 60 sec each leg every morning."),
        DailyAction(title: "Hip flexor stretch", detail: "2 x 45 sec each side every morning."),
        DailyAction(title: "Calf and Achilles stretch", detail: "2 x 45 sec each leg every morning."),
        DailyAction(title: "Evening walk", detail: "15-20 min within 30 min of finishing dinner.")
    ]

    private static let restDayActions = [
        DailyAction(title: "90/90 hip mobility", detail: "Add this to the morning mobility block on rest days."),
        DailyAction(title: "Steps", detail: "Keep normal daily step count and aim for 8,000 steps."),
        DailyAction(title: "Cycle commute", detail: "Cycle to work if applicable.")
    ]
}
