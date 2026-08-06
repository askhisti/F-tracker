import { FitnessDB, db as defaultDb } from './schema'
import { SETTINGS_ID } from '../types'
import type { AppSettings, NewSet, SetLog, Workout } from '../types'

let db: FitnessDB = defaultDb
export function setDb(next: FitnessDB) { db = next }

/**
 * UUID v4.
 *
 * `crypto.randomUUID` is only available in SECURE CONTEXTS, so it is undefined
 * when the app is served over plain HTTP to a LAN address — which is exactly how
 * the app is reached from a phone during development. Without a fallback the very
 * first write throws, the enclosing Dexie transaction aborts, `start()` rejects,
 * and the app silently does nothing at all with no error shown.
 *
 * `crypto.getRandomValues` is NOT secure-context gated, so it works everywhere.
 */
export function newId(): string {
  if (typeof crypto.randomUUID === 'function') return crypto.randomUUID()

  const b = crypto.getRandomValues(new Uint8Array(16))
  b[6] = (b[6]! & 0x0f) | 0x40 // version 4
  b[8] = (b[8]! & 0x3f) | 0x80 // variant 10xx
  const hex = Array.from(b, (n) => n.toString(16).padStart(2, '0')).join('')
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`
}

const stamp = () => ({ updatedAt: Date.now(), deleted: false })

/**
 * Starts a workout. Idempotent AND atomic: if one is already active, returns
 * it rather than creating a second.
 *
 * The read and the write must share one transaction. A plain
 * check-then-act guard passes when calls are awaited in sequence but fails
 * under a double-tap, where two overlapping calls both observe "nothing
 * active" before either inserts — leaving two `active` rows, after which
 * getActiveWorkout() picks arbitrarily and one workout's sets become
 * invisible to the app while still sitting in the database.
 */
export async function createWorkout(name: string): Promise<Workout> {
  return db.transaction('rw', db.workouts, async () => {
    const rows = await db.workouts.where('status').equals('active').toArray()
    const existing = rows.find((w) => !w.deleted)
    if (existing) return existing

    const w: Workout = {
      id: newId(),
      name,
      startedAt: Date.now(),
      endedAt: null,
      status: 'active',
      notes: '',
      ...stamp(),
    }
    await db.workouts.add(w)
    return w
  })
}

export async function getActiveWorkout(): Promise<Workout | undefined> {
  const rows = await db.workouts.where('status').equals('active').toArray()
  return rows.find((w) => !w.deleted)
}

export async function finishWorkout(id: string): Promise<void> {
  await db.workouts.update(id, {
    status: 'completed',
    endedAt: Date.now(),
    updatedAt: Date.now(),
  })
}

export async function addSet(input: NewSet): Promise<SetLog> {
  const s: SetLog = {
    ...input,
    completedAt: input.completed ? Date.now() : null,
    id: newId(),
    ...stamp(),
  }
  await db.sets.add(s)
  return s
}

export async function updateSet(id: string, patch: Partial<SetLog>): Promise<void> {
  await db.sets.update(id, { ...patch, updatedAt: Date.now() })
}

/**
 * Switch rather than `db[table].update(...)` — indexing a union of two
 * differently-typed EntityTables does not narrow, and TypeScript rejects the
 * dynamic form under `strict`.
 */
export async function softDelete(
  table: 'workouts' | 'sets',
  id: string,
): Promise<void> {
  const patch = { deleted: true, updatedAt: Date.now() }
  if (table === 'workouts') await db.workouts.update(id, patch)
  else await db.sets.update(id, patch)
}

export async function listCompletedWorkouts(): Promise<Workout[]> {
  const rows = await db.workouts.where('status').equals('completed').toArray()
  return rows.filter((w) => !w.deleted).sort((a, b) => b.startedAt - a.startedAt)
}

export async function listSets(workoutId: string): Promise<SetLog[]> {
  const rows = await db.sets.where('workoutId').equals(workoutId).toArray()
  return rows
    .filter((s) => !s.deleted)
    .sort((a, b) => a.exerciseOrder - b.exerciseOrder || a.setIndex - b.setIndex)
}

/** Test/debug escape hatch — returns soft-deleted rows too. */
export async function rawGet(table: 'workouts' | 'sets', id: string) {
  return table === 'workouts' ? db.workouts.get(id) : db.sets.get(id)
}

/** Test/debug helper: how many workouts are currently `active` and not deleted. */
export async function activeWorkoutCount(): Promise<number> {
  const rows = await db.workouts.where('status').equals('active').toArray()
  return rows.filter((w) => !w.deleted).length
}

/**
 * Returns the singleton app-settings row, creating it (both fields `null`)
 * on first call. Same read-then-create-under-transaction shape as
 * `createWorkout`, so a double-tap can't create two rows under the fixed
 * `SETTINGS_ID` — the second `add` would collide on the primary key anyway,
 * but doing the check inside the transaction avoids that race entirely.
 */
export async function getSettings(): Promise<AppSettings> {
  return db.transaction('rw', db.settings, async () => {
    const existing = await db.settings.get(SETTINGS_ID)
    if (existing) return existing

    const s: AppSettings = {
      id: SETTINGS_ID,
      seededAt: null,
      cycleStartDate: null,
      ...stamp(),
    }
    await db.settings.add(s)
    return s
  })
}

export async function patchSettings(
  patch: Partial<Pick<AppSettings, 'seededAt' | 'cycleStartDate'>>,
): Promise<void> {
  await getSettings()
  await db.settings.update(SETTINGS_ID, { ...patch, updatedAt: Date.now() })
}
