import 'fake-indexeddb/auto'
import { describe, it, expect, beforeEach } from 'vitest'
import { FitnessDB } from '../src/db/schema'
import { setDb, createWorkout, finishWorkout, lastSessionFor, newId, softDelete } from '../src/db/repo'
import type { SetLog, SetKind } from '../src/types'

let dbCounter = 0
let dbRef: FitnessDB

beforeEach(async () => {
  const fresh = new FitnessDB(`test-lastsession-${dbCounter++}`)
  setDb(fresh)
  await fresh.open()
  dbRef = fresh
})

// Per-(workout, exercise) setIndex counters, reset every test alongside the
// database itself so ordering assertions never leak between tests.
let setCounters: Map<string, number>
beforeEach(() => { setCounters = new Map() })

/**
 * Raw-row helper, following `tests/routineRepo.test.ts`'s pattern of writing
 * directly to the Dexie table with explicit system columns rather than going
 * through `addSet()`. That matters here specifically because `addSet()`
 * stamps `completedAt` with `Date.now()` — indistinguishable-to-racy for the
 * "most recent workout" ordering these tests assert on. A fixed
 * `completedAt` makes ordering deterministic.
 */
async function addCompleted(
  workoutId: string,
  exerciseId: string,
  weight: number | null,
  reps: number | null,
  completedAt: number,
  overrides: Partial<Pick<SetLog, 'kind' | 'completed' | 'deleted'>> = {},
): Promise<SetLog> {
  const key = `${workoutId}:${exerciseId}`
  const setIndex = setCounters.get(key) ?? 0
  setCounters.set(key, setIndex + 1)

  const completed = overrides.completed ?? true
  const kind: SetKind = overrides.kind ?? 'working'
  const s: SetLog = {
    id: newId(),
    workoutId,
    exerciseId,
    exerciseOrder: 0,
    setIndex,
    kind,
    weight,
    reps,
    durationSeconds: null,
    completed,
    completedAt: completed ? completedAt : null,
    notes: '',
    updatedAt: completedAt,
    deleted: overrides.deleted ?? false,
  }
  await dbRef.sets.add(s)
  return s
}

describe('lastSessionFor', () => {
  it('returns the most recent other workout\'s completed working sets, in order', async () => {
    const older = await createWorkout('older'); await addCompleted(older.id, 'barbell-bench-press', 90, 5, 1000)
    await finishWorkout(older.id)
    const recent = await createWorkout('recent'); await addCompleted(recent.id, 'barbell-bench-press', 100, 5, 2000)
    await addCompleted(recent.id, 'barbell-bench-press', 100, 4, 2100)
    await finishWorkout(recent.id)
    const current = await createWorkout('current')
    const sets = await lastSessionFor('barbell-bench-press', current.id)
    expect(sets.map((s) => [s.weight, s.reps])).toEqual([[100, 5], [100, 4]])
  })

  it('never returns sets from the current workout', async () => {
    const w = await createWorkout('w'); await addCompleted(w.id, 'dips', null, 8, 1000)
    expect(await lastSessionFor('dips', w.id)).toEqual([])
  })

  it('ignores warm-ups, incomplete and soft-deleted sets', async () => {
    const w = await createWorkout('history')
    // A heavier warm-up single that must never surface as "last time" for a
    // working set.
    await addCompleted(w.id, 'barbell-high-bar-squat', 140, 1, 1000, { kind: 'warmup' })
    // Typed in but never completed — did not happen.
    await addCompleted(w.id, 'barbell-high-bar-squat', 120, 5, 1100, { completed: false })
    // Completed, then soft-deleted (e.g. logged in error).
    const removed = await addCompleted(w.id, 'barbell-high-bar-squat', 110, 5, 1200)
    await softDelete('sets', removed.id)
    // The only set that should actually surface.
    const real = await addCompleted(w.id, 'barbell-high-bar-squat', 100, 5, 1300)
    await finishWorkout(w.id)

    const current = await createWorkout('current')
    const sets = await lastSessionFor('barbell-high-bar-squat', current.id)
    expect(sets.map((s) => s.id)).toEqual([real.id])
    expect(sets.map((s) => [s.weight, s.reps])).toEqual([[100, 5]])
  })

  it('returns an empty array with no history, so the caller shows nothing', async () => {
    expect(await lastSessionFor('barbell-bench-press', 'nope')).toEqual([])
  })
})
