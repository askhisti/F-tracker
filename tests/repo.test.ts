import 'fake-indexeddb/auto'
import { describe, it, expect, beforeEach } from 'vitest'
import { FitnessDB } from '../src/db/schema'
import {
  setDb, createWorkout, getActiveWorkout, finishWorkout,
  addSet, updateSet, softDelete, listCompletedWorkouts, listSets,
  activeWorkoutCount, newId, getSettings, getSettingsSnapshot, patchSettings,
} from '../src/db/repo'

let dbCounter = 0
let dbRef: FitnessDB

beforeEach(async () => {
  const fresh = new FitnessDB(`test-${dbCounter++}`)
  setDb(fresh)
  await fresh.open()
  dbRef = fresh
})

const workingSet = (workoutId: string) => ({
  workoutId,
  exerciseId: 'barbell-bench-press',
  exerciseOrder: 0,
  setIndex: 0,
  kind: 'working' as const,
  weight: 80,
  reps: 8,
  durationSeconds: null,
  completed: true,
  notes: '',
})

describe('repo', () => {
  it('creates a workout with system columns populated', async () => {
    const w = await createWorkout('Push Day')
    expect(w.id).toMatch(/^[0-9a-f-]{36}$/)
    expect(w.updatedAt).toBeGreaterThan(0)
    expect(w.deleted).toBe(false)
    expect(w.status).toBe('active')
    expect(w.endedAt).toBeNull()
  })

  it('finds the active workout', async () => {
    const w = await createWorkout('Push Day')
    expect((await getActiveWorkout())?.id).toBe(w.id)
  })

  it('returns undefined when no workout is active', async () => {
    expect(await getActiveWorkout()).toBeUndefined()
  })

  it('finishing a workout clears it from active and sets endedAt', async () => {
    const w = await createWorkout('Push Day')
    await finishWorkout(w.id)
    expect(await getActiveWorkout()).toBeUndefined()
    const done = await listCompletedWorkouts()
    expect(done).toHaveLength(1)
    expect(done[0]!.endedAt).toBeGreaterThan(0)
    expect(done[0]!.status).toBe('completed')
  })

  it('stores and lists sets for a workout', async () => {
    const w = await createWorkout('Push Day')
    await addSet(workingSet(w.id))
    const sets = await listSets(w.id)
    expect(sets).toHaveLength(1)
    expect(sets[0]!.weight).toBe(80)
    expect(sets[0]!.reps).toBe(8)
  })

  it('stores a time-based set with no reps or weight', async () => {
    const w = await createWorkout('Core')
    await addSet({
      ...workingSet(w.id),
      exerciseId: 'forearm-plank',
      weight: null, reps: null, durationSeconds: 60,
    })
    const sets = await listSets(w.id)
    expect(sets[0]!.durationSeconds).toBe(60)
    expect(sets[0]!.reps).toBeNull()
    expect(sets[0]!.weight).toBeNull()
  })

  it('bumps updatedAt on update', async () => {
    const w = await createWorkout('Push Day')
    const s = await addSet(workingSet(w.id))
    const before = s.updatedAt
    await new Promise((r) => setTimeout(r, 2))
    await updateSet(s.id, { reps: 10 })
    const after = (await listSets(w.id))[0]!
    expect(after.reps).toBe(10)
    expect(after.updatedAt).toBeGreaterThan(before)
  })

  it('soft-deletes rather than removing', async () => {
    const w = await createWorkout('Push Day')
    const s = await addSet(workingSet(w.id))
    await softDelete('sets', s.id)
    expect(await listSets(w.id)).toHaveLength(0)
    const raw = await (await import('../src/db/repo')).rawGet('sets', s.id)
    expect(raw?.deleted).toBe(true)
  })

  it('excludes soft-deleted workouts from the completed list', async () => {
    const w = await createWorkout('Push Day')
    await finishWorkout(w.id)
    await softDelete('workouts', w.id)
    expect(await listCompletedWorkouts()).toHaveLength(0)
  })

  it('returns the existing active workout instead of creating a second', async () => {
    const first = await createWorkout('Push Day')
    const second = await createWorkout('Leg Day')
    expect(second.id).toBe(first.id)
    expect(second.name).toBe('Push Day')
    const active = await activeWorkoutCount()
    expect(active).toBe(1)
  })

  it('allows a new workout once the previous one is finished', async () => {
    const first = await createWorkout('Push Day')
    await finishWorkout(first.id)
    const second = await createWorkout('Leg Day')
    expect(second.id).not.toBe(first.id)
    expect(second.name).toBe('Leg Day')
  })

  it('stays idempotent under concurrent calls, not just sequential ones', async () => {
    const [a, b] = await Promise.all([createWorkout('Push Day'), createWorkout('Leg Day')])
    expect(a.id).toBe(b.id)
    expect(await activeWorkoutCount()).toBe(1)
  })

  it('does not orphan sets when start is double-tapped', async () => {
    const [a] = await Promise.all([createWorkout('A'), createWorkout('B')])
    await addSet({
      workoutId: a.id, exerciseId: 'barbell-bench-press', exerciseOrder: 0,
      setIndex: 0, kind: 'working', weight: 80, reps: 8,
      durationSeconds: null, completed: true, notes: '',
    })
    const active = await getActiveWorkout()
    expect(active).toBeDefined()
    expect(await listSets(active!.id)).toHaveLength(1)
  })
})

describe('settings', () => {
  it('creates the singleton row with both fields null on first call', async () => {
    const s = await getSettings()
    expect(s.id).toBe('app')
    expect(s.seededAt).toBeNull()
    expect(s.cycleStartDate).toBeNull()
    expect(s.updatedAt).toBeGreaterThan(0)
    expect(s.deleted).toBe(false)
  })

  it('returns the same row on a second call rather than creating another', async () => {
    const first = await getSettings()
    const second = await getSettings()
    expect(second.id).toBe(first.id)
    expect(second.updatedAt).toBe(first.updatedAt)
  })

  it('patches only the given fields and bumps updatedAt', async () => {
    const before = await getSettings()
    await new Promise((r) => setTimeout(r, 2))
    await patchSettings({ seededAt: 123 })
    const after = await getSettings()
    expect(after.seededAt).toBe(123)
    expect(after.cycleStartDate).toBeNull()
    expect(after.updatedAt).toBeGreaterThan(before.updatedAt)
  })

  it('sets cycleStartDate independently of seededAt', async () => {
    await getSettings()
    await patchSettings({ cycleStartDate: '2026-08-06' })
    const after = await getSettings()
    expect(after.cycleStartDate).toBe('2026-08-06')
  })

  it('stays idempotent under concurrent first calls', async () => {
    const [a, b] = await Promise.all([getSettings(), getSettings()])
    expect(a.id).toBe(b.id)
  })
})

describe('getSettingsSnapshot', () => {
  it('returns undefined for a missing row, and creates nothing', async () => {
    expect(await getSettingsSnapshot()).toBeUndefined()

    // The contract that matters most here (see its doc comment): unlike
    // getSettings(), a snapshot read must never create the row. Reading it
    // back through the raw table, not just a second snapshot call, proves
    // that — a snapshot-only assertion would pass identically even if this
    // function were rewritten to delegate to getSettings(), which is
    // exactly the regression this test exists to block (that rewrite would
    // silently reintroduce the ReadOnlyError-inside-useLiveQuery bug).
    expect(await dbRef.settings.count()).toBe(0)
  })

  it('returns the real row once one exists, without needing to create it itself', async () => {
    await getSettings() // creates the row via the normal path
    const snapshot = await getSettingsSnapshot()
    expect(snapshot?.id).toBe('app')
    expect(snapshot?.cycleStartDate).toBeNull()
  })
})

describe('newId', () => {
  const UUID_V4 = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/

  it('produces a v4 uuid using the native API', () => {
    expect(newId()).toMatch(UUID_V4)
  })

  it('produces a v4 uuid when randomUUID is unavailable (insecure context)', () => {
    const original = Object.getOwnPropertyDescriptor(globalThis.crypto, 'randomUUID')
    Object.defineProperty(globalThis.crypto, 'randomUUID', {
      value: undefined, configurable: true, writable: true,
    })
    try {
      expect(typeof (globalThis.crypto as { randomUUID?: unknown }).randomUUID).toBe('undefined')
      expect(newId()).toMatch(UUID_V4)
    } finally {
      if (original) Object.defineProperty(globalThis.crypto, 'randomUUID', original)
      else delete (globalThis.crypto as { randomUUID?: unknown }).randomUUID
    }
  })

  it('does not collide across many calls in the fallback path', () => {
    const original = Object.getOwnPropertyDescriptor(globalThis.crypto, 'randomUUID')
    Object.defineProperty(globalThis.crypto, 'randomUUID', {
      value: undefined, configurable: true, writable: true,
    })
    try {
      const ids = new Set(Array.from({ length: 2000 }, () => newId()))
      expect(ids.size).toBe(2000)
    } finally {
      if (original) Object.defineProperty(globalThis.crypto, 'randomUUID', original)
      else delete (globalThis.crypto as { randomUUID?: unknown }).randomUUID
    }
  })
})
