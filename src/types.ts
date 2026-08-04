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
