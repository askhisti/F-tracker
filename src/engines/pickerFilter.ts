import type { Equipment, Exercise, MuscleGroup } from '../types'
import { MUSCLE_GROUPS } from '../types'
import { nameMatchesQuery } from '../lib/exercises'

/**
 * Search AND group AND equipment, all optional. Pure: no DOM, no storage.
 *
 * The query is matched against `all`, the list actually passed in — NOT
 * against the full catalog. An earlier version delegated to
 * `searchExercises`, which closes over the module-level `ALL_EXERCISES`, so
 * passing any other list together with a non-empty query silently returned
 * rows from the full catalog instead of honouring `all`. Matching in-module
 * against `all` here is what makes the `all` parameter mean what its
 * signature claims.
 */
export function filterExercises(
  all: readonly Exercise[], query: string, group: MuscleGroup | null,
  equipment: Equipment | null = null,
): Exercise[] {
  const q = query.trim()
  const base = q === '' ? [...all] : all.filter((e) => nameMatchesQuery(e.name, q))
  const byGroup = group === null ? base : base.filter((e) => e.muscleGroup === group)
  return equipment === null ? byGroup : byGroup.filter((e) => e.equipment === equipment)
}

export interface MuscleGroupSection { group: MuscleGroup; exercises: Exercise[] }

/** Grouped in MUSCLE_GROUPS order — a stable reading order, not result order.
 *  Empty groups are dropped so the list has no bare headings. */
export function groupByMuscleGroup(list: readonly Exercise[]): MuscleGroupSection[] {
  return MUSCLE_GROUPS
    .map((group) => ({ group, exercises: list.filter((e) => e.muscleGroup === group) }))
    .filter((s) => s.exercises.length > 0)
}
