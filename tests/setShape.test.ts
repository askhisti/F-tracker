import { describe, it, expect } from 'vitest'
import { requiredFields, isSetComplete, formatLastTime } from '../src/engines/setShape'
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

describe('formatLastTime', () => {
  it('returns nothing when there is no history at all', () => {
    expect(formatLastTime(null, 'repsWeight')).toBeNull()
  })

  it('formats a repsWeight set as "N kg × reps"', () => {
    expect(formatLastTime({ weight: 100, reps: 5, durationSeconds: null }, 'repsWeight'))
      .toBe('Last time 100 kg × 5')
  })

  it('formats a repsOnly set with added load the same way as repsWeight', () => {
    expect(formatLastTime({ weight: 20, reps: 8, durationSeconds: null }, 'repsOnly'))
      .toBe('Last time 20 kg × 8')
  })

  it('formats a bodyweight repsOnly set (no weight) as reps alone', () => {
    expect(formatLastTime({ weight: null, reps: 8, durationSeconds: null }, 'repsOnly'))
      .toBe('Last time 8 reps')
  })

  it('formats a time set as seconds alone', () => {
    expect(formatLastTime({ weight: null, reps: null, durationSeconds: 60 }, 'time'))
      .toBe('Last time 60s')
  })

  it('formats a timeWeight set as weight and duration together', () => {
    expect(formatLastTime({ weight: 32, reps: null, durationSeconds: 45 }, 'timeWeight'))
      .toBe('Last time 32 kg for 45s')
  })

  it('returns nothing when the required field for this exercise\'s tracks is missing (partial/corrupt history)', () => {
    expect(formatLastTime({ weight: null, reps: 5, durationSeconds: null }, 'repsWeight')).toBeNull()
    expect(formatLastTime({ weight: 20, reps: null, durationSeconds: null }, 'repsOnly')).toBeNull()
    expect(formatLastTime({ weight: null, reps: null, durationSeconds: null }, 'time')).toBeNull()
    expect(formatLastTime({ weight: null, reps: null, durationSeconds: 45 }, 'timeWeight')).toBeNull()
  })
})
