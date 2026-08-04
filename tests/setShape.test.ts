import { describe, it, expect } from 'vitest'
import { requiredFields, isSetComplete } from '../src/engines/setShape'
import type { SetLog } from '../src/types'

const base: SetLog = {
  id: 'x', updatedAt: 1, deleted: false,
  workoutId: 'w', exerciseId: 'e', exerciseOrder: 0, setIndex: 0,
  kind: 'working', weight: null, reps: null, durationSeconds: null,
  completed: false, completedAt: null, notes: '',
}

describe('requiredFields', () => {
  it('repsWeight needs both weight and reps', () => {
    expect(requiredFields('repsWeight')).toEqual({
      weight: 'required', reps: 'required', duration: 'hidden',
    })
  })

  it('repsOnly needs reps and allows optional weight', () => {
    expect(requiredFields('repsOnly')).toEqual({
      weight: 'optional', reps: 'required', duration: 'hidden',
    })
  })

  it('time needs duration only', () => {
    expect(requiredFields('time')).toEqual({
      weight: 'hidden', reps: 'hidden', duration: 'required',
    })
  })

  it('timeWeight needs duration and weight', () => {
    expect(requiredFields('timeWeight')).toEqual({
      weight: 'required', reps: 'hidden', duration: 'required',
    })
  })
})

describe('isSetComplete', () => {
  it('accepts a filled repsWeight set', () => {
    expect(isSetComplete({ ...base, weight: 80, reps: 8 }, 'repsWeight')).toBe(true)
  })

  it('rejects a repsWeight set missing weight', () => {
    expect(isSetComplete({ ...base, reps: 8 }, 'repsWeight')).toBe(false)
  })

  it('accepts a bodyweight set with reps and no weight', () => {
    expect(isSetComplete({ ...base, reps: 12, weight: null }, 'repsOnly')).toBe(true)
  })

  it('accepts a bodyweight set with added load', () => {
    expect(isSetComplete({ ...base, reps: 5, weight: 20 }, 'repsOnly')).toBe(true)
  })

  it('rejects a repsOnly set with no reps', () => {
    expect(isSetComplete({ ...base, weight: 20 }, 'repsOnly')).toBe(false)
  })

  it('accepts a plank with duration only', () => {
    expect(isSetComplete({ ...base, durationSeconds: 60 }, 'time')).toBe(true)
  })

  it('rejects a plank with zero duration', () => {
    expect(isSetComplete({ ...base, durationSeconds: 0 }, 'time')).toBe(false)
  })

  it("rejects a farmer's walk missing weight", () => {
    expect(isSetComplete({ ...base, durationSeconds: 45 }, 'timeWeight')).toBe(false)
  })

  it("accepts a farmer's walk with both", () => {
    expect(isSetComplete({ ...base, durationSeconds: 45, weight: 32 }, 'timeWeight')).toBe(true)
  })
})
