import type { SetLog, Tracks } from '../types'

const counts = (set: SetLog): boolean =>
  set.completed && !set.deleted && set.kind !== 'warmup'

const isTimed = (tracks: Tracks): boolean =>
  tracks === 'time' || tracks === 'timeWeight'

/**
 * Epley estimated one-rep max. Returns null wherever the concept does not
 * apply: timed exercises (a 45s carry has no rep count), unloaded bodyweight
 * sets, warm-ups, and incomplete sets.
 */
export function estimated1RM(set: SetLog, tracks: Tracks): number | null {
  if (!counts(set)) return null
  if (isTimed(tracks)) return null
  if (set.weight === null || set.weight <= 0) return null
  if (set.reps === null || set.reps <= 0) return null
  return set.weight * (1 + set.reps / 30)
}

/** Kilogram volume. Timed work contributes zero — it is measured in seconds. */
export function setVolumeKg(set: SetLog, tracks: Tracks): number {
  if (!counts(set)) return 0
  if (isTimed(tracks)) return 0
  if (set.weight === null || set.reps === null) return 0
  return set.weight * set.reps
}

/** Total timed work in a session, in seconds. Never mixed with kilograms. */
export function sessionDurationSeconds(
  sets: SetLog[],
  tracksFor: (exerciseId: string) => Tracks,
): number {
  return sets.reduce((total, set) => {
    if (!counts(set)) return total
    if (!isTimed(tracksFor(set.exerciseId))) return total
    return total + (set.durationSeconds ?? 0)
  }, 0)
}
