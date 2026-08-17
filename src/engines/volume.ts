import type { SetLog, Tracks } from '../types'

/**
 * A set "counts" toward a session's numbers only if it actually happened
 * (`completed`), still exists (`!deleted`), and was not a warm-up. Exported
 * so `lastSessionFor` (src/db/repo.ts) can reuse this exact predicate rather
 * than writing a fourth variant — see `heaviestWeightByExercise`'s own doc
 * comment for the disagreement three earlier ad-hoc copies of this filter
 * already caused between screens.
 */
export const counts = (set: SetLog): boolean =>
  set.completed && !set.deleted && set.kind !== 'warmup'

const isTimed = (tracks: Tracks): boolean =>
  tracks === 'time' || tracks === 'timeWeight'

/**
 * A weight / rep / duration value is usable only if it is a finite positive
 * number. Guards NaN and Infinity as well as null and non-positives —
 * `NaN <= 0` is false, so a bare `<= 0` check does not catch it, and a single
 * NaN set would otherwise poison every total it is summed into.
 */
const usable = (v: number | null): v is number =>
  v !== null && Number.isFinite(v) && v > 0

/**
 * Epley estimated one-rep max. Returns null wherever the concept does not
 * apply: timed exercises (a 45s carry has no rep count), unloaded bodyweight
 * sets, warm-ups, and incomplete sets.
 */
export function estimated1RM(set: SetLog, tracks: Tracks): number | null {
  if (!counts(set)) return null
  if (isTimed(tracks)) return null
  const { weight, reps } = set
  if (!usable(weight) || !usable(reps)) return null
  return weight * (1 + reps / 30)
}

/** Kilogram volume. Timed work contributes zero — it is measured in seconds. */
export function setVolumeKg(set: SetLog, tracks: Tracks): number {
  if (!counts(set)) return 0
  if (isTimed(tracks)) return 0
  const { weight, reps } = set
  if (!usable(weight) || !usable(reps)) return 0
  return weight * reps
}

/** Total timed work in a session, in seconds. Never mixed with kilograms. */
export function sessionDurationSeconds(
  sets: SetLog[],
  tracksFor: (exerciseId: string) => Tracks,
): number {
  return sets.reduce((total, set) => {
    if (!counts(set)) return total
    if (!isTimed(tracksFor(set.exerciseId))) return total
    const d = set.durationSeconds
    return total + (usable(d) ? d : 0)
  }, 0)
}
