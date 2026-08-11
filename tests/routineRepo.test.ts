import 'fake-indexeddb/auto'
import { describe, it, expect, beforeEach } from 'vitest'
import { FitnessDB } from '../src/db/schema'
import {
  setDb, addSet, createWorkout,
  listRoutines, getRoutine, listRoutineExercises, saveRoutine, softDeleteRoutine,
  heaviestWeightByExercise, heaviestWeightForRoutine,
  getSettings, patchSettings, toggleDailyAction, wipeAllData,
  type RoutineExerciseInput,
} from '../src/db/repo'
import { parseRepTarget } from '../src/engines/repTarget'

let dbCounter = 0
let dbRef: FitnessDB

beforeEach(async () => {
  const fresh = new FitnessDB(`test-routines-${dbCounter++}`)
  setDb(fresh)
  await fresh.open()
  dbRef = fresh
})

const trainingFields = {
  name: 'Lower A', subtitle: 'Squat focus', kind: 'training' as const, estimatedMinutes: 55,
}

function exerciseInput(overrides: Partial<RoutineExerciseInput> = {}): RoutineExerciseInput {
  return {
    id: null,
    exerciseId: 'barbell-high-bar-squat',
    targetSets: 4,
    repTarget: parseRepTarget('6-8'),
    section: null,
    note: 'Heavy.',
    ...overrides,
  }
}

describe('listRoutines', () => {
  it('is empty on a fresh database', async () => {
    expect(await listRoutines()).toEqual([])
  })

  it('excludes soft-deleted routines and sorts by sortOrder', async () => {
    const a = await saveRoutine(null, { ...trainingFields, name: 'A' }, [])
    const b = await saveRoutine(null, { ...trainingFields, name: 'B' }, [])
    await saveRoutine(null, { ...trainingFields, name: 'Doomed' }, [])
    const doomed = (await listRoutines()).find((r) => r.name === 'Doomed')!
    await softDeleteRoutine(doomed.id)

    const rows = await listRoutines()
    expect(rows.map((r) => r.name)).toEqual(['A', 'B'])
    expect(rows[0]!.id).toBe(a)
    expect(rows[1]!.id).toBe(b)
  })
})

describe('saveRoutine — create', () => {
  it('creates a standalone routine with cycleDay null and system columns set', async () => {
    const id = await saveRoutine(null, trainingFields, [])
    const routine = await getRoutine(id)
    expect(routine).toBeDefined()
    expect(routine!.name).toBe('Lower A')
    expect(routine!.cycleDay).toBeNull()
    expect(routine!.deleted).toBe(false)
    expect(routine!.updatedAt).toBeGreaterThan(0)
  })

  it('appends after the current max sortOrder', async () => {
    const first = await saveRoutine(null, { ...trainingFields, name: 'First' }, [])
    const second = await saveRoutine(null, { ...trainingFields, name: 'Second' }, [])
    const routines = await listRoutines()
    const firstRow = routines.find((r) => r.id === first)!
    const secondRow = routines.find((r) => r.id === second)!
    expect(secondRow.sortOrder).toBeGreaterThan(firstRow.sortOrder)
  })

  it('creates exercise rows with sortOrder matching array index', async () => {
    const id = await saveRoutine(null, trainingFields, [
      exerciseInput({ exerciseId: 'barbell-high-bar-squat' }),
      exerciseInput({ exerciseId: 'barbell-bench-press' }),
    ])
    const rows = await listRoutineExercises(id)
    expect(rows).toHaveLength(2)
    expect(rows[0]!.exerciseId).toBe('barbell-high-bar-squat')
    expect(rows[0]!.sortOrder).toBe(0)
    expect(rows[1]!.exerciseId).toBe('barbell-bench-press')
    expect(rows[1]!.sortOrder).toBe(1)
  })

  it('stores the rep target text verbatim alongside its parsed structure', async () => {
    const id = await saveRoutine(null, trainingFields, [
      exerciseInput({ repTarget: parseRepTarget('10 each leg') }),
    ])
    const rows = await listRoutineExercises(id)
    expect(rows[0]!.repTarget.text).toBe('10 each leg')
    expect(rows[0]!.repTarget.low).toBeNull()
  })
})

describe('saveRoutine — update', () => {
  it('updates fields on an existing routine in place, not creating a new one', async () => {
    const id = await saveRoutine(null, trainingFields, [])
    await saveRoutine(id, { ...trainingFields, name: 'Lower A (renamed)', estimatedMinutes: 60 }, [])
    const routines = await listRoutines()
    expect(routines).toHaveLength(1)
    const routine = await getRoutine(id)
    expect(routine!.name).toBe('Lower A (renamed)')
    expect(routine!.estimatedMinutes).toBe(60)
  })

  it('edits an existing exercise row in place when its id is kept', async () => {
    const id = await saveRoutine(null, trainingFields, [exerciseInput({ targetSets: 4 })])
    const existing = (await listRoutineExercises(id))[0]!
    await saveRoutine(id, trainingFields, [
      exerciseInput({ id: existing.id, targetSets: 5, repTarget: parseRepTarget('8-10') }),
    ])
    const rows = await listRoutineExercises(id)
    expect(rows).toHaveLength(1)
    expect(rows[0]!.id).toBe(existing.id)
    expect(rows[0]!.targetSets).toBe(5)
    expect(rows[0]!.repTarget.text).toBe('8-10')
  })

  it('soft-deletes an exercise row omitted from the new list, rather than hard-deleting', async () => {
    const id = await saveRoutine(null, trainingFields, [
      exerciseInput({ exerciseId: 'barbell-high-bar-squat' }),
      exerciseInput({ exerciseId: 'barbell-bench-press' }),
    ])
    const [kept, dropped] = await listRoutineExercises(id)
    await saveRoutine(id, trainingFields, [
      exerciseInput({ id: kept!.id, exerciseId: kept!.exerciseId }),
    ])
    const rows = await listRoutineExercises(id)
    expect(rows).toHaveLength(1)
    expect(rows[0]!.id).toBe(kept!.id)

    // `listRoutineExercises` filters `deleted` in memory, so a length
    // assertion against it alone would pass identically for a hard delete.
    // Read the row back directly to prove it still exists, marked deleted.
    const raw = await dbRef.routineExercises.get(dropped!.id)
    expect(raw).toBeDefined()
    expect(raw?.deleted).toBe(true)
  })

  it('re-numbers sortOrder to match the new array order after a reorder', async () => {
    const id = await saveRoutine(null, trainingFields, [
      exerciseInput({ exerciseId: 'barbell-high-bar-squat' }),
      exerciseInput({ exerciseId: 'barbell-bench-press' }),
    ])
    const [first, second] = await listRoutineExercises(id)
    // Simulate the edit screen's move-down: swap the two entries' order.
    await saveRoutine(id, trainingFields, [
      exerciseInput({ id: second!.id, exerciseId: second!.exerciseId }),
      exerciseInput({ id: first!.id, exerciseId: first!.exerciseId }),
    ])
    const rows = await listRoutineExercises(id)
    expect(rows[0]!.id).toBe(second!.id)
    expect(rows[0]!.sortOrder).toBe(0)
    expect(rows[1]!.id).toBe(first!.id)
    expect(rows[1]!.sortOrder).toBe(1)
  })

  it('drops all exercises when the routine is switched to rest', async () => {
    const id = await saveRoutine(null, trainingFields, [exerciseInput()])
    await saveRoutine(id, { ...trainingFields, kind: 'rest' }, [])
    expect(await listRoutineExercises(id)).toHaveLength(0)
  })

  it('keeps a seeded routine\'s cycleDay and sortOrder across a save — every test above creates via saveRoutine(null, ...), which always sets cycleDay null, so none of them can catch this', async () => {
    // `saveRoutine(null, ...)` can never produce a non-null `cycleDay` — it
    // is hardcoded to null for a freshly created standalone routine (see
    // its own doc comment). A seeded routine (Task 4's seeder,
    // `src/db/seed.ts`) is the only source of a non-null `cycleDay` today,
    // so insert one directly, exactly as the seeder does, rather than
    // routing through `saveRoutine`.
    const id = 'seeded-lower-a'
    const now = Date.now()
    await dbRef.routines.add({
      id, name: 'Lower A', subtitle: 'Squat focus', kind: 'training', estimatedMinutes: 55,
      cycleDay: 1, sortOrder: 5, updatedAt: now, deleted: false,
    })

    await saveRoutine(id, { ...trainingFields, name: 'Lower A (edited)' }, [])

    const routine = await getRoutine(id)
    expect(routine!.name).toBe('Lower A (edited)')
    // The edit screen's field set is only {name, subtitle, kind,
    // estimatedMinutes} — cycleDay and sortOrder must survive because
    // `saveRoutine`'s update path is a partial `db.routines.update(id,
    // {...fields, updatedAt})`, not a full-row `put`. If that ever changes
    // to a `put`, or `cycleDay`/`sortOrder` are folded into `RoutineFields`
    // with a default, a seeded routine drops out of the cycle silently —
    // `todaysRoutine` would return null and Today would render no card.
    expect(routine!.cycleDay).toBe(1)
    expect(routine!.sortOrder).toBe(5)
  })
})

describe('softDeleteRoutine', () => {
  it('marks the routine deleted without removing its row', async () => {
    const id = await saveRoutine(null, trainingFields, [])
    await softDeleteRoutine(id)
    expect(await getRoutine(id)).toBeUndefined()
    const raw = await dbRef.routines.get(id)
    expect(raw?.deleted).toBe(true)
  })

  it('cascades to soft-delete the routine\'s exercise rows, not hard-delete them', async () => {
    const id = await saveRoutine(null, trainingFields, [exerciseInput(), exerciseInput()])
    const [first, second] = await listRoutineExercises(id)
    await softDeleteRoutine(id)
    expect(await listRoutineExercises(id)).toHaveLength(0)

    // As above: prove the rows still exist rather than trusting the
    // in-memory-filtered read, which would pass identically for a hard delete.
    for (const row of [first, second]) {
      const raw = await dbRef.routineExercises.get(row!.id)
      expect(raw).toBeDefined()
      expect(raw?.deleted).toBe(true)
    }
  })

  it('does not resurrect a deleted routine on a later save-free read', async () => {
    const id = await saveRoutine(null, trainingFields, [])
    await softDeleteRoutine(id)
    expect(await listRoutines()).toHaveLength(0)
  })
})

describe('heaviestWeightByExercise', () => {
  it('returns an empty map with no history', async () => {
    const map = await heaviestWeightByExercise()
    expect(map.size).toBe(0)
  })

  it('takes the heaviest completed weight per exercise, ignoring lighter sets', async () => {
    const w = await createWorkout('Push')
    await addSet({
      workoutId: w.id, exerciseId: 'barbell-bench-press', exerciseOrder: 0, setIndex: 0,
      kind: 'working', weight: 100, reps: 5, durationSeconds: null, completed: true, notes: '',
    })
    await addSet({
      workoutId: w.id, exerciseId: 'barbell-bench-press', exerciseOrder: 0, setIndex: 1,
      kind: 'working', weight: 140, reps: 3, durationSeconds: null, completed: true, notes: '',
    })
    await addSet({
      workoutId: w.id, exerciseId: 'barbell-bench-press', exerciseOrder: 0, setIndex: 2,
      kind: 'working', weight: 120, reps: 5, durationSeconds: null, completed: true, notes: '',
    })
    const map = await heaviestWeightByExercise()
    expect(map.get('barbell-bench-press')).toBe(140)
  })

  it('ignores incomplete sets, soft-deleted sets, null weight and non-positive weight', async () => {
    const w = await createWorkout('Push')
    await addSet({
      workoutId: w.id, exerciseId: 'barbell-bench-press', exerciseOrder: 0, setIndex: 0,
      kind: 'working', weight: 200, reps: 5, durationSeconds: null, completed: false, notes: '',
    })
    const deleted = await addSet({
      workoutId: w.id, exerciseId: 'barbell-bench-press', exerciseOrder: 0, setIndex: 1,
      kind: 'working', weight: 200, reps: 5, durationSeconds: null, completed: true, notes: '',
    })
    const { softDelete } = await import('../src/db/repo')
    await softDelete('sets', deleted.id)
    await addSet({
      workoutId: w.id, exerciseId: 'forearm-plank', exerciseOrder: 1, setIndex: 0,
      kind: 'working', weight: null, reps: null, durationSeconds: 45, completed: true, notes: '',
    })
    await addSet({
      workoutId: w.id, exerciseId: 'bodyweight-dip', exerciseOrder: 2, setIndex: 0,
      kind: 'working', weight: 0, reps: 8, durationSeconds: null, completed: true, notes: '',
    })

    const map = await heaviestWeightByExercise()
    expect(map.has('barbell-bench-press')).toBe(false)
    expect(map.has('forearm-plank')).toBe(false)
    expect(map.has('bodyweight-dip')).toBe(false)
  })

  it('ignores warm-up sets even when heavier than the working sets — matching every other heaviest-weight computation in the app', async () => {
    const w = await createWorkout('Squat day')
    // A 140kg warm-up single: heavier than every working set below. If this
    // counted, the routine spine derived from this map would tint by a
    // number Today/History/Progress (which all exclude `kind: 'warmup'` via
    // `src/engines/volume.ts`'s `counts()`) never show for the same session.
    await addSet({
      workoutId: w.id, exerciseId: 'barbell-high-bar-squat', exerciseOrder: 0, setIndex: 0,
      kind: 'warmup', weight: 140, reps: 1, durationSeconds: null, completed: true, notes: '',
    })
    await addSet({
      workoutId: w.id, exerciseId: 'barbell-high-bar-squat', exerciseOrder: 0, setIndex: 1,
      kind: 'working', weight: 100, reps: 5, durationSeconds: null, completed: true, notes: '',
    })

    const map = await heaviestWeightByExercise()
    expect(map.get('barbell-high-bar-squat')).toBe(100)
  })

  it('yields no weight at all for a warm-up-only exercise', async () => {
    const w = await createWorkout('Squat day')
    await addSet({
      workoutId: w.id, exerciseId: 'barbell-high-bar-squat', exerciseOrder: 0, setIndex: 0,
      kind: 'warmup', weight: 60, reps: 5, durationSeconds: null, completed: true, notes: '',
    })

    const map = await heaviestWeightByExercise()
    expect(map.has('barbell-high-bar-squat')).toBe(false)
  })
})

describe('heaviestWeightForRoutine — ruling B (F1)', () => {
  it('returns null when none of the routine\'s exercises have history', () => {
    const weights = new Map([['some-other-exercise', 200]])
    const result = heaviestWeightForRoutine(
      [{ exerciseId: 'barbell-high-bar-squat' }, { exerciseId: 'barbell-bench-press' }],
      weights,
    )
    expect(result).toBeNull()
  })

  it('returns the single heaviest weight across the routine\'s own exercises only', () => {
    const weights = new Map([
      ['barbell-high-bar-squat', 140],
      ['barbell-bench-press', 100],
      ['barbell-deadlift', 180], // a heavier lift, but not one of this routine's exercises
    ])
    const result = heaviestWeightForRoutine(
      [{ exerciseId: 'barbell-high-bar-squat' }, { exerciseId: 'barbell-bench-press' }],
      weights,
    )
    expect(result).toBe(140)
  })

  it('ignores an empty exercise list (e.g. a rest routine) and returns null', () => {
    expect(heaviestWeightForRoutine([], new Map([['barbell-bench-press', 140]]))).toBeNull()
  })
})

describe('listRoutineExercises — storage-boundary repair (Task 6 review round 3)', () => {
  it('repairs a stored order that violates the section-grouping invariant, without writing the repair back', async () => {
    const routineId = await saveRoutine(null, trainingFields, [])
    const now = Date.now()

    // Bypass `saveRoutine` entirely — insert rows directly, exactly as a
    // future writer (e.g. a Google Sheets sync pull, per Plan 4) might,
    // with a `sortOrder` that strands a blank-section entry after a named
    // one. No current write path in this app can produce this state; the
    // point of this test is that a read must still repair it if something
    // else ever does.
    await dbRef.routineExercises.bulkAdd([
      {
        id: 'violating-1', routineId, exerciseId: 'barbell-bench-press', sortOrder: 0,
        targetSets: 3, repTarget: parseRepTarget('8-10'), section: 'Warm-up', note: '',
        updatedAt: now, deleted: false,
      },
      {
        id: 'violating-2', routineId, exerciseId: 'barbell-high-bar-squat', sortOrder: 1,
        targetSets: 3, repTarget: parseRepTarget('6-8'), section: null, note: '',
        updatedAt: now, deleted: false,
      },
    ])

    const rows = await listRoutineExercises(routineId)
    // Repaired: the blank-section entry (per spec §2.2) sorts ahead of
    // the named "Warm-up" entry it was stored after.
    expect(rows.map((r) => r.id)).toEqual(['violating-2', 'violating-1'])

    // Never written back — a read must not silently mutate stored data.
    // The raw stored `sortOrder` is untouched by the read above.
    const raw = await dbRef.routineExercises.where('routineId').equals(routineId).sortBy('sortOrder')
    expect(raw.map((r) => r.id)).toEqual(['violating-1', 'violating-2'])
  })
})

describe('wipeAllData — Settings\' "Delete all data" (final review finding 3)', () => {
  it('soft-deletes every row in all six tables and resets settings, rather than leaving Plan 2a\'s five new tables untouched', async () => {
    // One real row in every table the escape hatch must reach — before this
    // fix, only workouts/sets were wiped, leaving routines, routineExercises,
    // dailyActions and dailyActionLogs (and the settings row itself) exactly
    // as they were.
    const w = await createWorkout('Push')
    await addSet({
      workoutId: w.id, exerciseId: 'barbell-bench-press', exerciseOrder: 0, setIndex: 0,
      kind: 'working', weight: 80, reps: 8, durationSeconds: null, completed: true, notes: '',
    })
    await saveRoutine(null, trainingFields, [exerciseInput()])
    await patchSettings({ seededAt: Date.now(), cycleStartDate: '2026-08-01' })

    const actionId = 'test-daily-action'
    await dbRef.dailyActions.add({
      id: actionId, title: 'Weigh in', detail: '', scope: 'daily', sortOrder: 0,
      updatedAt: Date.now(), deleted: false,
    })
    await toggleDailyAction(actionId, '2026-08-01')

    await wipeAllData()

    // Soft-deleted, not hard-deleted: every row is still physically present.
    const [workoutsRaw, setsRaw, routinesRaw, routineExercisesRaw, dailyActionsRaw, dailyActionLogsRaw] =
      await Promise.all([
        dbRef.workouts.toArray(), dbRef.sets.toArray(), dbRef.routines.toArray(),
        dbRef.routineExercises.toArray(), dbRef.dailyActions.toArray(), dbRef.dailyActionLogs.toArray(),
      ])
    expect(workoutsRaw).toHaveLength(1)
    expect(setsRaw).toHaveLength(1)
    expect(routinesRaw).toHaveLength(1)
    expect(routineExercisesRaw).toHaveLength(1)
    expect(dailyActionsRaw).toHaveLength(1)
    expect(dailyActionLogsRaw).toHaveLength(1)
    for (const rows of [workoutsRaw, setsRaw, routinesRaw, routineExercisesRaw, dailyActionsRaw, dailyActionLogsRaw]) {
      expect(rows.every((r) => r.deleted)).toBe(true)
    }

    // Settings is a field reset, not a soft delete — there is only ever one
    // row, at the fixed id, and it must survive with both fields cleared.
    const settings = await getSettings()
    expect(settings.seededAt).toBeNull()
    expect(settings.cycleStartDate).toBeNull()
  })

  it('resets settings even if the row never existed yet, without throwing', async () => {
    // No getSettings()/patchSettings() call before this — the singleton row
    // does not exist. wipeAllData must not assume it does.
    await expect(wipeAllData()).resolves.toBeUndefined()
  })
})
