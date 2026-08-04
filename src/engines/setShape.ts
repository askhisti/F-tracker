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
