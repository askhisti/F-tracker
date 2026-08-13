import type { Exercise, MuscleGroup } from '../types'
import { MUSCLE_GROUPS } from '../types'
import { searchExercises } from '../lib/exercises'

/** Search AND group, both optional. Pure: no DOM, no storage. */
export function filterExercises(
  all: readonly Exercise[], query: string, group: MuscleGroup | null,
): Exercise[] {
  const q = query.trim()
  const base = q === '' ? [...all] : searchExercises(q)
  return group === null ? base : base.filter((e) => e.muscleGroup === group)
}

export interface MuscleGroupSection { group: MuscleGroup; exercises: Exercise[] }

/** Grouped in MUSCLE_GROUPS order — a stable reading order, not result order.
 *  Empty groups are dropped so the list has no bare headings. */
export function groupByMuscleGroup(list: readonly Exercise[]): MuscleGroupSection[] {
  return MUSCLE_GROUPS
    .map((group) => ({ group, exercises: list.filter((e) => e.muscleGroup === group) }))
    .filter((s) => s.exercises.length > 0)
}
