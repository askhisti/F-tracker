import { describe, it, expect } from 'vitest'
import exercises from '../src/data/exercises.json'
import { MUSCLE_GROUPS, type Exercise, type Tracks } from '../src/types'
import { TIME_WEIGHT_OVERRIDES } from '../src/data/timeWeightOverrides'

const all = exercises as Exercise[]
const TRACKS: Tracks[] = ['repsWeight', 'repsOnly', 'time', 'timeWeight']

describe('exercise catalog', () => {
  it('has exactly 118 entries', () => {
    expect(all).toHaveLength(118)
  })

  it('has 118 distinct ids', () => {
    expect(new Set(all.map((e) => e.id)).size).toBe(118)
  })

  it('has 118 distinct names', () => {
    expect(new Set(all.map((e) => e.name)).size).toBe(118)
  })

  it('gives every exercise a valid muscle group', () => {
    const bad = all.filter((e) => !MUSCLE_GROUPS.includes(e.muscleGroup))
    expect(bad.map((e) => e.name)).toEqual([])
  })

  it('gives every exercise at least one primary muscle', () => {
    const bad = all.filter((e) => e.primaryMuscles.length === 0)
    expect(bad.map((e) => e.name)).toEqual([])
  })

  it('gives every exercise a valid tracks value', () => {
    const bad = all.filter((e) => !TRACKS.includes(e.tracks))
    expect(bad.map((e) => e.name)).toEqual([])
  })

  it('produces url-safe ids', () => {
    const bad = all.filter((e) => !/^[a-z0-9]+(-[a-z0-9]+)*$/.test(e.id))
    expect(bad.map((e) => e.id)).toEqual([])
  })

  it('classifies 27 exercises as time-based', () => {
    const timed = all.filter((e) => e.tracks === 'time' || e.tracks === 'timeWeight')
    expect(timed).toHaveLength(27)
  })

  it('applies every timeWeight override, and only to timed exercises', () => {
    const applied = all.filter((e) => e.tracks === 'timeWeight').map((e) => e.name).sort()
    expect(applied).toEqual([...TIME_WEIGHT_OVERRIDES].sort())
  })

  it('never marks a repsWeight exercise as timed', () => {
    const bench = all.find((e) => e.name === 'Barbell Bench Press')
    expect(bench?.tracks).toBe('repsWeight')
  })

  it('marks an unloaded hold as time, not repsOnly', () => {
    const plank = all.find((e) => e.name === 'Forearm Plank')
    expect(plank?.tracks).toBe('time')
  })

  it('marks a loaded carry as timeWeight', () => {
    const walk = all.find((e) => e.name === "Farmer's Walk")
    expect(walk?.tracks).toBe('timeWeight')
  })

  it('marks a bodyweight press as repsOnly', () => {
    const pushup = all.find((e) => e.name === 'Diamond Push-Up')
    expect(pushup?.tracks).toBe('repsOnly')
  })
})
