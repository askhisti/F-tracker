/**
 * The user's real authored 6-day hiking-prep training programme, transcribed
 * verbatim from `legacy-ios/WorkoutPlan.swift` (`WorkoutPlan.defaultPlan`).
 *
 * Every `name`, `subtitle`, `section`, `targetReps` and `notes` string below
 * must be byte-identical to that file — see `tests/seed.test.ts`, which
 * spot-checks several of these against the source read at test time. This
 * module holds only the transcribed data; `src/db/seed.ts` resolves exercise
 * names to catalog ids, parses rep targets, and inserts everything.
 *
 * `name` is not unique across routines — both rest days are named "Rest"
 * (WorkoutPlan.swift L60, L109) — so callers must key on `cycleDay`.
 */
import type { RoutineKind } from '../types'

export interface ProgrammeExercise {
  /** Exact name as authored in `ExerciseTemplate(name: ...)`. */
  name: string
  targetSets: number
  /** Verbatim `targetReps` string; parsed by `parseRepTarget()` in seed.ts. */
  targetReps: string
  /** Verbatim `section` string, or `null` where the source omits it. */
  section: string | null
  /** Verbatim `notes` string. */
  notes: string
}

export interface ProgrammeRoutine {
  cycleDay: number
  name: string
  subtitle: string
  kind: RoutineKind
  estimatedMinutes: number | null
  exercises: ProgrammeExercise[]
}

export interface ProgrammeAction {
  title: string
  detail: string
}

// WorkoutPlan.swift L18-115 (WorkoutPlan.defaultPlan.templates).
export const DEFAULT_ROUTINES: ProgrammeRoutine[] = [
  // L19-37
  {
    cycleDay: 1,
    name: 'Lower A',
    subtitle: 'Squat focus',
    kind: 'training',
    estimatedMinutes: 55,
    exercises: [
      { name: 'Back Squat', targetSets: 4, targetReps: '6-8', section: null, notes: 'Heavy. Full depth. 3 min rest.' },
      { name: 'Bulgarian Split Squat', targetSets: 3, targetReps: '10 each leg', section: null, notes: '90s rest. Most hiking-specific exercise.' },
      { name: 'Leg Press', targetSets: 3, targetReps: '12', section: null, notes: 'Feet shoulder-width. Controlled descent.' },
      { name: 'Walking Lunge', targetSets: 3, targetReps: '12 each leg', section: null, notes: 'Weighted dumbbells. No knee caving.' },
      { name: 'Eccentric Step-Down', targetSets: 3, targetReps: '12 each leg', section: 'Knee Prehab', notes: 'Stand on step, lower slowly 4 seconds on right leg only. Key for descent.' },
      { name: 'Terminal Knee Extension', targetSets: 3, targetReps: '20 each leg', section: 'Knee Prehab', notes: 'Band behind knee. VMO isolation.' },
      { name: 'Clamshells with Band', targetSets: 3, targetReps: '20 each side', section: 'Knee Prehab', notes: 'Hip abductors. Reduces medial knee load.' },
      { name: 'Dead Bug', targetSets: 3, targetReps: '10 each side', section: 'Core', notes: 'Lower back glued to floor throughout.' },
      { name: 'Plank', targetSets: 3, targetReps: '45 sec', section: 'Core', notes: 'Squeeze glutes. No hip sag.' },
    ],
  },
  // L38-57
  {
    cycleDay: 2,
    name: 'Upper A',
    subtitle: 'Push primary',
    kind: 'training',
    estimatedMinutes: 58,
    exercises: [
      { name: 'Barbell Bench Press', targetSets: 4, targetReps: '5-6', section: null, notes: 'Heavy. 3 min rest.' },
      { name: 'Barbell Bent-Over Row', targetSets: 4, targetReps: '8-10', section: null, notes: 'Same weight session as bench. 2 min rest.' },
      { name: 'Incline DB Press', targetSets: 3, targetReps: '10-12', section: null, notes: '30 degree incline. 90s rest.' },
      { name: 'Seated Cable Row', targetSets: 3, targetReps: '12', section: null, notes: 'Full stretch each rep. 60s rest.' },
      { name: 'DB Lateral Raise', targetSets: 3, targetReps: '15', section: null, notes: 'Controlled descent. 60s rest.' },
      { name: 'Face Pulls', targetSets: 3, targetReps: '20', section: null, notes: 'External rotation. Shoulder health and posture.' },
      { name: 'Tricep Pushdown', targetSets: 3, targetReps: '12-15', section: null, notes: 'Elbows locked at sides.' },
      { name: 'Barbell or DB Curl', targetSets: 3, targetReps: '10-12', section: null, notes: '3-second negative on the way down.' },
      { name: 'Ab Wheel Rollout', targetSets: 3, targetReps: '8-10', section: 'Core', notes: 'From knees. Brace hard.' },
      { name: 'Side Plank', targetSets: 3, targetReps: '30 sec each', section: 'Core', notes: 'Hip abductor activation for knee stability.' },
    ],
  },
  // L58-65
  {
    cycleDay: 3,
    name: 'Rest',
    subtitle: 'Mobility and walking',
    kind: 'rest',
    estimatedMinutes: null,
    exercises: [],
  },
  // L66-86
  {
    cycleDay: 4,
    name: 'Lower B',
    subtitle: 'Hinge focus',
    kind: 'training',
    estimatedMinutes: 60,
    exercises: [
      { name: 'Deadlift', targetSets: 4, targetReps: '5', section: null, notes: 'Heavy. 3 min rest.' },
      { name: 'Romanian Deadlift', targetSets: 3, targetReps: '10-12', section: null, notes: 'Hamstring stretch at bottom. 90s rest.' },
      { name: 'Step-Ups', targetSets: 3, targetReps: '12 each leg', section: null, notes: '40-50cm box. 3-second lowering phase. Trains hiking descent.' },
      { name: 'Single-Leg Glute Bridge', targetSets: 3, targetReps: '15 each leg', section: null, notes: 'Glute activation reduces pes anserine stress.' },
      { name: 'Leg Curl', targetSets: 3, targetReps: '12', section: null, notes: 'Hamstring isolation. Controls knee on descent.' },
      { name: 'Calf Raise Single-Leg', targetSets: 4, targetReps: '20', section: null, notes: 'Slow lowering. Ankle stability for hiking.' },
      { name: 'Tibialis Anterior Raise', targetSets: 3, targetReps: '20', section: null, notes: 'Sit on bench edge, flex foot upward. Helps front ankle pain.' },
      { name: 'Wall Sit at 45 degrees', targetSets: 3, targetReps: '45 sec', section: 'Knee Prehab', notes: 'VMO endurance without compressing bursa.' },
      { name: 'Lateral Band Walk', targetSets: 2, targetReps: '15 steps each way', section: 'Knee Prehab', notes: 'Light band at ankles. Hip abductor endurance for long descents.' },
      { name: 'Bird Dog', targetSets: 3, targetReps: '10 each side', section: 'Core', notes: 'Anti-rotation. Critical for trail stability.' },
      { name: 'Hanging Knee Raise', targetSets: 3, targetReps: '12-15', section: 'Core', notes: 'Posterior pelvic tilt. Controlled.' },
    ],
  },
  // L87-106
  {
    cycleDay: 5,
    name: 'Upper B',
    subtitle: 'Pull primary',
    kind: 'training',
    estimatedMinutes: 58,
    exercises: [
      { name: 'Weighted Pull-Ups or Lat Pulldown', targetSets: 4, targetReps: '6-8', section: null, notes: 'Heavy. 3 min rest. Add weight when bodyweight pull-ups are easy.' },
      { name: 'Barbell Overhead Press', targetSets: 4, targetReps: '6-8', section: null, notes: 'Standing. Core braced throughout. 2 min rest.' },
      { name: 'DB Single-Arm Row', targetSets: 3, targetReps: '10-12', section: null, notes: 'Full range. 90s rest.' },
      { name: 'Dips', targetSets: 3, targetReps: '10-12', section: null, notes: 'Weighted if easy. Lean forward slightly for chest.' },
      { name: 'Rear Delt Fly', targetSets: 3, targetReps: '15', section: null, notes: 'Hinged over. Posture muscle for backpack load.' },
      { name: 'Hammer Curl', targetSets: 3, targetReps: '12', section: null, notes: 'Works brachialis. Elbow stability on poles.' },
      { name: 'Overhead Tricep Extension', targetSets: 3, targetReps: '12', section: null, notes: 'Long head stretch.' },
      { name: 'DB Shrugs', targetSets: 3, targetReps: '15', section: null, notes: 'Upper trap support for backpack load.' },
      { name: 'Pallof Press', targetSets: 3, targetReps: '12 each side', section: 'Core', notes: 'Cable or band. Anti-rotation under lateral load.' },
      { name: 'Russian Twist', targetSets: 3, targetReps: '20 total', section: 'Core', notes: 'Feet off floor. Slow rotation.' },
    ],
  },
  // L107-114
  {
    cycleDay: 6,
    name: 'Rest',
    subtitle: 'Mobility and walking',
    kind: 'rest',
    estimatedMinutes: null,
    exercises: [],
  },
]

// WorkoutPlan.swift L117-122 (dailyNonNegotiables) — scope: 'daily'.
export const DAILY_ACTIONS: ProgrammeAction[] = [
  { title: 'Supine hamstring stretch', detail: '2 x 60 sec each leg every morning.' },
  { title: 'Hip flexor stretch', detail: '2 x 45 sec each side every morning.' },
  { title: 'Calf and Achilles stretch', detail: '2 x 45 sec each leg every morning.' },
  { title: 'Evening walk', detail: '15-20 min within 30 min of finishing dinner.' },
]

// WorkoutPlan.swift L124-128 (restDayActions) — scope: 'restDay'.
export const REST_DAY_ACTIONS: ProgrammeAction[] = [
  { title: '90/90 hip mobility', detail: 'Add this to the morning mobility block on rest days.' },
  { title: 'Steps', detail: 'Keep normal daily step count and aim for 8,000 steps.' },
  { title: 'Cycle commute', detail: 'Cycle to work if applicable.' },
]
