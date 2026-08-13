import 'fake-indexeddb/auto'
import { describe, it, expect, beforeEach } from 'vitest'
import { FitnessDB } from '../src/db/schema'
import { setDb, createWorkout, recentExerciseIds } from '../src/db/repo'
import type { SetLog } from '../src/types'

let dbCounter = 0
let dbRef: FitnessDB

beforeEach(async () => {
  const fresh = new FitnessDB(`test-recent-${dbCounter++}`)
  setDb(fresh)
  await fresh.open()
  dbRef = fresh
})

let setCounter = 0

/** Raw-row helper: a completed working set at a fixed `completedAt`, so
 *  ordering assertions don't race on `Date.now()`. */
async function addCompleted(
  workoutId: string, exerciseId: string, weight: number, completedAt: number,
): Promise<void> {
  const row: SetLog = {
    id: `set-${setCounter++}`,
    workoutId,
    exerciseId,
    exerciseOrder: 0,
    setIndex: 0,
    kind: 'working',
    weight,
    reps: 5,
    durationSeconds: null,
    completed: true,
    completedAt,
    notes: '',
    updatedAt: completedAt,
    deleted: false,
  }
  await dbRef.sets.add(row)
}

/** Raw-row helper: an incomplete set — never touched, no `completedAt`. */
async function addIncomplete(workoutId: string, exerciseId: string): Promise<void> {
  const row: SetLog = {
    id: `set-${setCounter++}`,
    workoutId,
    exerciseId,
    exerciseOrder: 0,
    setIndex: 0,
    kind: 'working',
    weight: null,
    reps: null,
    durationSeconds: null,
    completed: false,
    completedAt: null,
    notes: '',
    updatedAt: Date.now(),
    deleted: false,
  }
  await dbRef.sets.add(row)
}

/** Raw-row helper: a completed set that has since been soft-deleted. */
async function addSoftDeleted(workoutId: string, exerciseId: string): Promise<void> {
  const row: SetLog = {
    id: `set-${setCounter++}`,
    workoutId,
    exerciseId,
    exerciseOrder: 0,
    setIndex: 0,
    kind: 'working',
    weight: 50,
    reps: 5,
    durationSeconds: null,
    completed: true,
    completedAt: Date.now(),
    notes: '',
    updatedAt: Date.now(),
    deleted: true,
  }
  await dbRef.sets.add(row)
}

describe('recentExerciseIds', () => {
  it('returns distinct exercise ids, most recently completed first, capped', async () => {
    const w = await createWorkout('W')
    await addCompleted(w.id, 'barbell-bench-press', 100, 1000)
    await addCompleted(w.id, 'barbell-deadlift', 140, 2000)
    await addCompleted(w.id, 'barbell-bench-press', 105, 3000) // same exercise, later
    expect(await recentExerciseIds(8)).toEqual(['barbell-bench-press', 'barbell-deadlift'])
  })

  it('ignores incomplete and soft-deleted sets, and respects the cap', async () => {
    const w = await createWorkout('W')
    await addIncomplete(w.id, 'dips')
    await addSoftDeleted(w.id, 'pull-ups')
    expect(await recentExerciseIds(8)).toEqual([])
  })

  // The two tests above pass `limit = 8` against 2 and 0 distinct exercise
  // ids respectively, so neither can ever exercise the `out.length ===
  // limit` cap — a limit smaller than the available distinct ids is
  // required to prove the cap actually stops collection.
  it('stops collecting once the limit is reached, even with more distinct history', async () => {
    const w = await createWorkout('W')
    await addCompleted(w.id, 'barbell-bench-press', 100, 1000)
    await addCompleted(w.id, 'barbell-deadlift', 140, 2000)
    await addCompleted(w.id, 'barbell-high-bar-squat', 120, 3000)
    expect(await recentExerciseIds(2)).toEqual(['barbell-high-bar-squat', 'barbell-deadlift'])
  })

  it('returns an empty list with no history, so the section can be hidden', async () => {
    expect(await recentExerciseIds(8)).toEqual([])
  })
})
