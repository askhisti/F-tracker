export type Tracks = 'repsWeight' | 'repsOnly' | 'time' | 'timeWeight'

export type MuscleGroup =
  | 'chest' | 'back' | 'legs' | 'shoulders' | 'arms' | 'core' | 'fullBody'

export const MUSCLE_GROUPS: readonly MuscleGroup[] =
  ['chest', 'back', 'legs', 'shoulders', 'arms', 'core', 'fullBody'] as const

export interface Exercise {
  id: string
  name: string
  muscleGroup: MuscleGroup
  primaryMuscles: string[]
  secondaryMuscles: string[]
  tracks: Tracks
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

