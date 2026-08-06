import { describe, it, expect } from 'vitest'
import exercises from '../src/data/exercises.json'
import { MUSCLE_GROUPS, type Exercise, type Tracks } from '../src/types'
import { CUSTOM_EXERCISES, TRACKS_OVERRIDES } from '../src/data/customCatalog'
import { ALL_EXERCISES, exerciseById, tracksFor } from '../src/lib/exercises'
import { NEW_EXERCISE, ROUTINE_EXERCISE_MAP } from '../src/data/routineExerciseMap'

const base = exercises as Exercise[]
const baseById = new Map(base.map((e) => [e.id, e]))
const TRACKS: Tracks[] = ['repsWeight', 'repsOnly', 'time', 'timeWeight']

const baseIds = new Set(base.map((e) => e.id))
const baseNames = new Set(base.map((e) => e.name))

// Derived, not hardcoded — a muscle name invented in customCatalog.ts that
// isn't already used somewhere in the generated catalog must fail this test.
const allowedMuscles = new Set<string>()
for (const e of base) {
  for (const m of e.primaryMuscles) allowedMuscles.add(m)
  for (const m of e.secondaryMuscles) allowedMuscles.add(m)
}

describe('CUSTOM_EXERCISES', () => {
  it('has exactly 12 entries', () => {
    expect(CUSTOM_EXERCISES).toHaveLength(12)
  })

  it('has ids unique among themselves and absent from the base 118', () => {
    const ids = CUSTOM_EXERCISES.map((e) => e.id)
    expect(new Set(ids).size).toBe(ids.length)
    const collisions = ids.filter((id) => baseIds.has(id))
    expect(collisions).toEqual([])
  })

  it('has names unique among themselves and absent from the base 118', () => {
    const names = CUSTOM_EXERCISES.map((e) => e.name)
    expect(new Set(names).size).toBe(names.length)
    const collisions = names.filter((name) => baseNames.has(name))
    expect(collisions).toEqual([])
  })

  it('gives every entry a valid muscleGroup', () => {
    const bad = CUSTOM_EXERCISES.filter((e) => !MUSCLE_GROUPS.includes(e.muscleGroup))
    expect(bad.map((e) => e.name)).toEqual([])
  })

  it('gives every entry at least one primary muscle', () => {
    const bad = CUSTOM_EXERCISES.filter((e) => e.primaryMuscles.length === 0)
    expect(bad.map((e) => e.name)).toEqual([])
  })

  it('gives every entry a valid tracks value', () => {
    const bad = CUSTOM_EXERCISES.filter((e) => !TRACKS.includes(e.tracks))
    expect(bad.map((e) => e.name)).toEqual([])
  })

  it('uses only muscle names already present in the base catalog', () => {
    const bad: string[] = []
    for (const e of CUSTOM_EXERCISES) {
      for (const m of [...e.primaryMuscles, ...e.secondaryMuscles]) {
        if (!allowedMuscles.has(m)) bad.push(`${e.name}: ${m}`)
      }
    }
    expect(bad).toEqual([])
  })

  it('matches the C3-specified tracks value for each of the 12 entries', () => {
    // Transcribed from the audited addendum table (task-3-brief.md, C3).
    // A later "fix" back to the legacy `type` mapping should fail here, with
    // the reason for the deviation attached in customCatalog.ts.
    const expected: Record<string, Tracks> = {
      'eccentric-step-down': 'repsOnly',
      'terminal-knee-extension': 'repsOnly',
      'clamshells-with-band': 'repsOnly',
      'dead-bug': 'repsOnly',
      'bird-dog': 'repsOnly',
      'hanging-knee-raise': 'repsOnly',
      'lateral-band-walk': 'repsOnly',
      'step-ups': 'repsOnly',
      'calf-raise-single-leg': 'repsOnly',
      'tibialis-anterior-raise': 'repsOnly',
      'rear-delt-fly': 'repsWeight',
      'overhead-tricep-extension': 'repsWeight',
    }
    expect(Object.keys(expected).sort()).toEqual(
      [...CUSTOM_EXERCISES.map((e) => e.id)].sort(),
    )
    for (const e of CUSTOM_EXERCISES) {
      expect(e.tracks, `${e.id} tracks`).toBe(expected[e.id])
    }
  })
})

describe('TRACKS_OVERRIDES', () => {
  it('targets only ids that exist in the base catalog', () => {
    const bad = TRACKS_OVERRIDES.filter((o) => !baseIds.has(o.id))
    expect(bad.map((o) => o.id)).toEqual([])
  })

  it('applies through tracksFor without changing id, name, or muscle arrays', () => {
    for (const { id, tracks } of TRACKS_OVERRIDES) {
      const generated = baseById.get(id)
      expect(generated, `${id} missing from generated catalog`).toBeDefined()

      const merged = exerciseById(id)
      expect(merged, `${id} missing from ALL_EXERCISES`).toBeDefined()

      expect(tracksFor(id)).toBe(tracks)
      expect(merged!.id).toBe(generated!.id)
      expect(merged!.name).toBe(generated!.name)
      expect(merged!.muscleGroup).toBe(generated!.muscleGroup)
      expect(merged!.primaryMuscles).toEqual(generated!.primaryMuscles)
      expect(merged!.secondaryMuscles).toEqual(generated!.secondaryMuscles)
    }
  })

  it('sets russian-twists to repsOnly', () => {
    expect(tracksFor('russian-twists')).toBe('repsOnly')
  })

  it('sets cable-pallof-press to repsOnly', () => {
    expect(tracksFor('cable-pallof-press')).toBe('repsOnly')
  })
})

describe('ALL_EXERCISES merge', () => {
  it('equals the base catalog plus the additions', () => {
    expect(ALL_EXERCISES.length).toBe(base.length + CUSTOM_EXERCISES.length)
  })

  it('resolves every one of the 40 ROUTINE_EXERCISE_MAP entries with no unresolvable NEW marker left', () => {
    const bad: string[] = []
    for (const m of ROUTINE_EXERCISE_MAP) {
      const id = m.target === NEW_EXERCISE
        ? CUSTOM_EXERCISES.find((e) => e.name === m.source)?.id
        : m.target

      if (!id) {
        bad.push(`${m.source}: no custom entry authored for its NEW marker`)
        continue
      }
      const exercise = exerciseById(id)
      if (!exercise) {
        bad.push(`${m.source} -> ${id}: does not resolve via exerciseById`)
        continue
      }
      try {
        tracksFor(id)
      } catch (err) {
        bad.push(`${m.source} -> ${id}: tracksFor threw (${(err as Error).message})`)
      }
    }
    expect(bad).toEqual([])
  })
})
