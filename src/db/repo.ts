import { FitnessDB, db as defaultDb } from './schema'
import { SETTINGS_ID } from '../types'
import type {
  AppSettings, NewSet, RepTarget, Routine, RoutineExercise, RoutineKind, SetLog, Workout,
} from '../types'
import { regroupBySection } from '../engines/routineSections'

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

// --- Routines (Task 6) -----------------------------------------------------

export async function listRoutines(): Promise<Routine[]> {
  const rows = await db.routines.toArray()
  return rows.filter((r) => !r.deleted).sort((a, b) => a.sortOrder - b.sortOrder)
}

export async function getRoutine(id: string): Promise<Routine | undefined> {
  const r = await db.routines.get(id)
  return r && !r.deleted ? r : undefined
}

/**
 * Storage-boundary guarantee (Task 6 review round 3): every reader gets a
 * section-grouping-honest order — every section's members contiguous,
 * blank ("ungrouped") entries forming a single run at the head — no
 * matter what the stored `sortOrder` says. `saveRoutine` is the only
 * write path today and already enforces this, so no violating data
 * exists yet. But it stops being hypothetical once Plan 4's Google
 * Sheets sync can write a routine's exercises directly, bypassing this
 * screen and `saveRoutine` both — the same class of gap the plan already
 * records for `createWorkout`'s at-most-one-active guarantee being local
 * only.
 *
 * Repair only, never a rewrite: `regroupBySection` is applied to what's
 * returned, not written back. A read must never silently mutate stored
 * data — if the repaired order should stick, that happens the ordinary
 * way, by the caller saving.
 */
export async function listRoutineExercises(routineId: string): Promise<RoutineExercise[]> {
  const rows = await db.routineExercises.where('routineId').equals(routineId).toArray()
  const sorted = rows.filter((e) => !e.deleted).sort((a, b) => a.sortOrder - b.sortOrder)
  return regroupBySection(sorted)
}

/**
 * Cascading soft-delete: the routine and every (currently non-deleted)
 * routineExercise row that belongs to it. Never a hard delete — matching
 * the rest of this file — and both writes share one transaction so a
 * routine can never be observed as deleted while its exercise rows are not
 * (or vice versa).
 */
export async function softDeleteRoutine(id: string): Promise<void> {
  await db.transaction('rw', [db.routines, db.routineExercises], async () => {
    const now = Date.now()
    await db.routines.update(id, { deleted: true, updatedAt: now })
    const rows = await db.routineExercises.where('routineId').equals(id).toArray()
    for (const row of rows) {
      if (!row.deleted) await db.routineExercises.update(row.id, { deleted: true, updatedAt: now })
    }
  })
}

export interface RoutineFields {
  name: string
  subtitle: string | null
  kind: RoutineKind
  estimatedMinutes: number | null
}

/**
 * One exercise slot as the edit screen hands it back: `id: null` means it
 * was added in this editing session and has no row yet; a real id means an
 * existing routineExercise being kept (possibly edited/reordered).
 */
export interface RoutineExerciseInput {
  id: string | null
  exerciseId: string
  targetSets: number
  repTarget: RepTarget
  section: string | null
  note: string
}

/**
 * Saves a routine and its full exercise list in one transaction — the
 * screen hands over its whole draft rather than issuing per-field writes,
 * because the edit screen holds unsaved changes locally (per the Task 6
 * controller ruling: cancel discards, only Save persists).
 *
 * `routineId === null` creates a new standalone routine (`cycleDay: null`,
 * appended after the current max `sortOrder`); otherwise the existing
 * routine's fields are updated in place.
 *
 * The exercise list is reconciled against whatever currently exists for
 * this routine: any existing row whose id is not present in `exercises` is
 * soft-deleted; every entry in `exercises` is written with its array index
 * as the new `sortOrder`, either updating its existing row (`id` set) or
 * inserting a new one (`id: null`). This lets the screen represent add /
 * remove / edit / reorder uniformly as "the current list", rather than the
 * repo tracking each mutation kind separately.
 */
export async function saveRoutine(
  routineId: string | null,
  fields: RoutineFields,
  exercises: RoutineExerciseInput[],
): Promise<string> {
  return db.transaction('rw', [db.routines, db.routineExercises], async () => {
    let id = routineId
    const now = Date.now()

    if (id === null) {
      const rows = await db.routines.toArray()
      const maxSort = rows.reduce((m, r) => Math.max(m, r.sortOrder), -1)
      const routine: Routine = {
        id: newId(),
        name: fields.name,
        subtitle: fields.subtitle,
        kind: fields.kind,
        estimatedMinutes: fields.estimatedMinutes,
        cycleDay: null,
        sortOrder: maxSort + 1,
        ...stamp(),
      }
      await db.routines.add(routine)
      id = routine.id
    } else {
      await db.routines.update(id, { ...fields, updatedAt: now })
    }

    const existing = await db.routineExercises.where('routineId').equals(id).toArray()
    const keptIds = new Set(exercises.map((e) => e.id).filter((x): x is string => x !== null))
    for (const row of existing) {
      if (!row.deleted && !keptIds.has(row.id)) {
        await db.routineExercises.update(row.id, { deleted: true, updatedAt: now })
      }
    }

    for (const [index, ex] of exercises.entries()) {
      if (ex.id !== null) {
        await db.routineExercises.update(ex.id, {
          exerciseId: ex.exerciseId,
          targetSets: ex.targetSets,
          repTarget: ex.repTarget,
          section: ex.section,
          note: ex.note,
          sortOrder: index,
          updatedAt: now,
        })
      } else {
        const row: RoutineExercise = {
          id: newId(),
          routineId: id,
          exerciseId: ex.exerciseId,
          sortOrder: index,
          targetSets: ex.targetSets,
          repTarget: ex.repTarget,
          section: ex.section,
          note: ex.note,
          ...stamp(),
        }
        await db.routineExercises.add(row)
      }
    }

    return id
  })
}

/**
 * The heaviest weight ever logged on each exercise, from real completed set
 * history — only completed, non-deleted sets with a positive weight count.
 * This is the single reusable implementation the Task 6 brief requires: the
 * routine list's load spine (F1) derives a routine's tier from this map
 * rather than duplicating a fourth ad-hoc "heaviest weight" computation
 * (three already exist across Today/History/Progress screens).
 */
export async function heaviestWeightByExercise(): Promise<Map<string, number>> {
  const rows = await db.sets.toArray()
  const map = new Map<string, number>()
  for (const s of rows) {
    if (s.deleted || !s.completed) continue
    if (s.weight === null || !Number.isFinite(s.weight) || s.weight <= 0) continue
    const current = map.get(s.exerciseId)
    if (current === undefined || s.weight > current) map.set(s.exerciseId, s.weight)
  }
  return map
}

/**
 * Ruling B's exact reduction (F1): a routine's own heaviest logged weight,
 * restricted to its own exercises — never another routine's, never an
 * aggregate. Pure and synchronous (both inputs are already in hand by the
 * time a screen needs this) so it has direct unit coverage independent of
 * fake-indexeddb, rather than living only as private logic inside
 * `RoutinesScreen`, which is how a wrong mapping could previously have
 * shipped with only a "does a spine render" test to catch it.
 */
export function heaviestWeightForRoutine(
  exercises: readonly Pick<RoutineExercise, 'exerciseId'>[],
  weights: ReadonlyMap<string, number>,
): number | null {
  let heaviest: number | null = null
  for (const ex of exercises) {
    const w = weights.get(ex.exerciseId)
    if (w !== undefined && (heaviest === null || w > heaviest)) heaviest = w
  }
  return heaviest
}
