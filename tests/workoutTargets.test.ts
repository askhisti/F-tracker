import 'fake-indexeddb/auto'
import { describe, it, expect, beforeEach } from 'vitest'
import { FitnessDB } from '../src/db/schema'
import {
  setDb, createWorkout, finishWorkout, listRoutines, saveRoutine, startWorkoutFromRoutine, routineTargetsFor,
} from '../src/db/repo'
import { parseRepTarget } from '../src/engines/repTarget'

let dbCounter = 0

beforeEach(async () => {
  const fresh = new FitnessDB(`test-workout-targets-${dbCounter++}`)
  setDb(fresh)
  await fresh.open()
})

describe('routineId link', () => {
  it('records which routine a workout was started from', async () => {
    const routineId = await saveRoutine(
      null,
      { name: 'Lower A', subtitle: null, kind: 'training', estimatedMinutes: 55 },
      [{ id: null, exerciseId: 'barbell-high-bar-squat', targetSets: 2,
         repTarget: parseRepTarget('6-8'), section: null, note: 'Depth over load.' }],
    )
    const routine = (await listRoutines()).find((r) => r.id === routineId)!
    const w = await startWorkoutFromRoutine(routine)
    expect(w.routineId).toBe(routineId)

    // createWorkout is idempotent — "at most one active workout" (see its
    // own doc comment and tests/repo.test.ts's coverage of that guarantee)
    // — so it must be finished first, or createWorkout below would just
    // hand back this same active, routine-linked workout instead of
    // creating a genuinely new free-lift one.
    await finishWorkout(w.id)

    const free = await createWorkout('Free lift')
    expect(free.routineId ?? null).toBeNull()
  })
})

describe('routineTargetsFor', () => {
  it('maps exercise id to its authored rep target and note, verbatim', async () => {
    const routineId = await saveRoutine(
      null,
      { name: 'Lower A', subtitle: null, kind: 'training', estimatedMinutes: null },
      [{ id: null, exerciseId: 'eccentric-step-down', targetSets: 3,
         repTarget: parseRepTarget('12 each leg'), section: 'Knee Prehab',
         note: 'Stand on step, lower slowly 4 seconds on right leg only. Key for descent.' }],
    )
    const targets = await routineTargetsFor(routineId)
    expect(targets.get('eccentric-step-down')).toEqual({
      repTargetText: '12 each leg',
      note: 'Stand on step, lower slowly 4 seconds on right leg only. Key for descent.',
    })
  })

  it('returns an empty map for a free-lift workout', async () => {
    await expect(routineTargetsFor(null)).resolves.toEqual(new Map())
    await expect(routineTargetsFor(undefined)).resolves.toEqual(new Map())
  })
})
