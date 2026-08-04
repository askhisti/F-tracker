import 'fake-indexeddb/auto'
import { describe, it, expect, beforeEach } from 'vitest'
import { FitnessDB } from '../src/db/schema'
import { setDb, createWorkout, addSet, listSets, getActiveWorkout, finishWorkout } from '../src/db/repo'
import { searchExercises, tracksFor, exerciseById } from '../src/lib/exercises'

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
  })

  it('finds by subsequence abbreviation', () => {
    const r = searchExercises('bnch')
    expect(r.some((e) => e.name === 'Barbell Bench Press')).toBe(true)
  })

  it('returns everything for an empty query', () => {
    expect(searchExercises('')).toHaveLength(118)
  })

  it('returns nothing for gibberish', () => {
    expect(searchExercises('zzzqqq')).toHaveLength(0)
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
