import { describe, it, expect } from 'vitest'
import { estimated1RM, setVolumeKg, sessionDurationSeconds } from '../src/engines/volume'
import type { SetLog, Tracks } from '../src/types'

const s = (p: Partial<SetLog>): SetLog => ({
  id: 'x', updatedAt: 1, deleted: false,
  workoutId: 'w', exerciseId: 'e', exerciseOrder: 0, setIndex: 0,
  kind: 'working', weight: null, reps: null, durationSeconds: null,
  completed: true, completedAt: 1, notes: '', ...p,
})

describe('estimated1RM (Epley)', () => {
  it('computes 100kg x 10 as 133.33', () => {
    expect(estimated1RM(s({ weight: 100, reps: 10 }), 'repsWeight')).toBeCloseTo(133.333, 3)
  })

  it('returns the weight itself for a single', () => {
    expect(estimated1RM(s({ weight: 100, reps: 1 }), 'repsWeight')).toBeCloseTo(103.333, 3)
  })

  it('returns null for a time-based set', () => {
    expect(estimated1RM(s({ durationSeconds: 60 }), 'time')).toBeNull()
  })

  it('returns null for a weighted carry — duration is not a rep', () => {
    expect(estimated1RM(s({ durationSeconds: 45, weight: 32 }), 'timeWeight')).toBeNull()
  })

  it('returns null for an unloaded bodyweight set', () => {
    expect(estimated1RM(s({ reps: 12 }), 'repsOnly')).toBeNull()
  })

  it('computes for a loaded bodyweight set', () => {
    expect(estimated1RM(s({ reps: 5, weight: 20 }), 'repsOnly')).toBeCloseTo(23.333, 3)
  })

  it('returns null for an incomplete set', () => {
    expect(estimated1RM(s({ weight: 100, reps: 10, completed: false }), 'repsWeight')).toBeNull()
  })

  it('excludes warm-ups', () => {
    expect(estimated1RM(s({ weight: 100, reps: 10, kind: 'warmup' }), 'repsWeight')).toBeNull()
  })
})

describe('setVolumeKg', () => {
  it('is weight times reps', () => {
    expect(setVolumeKg(s({ weight: 80, reps: 8 }), 'repsWeight')).toBe(640)
  })

  it('is zero for a time-based set — duration is never kilograms', () => {
    expect(setVolumeKg(s({ durationSeconds: 60 }), 'time')).toBe(0)
  })

  it('is zero for a weighted carry', () => {
    expect(setVolumeKg(s({ durationSeconds: 45, weight: 32 }), 'timeWeight')).toBe(0)
  })

  it('is zero for an unloaded bodyweight set', () => {
    expect(setVolumeKg(s({ reps: 12 }), 'repsOnly')).toBe(0)
  })

  it('counts added load on a bodyweight set', () => {
    expect(setVolumeKg(s({ reps: 5, weight: 20 }), 'repsOnly')).toBe(100)
  })

  it('excludes warm-ups', () => {
    expect(setVolumeKg(s({ weight: 80, reps: 8, kind: 'warmup' }), 'repsWeight')).toBe(0)
  })

  it('excludes incomplete sets', () => {
    expect(setVolumeKg(s({ weight: 80, reps: 8, completed: false }), 'repsWeight')).toBe(0)
  })
})

describe('sessionDurationSeconds', () => {
  it('sums only time-based sets', () => {
    const tracksFor = (id: string): Tracks => (id === 'plank' ? 'time' : 'repsWeight')
    const sets = [
      s({ exerciseId: 'plank', durationSeconds: 60 }),
      s({ exerciseId: 'plank', durationSeconds: 45 }),
      s({ exerciseId: 'bench', weight: 80, reps: 8 }),
    ]
    expect(sessionDurationSeconds(sets, tracksFor)).toBe(105)
  })
})
