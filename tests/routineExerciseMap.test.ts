import { readFileSync } from 'node:fs'
import { describe, it, expect } from 'vitest'
import exercises from '../src/data/exercises.json'
import type { Exercise } from '../src/types'
import {
  NEW_EXERCISE,
  ROUTINE_EXERCISE_MAP,
  resolveSourceName,
} from '../src/data/routineExerciseMap'

const all = exercises as Exercise[]
const catalogIds = new Set(all.map((e) => e.id))
const catalogNames = new Set(all.map((e) => e.name))

describe('ROUTINE_EXERCISE_MAP', () => {
  it('has exactly 40 entries', () => {
    expect(ROUTINE_EXERCISE_MAP).toHaveLength(40)
  })

  it('has no duplicate source names', () => {
    const sources = ROUTINE_EXERCISE_MAP.map((m) => m.source)
    expect(new Set(sources).size).toBe(sources.length)
  })

  it('resolves every non-NEW target to a real catalog id', () => {
    const bad = ROUTINE_EXERCISE_MAP.filter(
      (m) => m.target !== NEW_EXERCISE && !catalogIds.has(m.target),
    )
    expect(bad.map((m) => `${m.source} -> ${m.target}`)).toEqual([])
  })

  it("marks NEW only entries whose source name is absent from the catalog by name", () => {
    const wronglyNew = ROUTINE_EXERCISE_MAP.filter(
      (m) => m.target === NEW_EXERCISE && catalogNames.has(m.source),
    )
    expect(wronglyNew.map((m) => m.source)).toEqual([])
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

  it('resolves a known NEW source name to NEW_EXERCISE', () => {
    expect(resolveSourceName('Dead Bug')).toBe(NEW_EXERCISE)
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

  it('matches the map source names exactly as a set', () => {
    const fromSource = new Set(names)
    const fromMap = new Set(ROUTINE_EXERCISE_MAP.map((m) => m.source))
    expect(fromMap).toEqual(fromSource)
  })
})
