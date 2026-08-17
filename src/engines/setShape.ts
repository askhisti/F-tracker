import type { SetLog, Tracks } from '../types'

export type FieldRule = 'required' | 'optional' | 'hidden'

export interface FieldRules {
  weight: FieldRule
  reps: FieldRule
  duration: FieldRule
}

const RULES: Record<Tracks, FieldRules> = {
  repsWeight: { weight: 'required', reps: 'required', duration: 'hidden' },
  repsOnly:   { weight: 'optional', reps: 'required', duration: 'hidden' },
  time:       { weight: 'hidden',   reps: 'hidden',   duration: 'required' },
  timeWeight: { weight: 'required', reps: 'hidden',   duration: 'required' },
}

export function requiredFields(tracks: Tracks): FieldRules {
  return RULES[tracks]
}

const present = (v: number | null): boolean => v !== null && v > 0

export function isSetComplete(set: SetLog, tracks: Tracks): boolean {
  const r = RULES[tracks]
  if (r.weight === 'required' && !present(set.weight)) return false
  if (r.reps === 'required' && !present(set.reps)) return false
  if (r.duration === 'required' && !present(set.durationSeconds)) return false
  return true
}

export type LastTimeValues = Pick<SetLog, 'weight' | 'reps' | 'durationSeconds'>

/**
 * The "last time" reference text (spec §5.1) for one row, e.g.
 * "Last time 100 kg × 5" — or `null` when there is no history to show
 * (absence, never a placeholder; see `WorkoutScreen`'s own render, which
 * shows nothing at all in that case) or when the field this exercise's
 * `tracks` actually requires is missing from the historical set (a
 * defensive case: only genuinely-completed sets ever reach here via
 * `lastSessionFor`, but a set can only be marked complete for the tracks
 * shape it was logged under, not the one being displayed now, so this
 * never trusts partial data blindly).
 *
 * Mirrors `RULES` field-by-field rather than reusing `isSetComplete` — that
 * function answers "can the Complete button be enabled", a strictly boolean
 * question; this one also decides HOW to word the sentence per tracks (e.g.
 * repsOnly's optional weight changes the phrasing, not just its validity).
 */
export function formatLastTime(last: LastTimeValues | null, tracks: Tracks): string | null {
  if (!last) return null

  switch (tracks) {
    case 'repsWeight':
      if (!present(last.weight) || !present(last.reps)) return null
      return `Last time ${last.weight} kg × ${last.reps}`
    case 'repsOnly':
      if (!present(last.reps)) return null
      return present(last.weight)
        ? `Last time ${last.weight} kg × ${last.reps}`
        : `Last time ${last.reps} reps`
    case 'time':
      if (!present(last.durationSeconds)) return null
      return `Last time ${last.durationSeconds}s`
    case 'timeWeight':
      if (!present(last.weight) || !present(last.durationSeconds)) return null
      return `Last time ${last.weight} kg for ${last.durationSeconds}s`
    default: {
      // Exhaustiveness guard: every Tracks variant is handled above, so
      // this is unreachable at the type level — but keeps the switch
      // honest if a fifth Tracks value is ever added without updating
      // this function.
      const _exhaustive: never = tracks
      return _exhaustive
    }
  }
}
