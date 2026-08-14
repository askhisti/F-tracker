export type Tracks = 'repsWeight' | 'repsOnly' | 'time' | 'timeWeight'

export type MuscleGroup =
  | 'chest' | 'back' | 'legs' | 'shoulders' | 'arms' | 'core' | 'fullBody'

export const MUSCLE_GROUPS: readonly MuscleGroup[] =
  ['chest', 'back', 'legs', 'shoulders', 'arms', 'core', 'fullBody'] as const

// Spec §5 lists six values (barbell, dumbbell, machine, cable, bodyweight,
// kettlebell). `band` is a deliberate seventh, added for Plan 2b Task 3: the
// user's own programme includes three band movements (Terminal Knee
// Extension, Clamshells with Band, Lateral Band Walk) that the six-value
// list cannot file correctly — `bodyweight` would hide that they need a
// band, `machine` would be absurd. See task-3-report.md for the ruling.
export type Equipment =
  | 'barbell' | 'dumbbell' | 'machine' | 'cable' | 'bodyweight' | 'kettlebell' | 'band'

export const EQUIPMENT: readonly Equipment[] =
  ['barbell', 'dumbbell', 'machine', 'cable', 'bodyweight', 'kettlebell', 'band'] as const

export interface Exercise {
  id: string
  name: string
  muscleGroup: MuscleGroup
  primaryMuscles: string[]
  secondaryMuscles: string[]
  tracks: Tracks
  equipment: Equipment
}

export interface SystemColumns {
  id: string
  updatedAt: number
  deleted: boolean
}

export type WorkoutStatus = 'active' | 'completed' | 'abandoned'

export interface Workout extends SystemColumns {
  name: string
  startedAt: number
  endedAt: number | null
  status: WorkoutStatus
  notes: string
  /** The routine this workout was started from, if any. Unindexed, so no
   *  schema version bump: existing rows are `undefined`, read as null. */
  routineId?: string | null
}

export type SetKind = 'warmup' | 'working' | 'dropset' | 'failure'

export interface SetLog extends SystemColumns {
  workoutId: string
  exerciseId: string
  exerciseOrder: number
  setIndex: number
  kind: SetKind
  weight: number | null
  reps: number | null
  durationSeconds: number | null
  completed: boolean
  completedAt: number | null
  notes: string
}

export type NewSet = Omit<SetLog, keyof SystemColumns | 'completedAt'> &
  Partial<Pick<SetLog, 'completedAt'>>

export const SETTINGS_ID = 'app'

export interface AppSettings extends SystemColumns {
  seededAt: number | null        // epoch ms; null = programme never seeded
  cycleStartDate: string | null  // 'YYYY-MM-DD', local date; null = cycle not anchored
  barWeightKg: number            // the bar the user actually owns; plate maths subtracts it
  availablePlates: number[]      // kg per plate, descending; what they can actually load
  defaultRestSeconds: number     // rest timer default when a routine gives no override
}

export interface RepTarget {
  text: string                    // verbatim source string, always
  low: number | null
  high: number | null
  unit: 'reps' | 'seconds' | null
  perSide: boolean
}

export type RoutineKind = 'training' | 'rest'

export interface Routine extends SystemColumns {
  name: string
  subtitle: string | null
  kind: RoutineKind
  estimatedMinutes: number | null
  cycleDay: number | null         // 1-based; null = standalone, outside the rotation
  sortOrder: number
}

export interface RoutineExercise extends SystemColumns {
  routineId: string
  exerciseId: string
  sortOrder: number
  targetSets: number
  repTarget: RepTarget            // stored nested; Dexie structured-clones it
  section: string | null          // e.g. 'Knee Prehab', 'Core'; null = ungrouped
  note: string                    // '' when absent, matching Workout.notes / SetLog.notes
}

export type DailyActionScope = 'daily' | 'restDay'

export interface DailyAction extends SystemColumns {
  title: string
  detail: string
  scope: DailyActionScope
  sortOrder: number
}

export interface DailyActionLog extends SystemColumns {
  actionId: string
  date: string                    // 'YYYY-MM-DD' local
  done: boolean
}

