import 'fake-indexeddb/auto'
import { describe, it, expect, beforeEach } from 'vitest'
import { FitnessDB } from '../src/db/schema'
import { setDb, createWorkout, addSet, listSets, getActiveWorkout, finishWorkout } from '../src/db/repo'
import { searchExercises, tracksFor, exerciseById, ALL_EXERCISES } from '../src/lib/exercises'

let n = 0
beforeEach(async () => {
  const fresh = new FitnessDB(`aw-${n++}`)
  setDb(fresh)
  await fresh.open()
})

describe('searchExercises', () => {
  it('finds by substring', () => {
    const r = searchExercises('bench')
    expect(r.some((e) => e.name === 'Barbell Bench Press')).toBe(true)
    expect(r.length).toBeLessThan(118)
  })

  it('finds by subsequence abbreviation', () => {
    const r = searchExercises('bnch')
    expect(r.some((e) => e.name === 'Barbell Bench Press')).toBe(true)
    expect(r.length).toBeLessThan(118)
  })

  it('returns everything for an empty query', () => {
    // Not hardcoded: src/data/customCatalog.ts (Plan 2a, Task 3) extends
    // ALL_EXERCISES beyond the base 118, so the true length is derived here.
    expect(searchExercises('')).toHaveLength(ALL_EXERCISES.length)
  })

  it('returns nothing for gibberish', () => {
    expect(searchExercises('zzzqqq')).toHaveLength(0)
  })

  it('does not match when the query is longer than the name', () => {
    expect(searchExercises('dead hang extra long query').length).toBe(0)
  })

  it('requires repeated characters to be present that many times', () => {
    const twoLs = searchExercises('ll')
    expect(twoLs.length).toBeGreaterThan(0)
    expect(twoLs.every((e) => (e.name.toLowerCase().match(/l/g) ?? []).length >= 2)).toBe(true)
  })

  it('returns a copy, so callers cannot reorder the master catalog', () => {
    const firstIdBefore = ALL_EXERCISES[0]!.id
    const a = searchExercises('')
    a.reverse()
    // Read the master directly: if searchExercises leaked its reference, the
    // reverse above would have mutated ALL_EXERCISES and this would differ.
    expect(ALL_EXERCISES[0]!.id).toBe(firstIdBefore)
    expect(searchExercises('')[0]!.id).toBe(firstIdBefore)
  })
})

describe('tracksFor', () => {
  it('resolves a barbell lift', () => {
    expect(tracksFor('barbell-bench-press')).toBe('repsWeight')
  })

  it('resolves a plank', () => {
    expect(tracksFor('forearm-plank')).toBe('time')
  })

  it('throws on an unknown id rather than guessing', () => {
    expect(() => tracksFor('nope')).toThrow(/Unknown exercise id/)
  })
})

describe('workout lifecycle', () => {
  it('logs a mixed session and keeps each set shape intact', async () => {
    const w = await createWorkout('Mixed')
    await addSet({
      workoutId: w.id, exerciseId: 'barbell-bench-press', exerciseOrder: 0,
      setIndex: 0, kind: 'working', weight: 80, reps: 8,
      durationSeconds: null, completed: true, notes: '',
    })
    await addSet({
      workoutId: w.id, exerciseId: 'forearm-plank', exerciseOrder: 1,
      setIndex: 0, kind: 'working', weight: null, reps: null,
      durationSeconds: 60, completed: true, notes: '',
    })
    const sets = await listSets(w.id)
    expect(sets).toHaveLength(2)
    expect(sets[0]!.exerciseId).toBe('barbell-bench-press')
    expect(sets[1]!.durationSeconds).toBe(60)
    expect(exerciseById(sets[1]!.exerciseId)?.tracks).toBe('time')
  })

  it('only one workout is active at a time', async () => {
    const a = await createWorkout('A')
    await finishWorkout(a.id)
    const b = await createWorkout('B')
    expect((await getActiveWorkout())?.id).toBe(b.id)
  })
})
