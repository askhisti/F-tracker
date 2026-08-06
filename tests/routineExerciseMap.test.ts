import { readFileSync } from 'node:fs'
import { describe, it, expect } from 'vitest'
import { ROUTINE_EXERCISE_MAP, resolveSourceName } from '../src/data/routineExerciseMap'
import { CUSTOM_EXERCISES } from '../src/data/customCatalog'
import { exerciseById } from '../src/lib/exercises'

describe('ROUTINE_EXERCISE_MAP', () => {
  it('resolves every one of the 40 targets to a real catalog entry via exerciseById', () => {
    const bad = ROUTINE_EXERCISE_MAP.filter((m) => !exerciseById(m.target))
    expect(bad.map((m) => `${m.source} -> ${m.target}`)).toEqual([])
  })

  it('references every CUSTOM_EXERCISES entry from at least one map target — no orphaned custom entry', () => {
    const targeted = new Set(ROUTINE_EXERCISE_MAP.map((m) => m.target))
    const orphaned = CUSTOM_EXERCISES.filter((e) => !targeted.has(e.id))
    expect(orphaned.map((e) => e.id)).toEqual([])
  })

  it('gives alternativeNote only to the two compound "... or ..." source names', () => {
    const withNote = ROUTINE_EXERCISE_MAP.filter((m) => m.alternativeNote !== null)
    expect(withNote.map((m) => m.source).sort()).toEqual(
      ['Barbell or DB Curl', 'Weighted Pull-Ups or Lat Pulldown'].sort(),
    )
  })
})

describe('resolveSourceName', () => {
  it('resolves a known mapped source name to its catalog id', () => {
    expect(resolveSourceName('Back Squat')).toBe('barbell-high-bar-squat')
  })

  it('resolves a name Task 3 authored as a custom catalog entry to its real id', () => {
    expect(resolveSourceName('Dead Bug')).toBe('dead-bug')
  })

  it('throws on an unknown source name', () => {
    expect(() => resolveSourceName('Not A Real Exercise')).toThrow()
  })
})

describe('legacy-ios/WorkoutPlan.swift source names', () => {
  // Relative to the project root, which is vitest's working directory (see
  // vitest.config.ts / `npm test`) — mirrors the established pattern in
  // tests/repTarget.test.ts.
  const source = readFileSync('legacy-ios/WorkoutPlan.swift', 'utf-8')
  const names = Array.from(source.matchAll(/ExerciseTemplate\(name:\s*"([^"]+)"/g)).map(
    (m) => m[1]!,
  )

  it('finds exactly 40 ExerciseTemplate occurrences, all distinct', () => {
    expect(names).toHaveLength(40)
    expect(new Set(names).size).toBe(40)
  })

  it('matches the map source names exactly, in source order', () => {
    // Sequence equality (not set equality) so a reordering, a duplicate, or a
    // count mismatch in ROUTINE_EXERCISE_MAP all fail this assertion — brief
    // B8 requires the 40 entries to be "in source order", which a Set discards.
    expect(ROUTINE_EXERCISE_MAP.map((m) => m.source)).toEqual(names)
  })
})
