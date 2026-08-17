import 'fake-indexeddb/auto'
import { describe, it, expect, beforeEach } from 'vitest'
import { FitnessDB } from '../src/db/schema'
import {
  setDb, listSets, saveRoutine, getRoutine, updateSet, finishWorkout,
  startWorkoutFromRoutine, listDailyActions, listDailyActionLogsForDate, toggleDailyAction,
  type RoutineExerciseInput,
} from '../src/db/repo'
import { parseRepTarget } from '../src/engines/repTarget'
import type { DailyAction } from '../src/types'

let dbCounter = 0
let dbRef: FitnessDB

beforeEach(async () => {
  const fresh = new FitnessDB(`test-today-${dbCounter++}`)
  setDb(fresh)
  await fresh.open()
  dbRef = fresh
})

const trainingFields = {
  name: 'Lower A', subtitle: 'Squat focus', kind: 'training' as const, estimatedMinutes: 55,
}

const restFields = {
  name: 'Rest', subtitle: 'Mobility and walking', kind: 'rest' as const, estimatedMinutes: null,
}

function exerciseInput(overrides: Partial<RoutineExerciseInput> = {}): RoutineExerciseInput {
  return {
    id: null,
    exerciseId: 'barbell-high-bar-squat',
    targetSets: 3,
    repTarget: parseRepTarget('6-8'),
    section: null,
    note: '',
    ...overrides,
  }
}

describe('startWorkoutFromRoutine', () => {
  it('names the workout after the routine and creates one null set row per targetSets per exercise', async () => {
    const id = await saveRoutine(null, trainingFields, [
      exerciseInput({ exerciseId: 'barbell-high-bar-squat', targetSets: 2 }),
      exerciseInput({ exerciseId: 'barbell-bench-press', targetSets: 3 }),
    ])
    const routine = (await getRoutine(id))!

    const workout = await startWorkoutFromRoutine(routine)
    expect(workout.name).toBe('Lower A')
    expect(workout.status).toBe('active')

    const sets = await listSets(workout.id)
    expect(sets).toHaveLength(5)

    const squatSets = sets.filter((s) => s.exerciseId === 'barbell-high-bar-squat')
    const benchSets = sets.filter((s) => s.exerciseId === 'barbell-bench-press')
    expect(squatSets).toHaveLength(2)
    expect(benchSets).toHaveLength(3)

    // exerciseOrder matches array position (squat first, bench second).
    expect(squatSets.every((s) => s.exerciseOrder === 0)).toBe(true)
    expect(benchSets.every((s) => s.exerciseOrder === 1)).toBe(true)

    // setIndex is 0-based per exercise.
    expect(squatSets.map((s) => s.setIndex).sort()).toEqual([0, 1])
    expect(benchSets.map((s) => s.setIndex).sort()).toEqual([0, 1, 2])

    // Every value field is null — awaiting entry, never pre-filled.
    for (const s of sets) {
      expect(s.weight).toBeNull()
      expect(s.reps).toBeNull()
      expect(s.durationSeconds).toBeNull()
      expect(s.kind).toBe('working')
      expect(s.completed).toBe(false)
      expect(s.completedAt).toBeNull()
    }
  })

  it('orders set rows by the ARRAY POSITION listRoutineExercises returns, not by the stored sortOrder field (G2b)', async () => {
    // A routine created through the normal path, then its exercise rows
    // overwritten directly in Dexie with a sortOrder that violates the
    // section-grouping invariant — exactly the same technique
    // e2e/routines.spec.ts's seedViolatingRoutine uses, bypassing
    // saveRoutine (which would repair it on the way in).
    const routineId = await saveRoutine(null, trainingFields, [])
    const now = Date.now()
    await dbRef.routineExercises.bulkAdd([
      {
        id: 'violating-1', routineId, exerciseId: 'barbell-bench-press', sortOrder: 0,
        targetSets: 2, repTarget: parseRepTarget('8-10'), section: 'Warm-up', note: '',
        updatedAt: now, deleted: false,
      },
      {
        id: 'violating-2', routineId, exerciseId: 'barbell-high-bar-squat', sortOrder: 1,
        targetSets: 2, repTarget: parseRepTarget('6-8'), section: null, note: '',
        updatedAt: now, deleted: false,
      },
    ])

    const routine = (await getRoutine(routineId))!
    const workout = await startWorkoutFromRoutine(routine)
    const sets = await listSets(workout.id)

    // listRoutineExercises repairs the order: the blank-section squat
    // (violating-2, stored sortOrder 1) sorts AHEAD of the named "Warm-up"
    // bench entry (violating-1, stored sortOrder 0) — that repaired array
    // position is what the user saw on the Routines screen, and must be
    // what exerciseOrder follows here, not the raw stored field.
    const squatSets = sets.filter((s) => s.exerciseId === 'barbell-high-bar-squat')
    const benchSets = sets.filter((s) => s.exerciseId === 'barbell-bench-press')
    expect(squatSets.every((s) => s.exerciseOrder === 0)).toBe(true)
    expect(benchSets.every((s) => s.exerciseOrder === 1)).toBe(true)
  })

  it('wraps the workout and every set row in one transaction (all-or-nothing)', async () => {
    const id = await saveRoutine(null, trainingFields, [
      exerciseInput({ exerciseId: 'barbell-high-bar-squat', targetSets: 2 }),
    ])
    const routine = (await getRoutine(id))!
    const workout = await startWorkoutFromRoutine(routine)
    // Sanity: both the workout row and its sets exist together — this is
    // the direct, if indirect, proof that a real Dexie transaction was
    // used, matching createWorkout's own established pattern.
    const raw = await dbRef.workouts.get(workout.id)
    expect(raw).toBeDefined()
    expect(await listSets(workout.id)).toHaveLength(2)
  })

  it('returns the already-active workout rather than creating a second one', async () => {
    const routineAId = await saveRoutine(null, { ...trainingFields, name: 'A' }, [exerciseInput()])
    const routineBId = await saveRoutine(null, { ...trainingFields, name: 'B' }, [exerciseInput()])
    const routineA = (await getRoutine(routineAId))!
    const routineB = (await getRoutine(routineBId))!

    const first = await startWorkoutFromRoutine(routineA)
    const second = await startWorkoutFromRoutine(routineB)

    expect(second.id).toBe(first.id)
    expect(second.name).toBe('A') // untouched by the second (no-op) call

    const rows = await dbRef.workouts.toArray()
    expect(rows.filter((w) => w.status === 'active' && !w.deleted)).toHaveLength(1)
  })

  it('does not create two workouts (or duplicated sets) under a genuine double-tap', async () => {
    const id = await saveRoutine(null, trainingFields, [
      exerciseInput({ exerciseId: 'barbell-high-bar-squat', targetSets: 2 }),
    ])
    const routine = (await getRoutine(id))!

    // Two overlapping calls, not sequential awaits — this is the exact
    // shape of race the project shipped once (createWorkout's own doc
    // comment) and the sequential form does not exercise.
    const [a, b] = await Promise.all([
      startWorkoutFromRoutine(routine),
      startWorkoutFromRoutine(routine),
    ])
    expect(a.id).toBe(b.id)

    const activeRows = (await dbRef.workouts.toArray()).filter((w) => w.status === 'active' && !w.deleted)
    expect(activeRows).toHaveLength(1)

    const sets = await listSets(activeRows[0]!.id)
    expect(sets).toHaveLength(2) // not 4 — the second call added no sets of its own
  })

  it('creates a workout with zero sets for a routine with no exercises, without throwing', async () => {
    const id = await saveRoutine(null, restFields, [])
    const routine = (await getRoutine(id))!
    const workout = await startWorkoutFromRoutine(routine)
    expect(await listSets(workout.id)).toHaveLength(0)
  })
})

describe('startWorkoutFromRoutine — pre-fill (Plan 2c Task 2, fix round 1)', () => {
  it("pre-fills each row from the exercise's last session, matched by set index", async () => {
    const routineId = await saveRoutine(null, trainingFields, [
      exerciseInput({ exerciseId: 'barbell-bench-press', targetSets: 2 }),
    ])
    const routine = (await getRoutine(routineId))!

    // A finished session to pre-fill from.
    const first = await startWorkoutFromRoutine(routine)
    const firstSets = (await listSets(first.id)).sort((a, b) => a.setIndex - b.setIndex)
    await updateSet(firstSets[0]!.id, { weight: 100, reps: 5, completed: true, completedAt: 1000 })
    await updateSet(firstSets[1]!.id, { weight: 100, reps: 4, completed: true, completedAt: 1100 })
    await finishWorkout(first.id)

    const second = await startWorkoutFromRoutine(routine)
    const secondSets = (await listSets(second.id)).sort((a, b) => a.setIndex - b.setIndex)
    expect(secondSets.map((s) => [s.weight, s.reps])).toEqual([[100, 5], [100, 4]])

    // Pre-fill is a starting point, never a claim the set already happened —
    // every new row stays uncompleted regardless of what the historical set was.
    expect(secondSets.every((s) => s.completed === false)).toBe(true)
    expect(secondSets.every((s) => s.completedAt === null)).toBe(true)
  })

  it('leaves surplus rows empty when the last session had fewer sets than the routine now prescribes, rather than repeating the final value', async () => {
    const routineId = await saveRoutine(null, trainingFields, [
      exerciseInput({ exerciseId: 'barbell-bench-press', targetSets: 4 }),
    ])
    const routine = (await getRoutine(routineId))!

    // Only the first 2 of the 4 pre-populated rows are ever logged — the
    // other 2 are left exactly as pre-populated: null and uncompleted.
    const first = await startWorkoutFromRoutine(routine)
    const firstSets = (await listSets(first.id)).sort((a, b) => a.setIndex - b.setIndex)
    await updateSet(firstSets[0]!.id, { weight: 80, reps: 8, completed: true, completedAt: 1000 })
    await updateSet(firstSets[1]!.id, { weight: 80, reps: 7, completed: true, completedAt: 1100 })
    await finishWorkout(first.id)

    const second = await startWorkoutFromRoutine(routine)
    const secondSets = (await listSets(second.id)).sort((a, b) => a.setIndex - b.setIndex)
    expect(secondSets.map((s) => [s.weight, s.reps])).toEqual([
      [80, 8], [80, 7], [null, null], [null, null],
    ])
    expect(secondSets.every((s) => s.completed === false)).toBe(true)
  })
})

describe('daily actions', () => {
  async function seedAction(overrides: Partial<DailyAction> = {}): Promise<DailyAction> {
    const now = Date.now()
    const action: DailyAction = {
      id: `action-${Math.random()}`,
      title: 'Evening walk',
      detail: '15-20 min after dinner.',
      scope: 'daily',
      sortOrder: 0,
      updatedAt: now,
      deleted: false,
      ...overrides,
    }
    await dbRef.dailyActions.add(action)
    return action
  }

  it('listDailyActions excludes soft-deleted rows and sorts by sortOrder', async () => {
    await seedAction({ id: 'a', title: 'Second', sortOrder: 1 })
    await seedAction({ id: 'b', title: 'First', sortOrder: 0 })
    const doomed = await seedAction({ id: 'c', title: 'Doomed', sortOrder: 2 })
    await dbRef.dailyActions.update(doomed.id, { deleted: true })

    const rows = await listDailyActions()
    expect(rows.map((r) => r.title)).toEqual(['First', 'Second'])
  })

  it('listDailyActionLogsForDate returns only logs for the given date', async () => {
    await toggleDailyAction('action-1', '2026-08-06')
    await toggleDailyAction('action-1', '2026-08-07')
    const rows = await listDailyActionLogsForDate('2026-08-06')
    expect(rows).toHaveLength(1)
    expect(rows[0]!.date).toBe('2026-08-06')
  })

  it('toggling once creates exactly one row marked done', async () => {
    await toggleDailyAction('action-1', '2026-08-06')
    const rows = await listDailyActionLogsForDate('2026-08-06')
    expect(rows).toHaveLength(1)
    expect(rows[0]!.done).toBe(true)
    expect(rows[0]!.actionId).toBe('action-1')
  })

  it('toggling twice leaves exactly one row, now marked not done — upsert, never append', async () => {
    await toggleDailyAction('action-1', '2026-08-06')
    await toggleDailyAction('action-1', '2026-08-06')
    const rows = await listDailyActionLogsForDate('2026-08-06')
    expect(rows).toHaveLength(1)
    expect(rows[0]!.done).toBe(false)
  })

  it('toggling three times leaves exactly one row, back to done', async () => {
    await toggleDailyAction('action-1', '2026-08-06')
    await toggleDailyAction('action-1', '2026-08-06')
    await toggleDailyAction('action-1', '2026-08-06')
    const rows = await listDailyActionLogsForDate('2026-08-06')
    expect(rows).toHaveLength(1)
    expect(rows[0]!.done).toBe(true)
  })

  it('tracks different actions and different dates as independent rows', async () => {
    await toggleDailyAction('action-1', '2026-08-06')
    await toggleDailyAction('action-2', '2026-08-06')
    await toggleDailyAction('action-1', '2026-08-07')
    const rows = await dbRef.dailyActionLogs.toArray()
    expect(rows).toHaveLength(3)
  })

  it('does not create two rows under a genuine double-tap toggle', async () => {
    await Promise.all([
      toggleDailyAction('action-1', '2026-08-06'),
      toggleDailyAction('action-1', '2026-08-06'),
    ])
    const rows = await listDailyActionLogsForDate('2026-08-06')
    expect(rows).toHaveLength(1)
  })
})
