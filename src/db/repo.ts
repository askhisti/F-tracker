import { FitnessDB, db as defaultDb } from './schema'
import { SETTINGS_ID } from '../types'
import type {
  AppSettings, DailyAction, DailyActionLog, NewSet, RepTarget, Routine, RoutineExercise,
  RoutineKind, SetLog, SystemColumns, Workout,
} from '../types'
import { regroupBySection } from '../engines/routineSections'
import { counts } from '../engines/volume'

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

// --- Settings defaults -------------------------------------------------------

/**
 * `barWeightKg`/`availablePlates`/`defaultRestSeconds` were added to
 * `AppSettings` without a Dexie version bump (unindexed fields on the
 * existing singleton — the same reasoning already verified for
 * `Workout.routineId`). Every settings row written before today lacks them,
 * so both `getSettings()` and `getSettingsSnapshot()` default them here, in
 * one place, rather than trusting every future caller to repeat `?? 20`
 * etc. The `??` below is live code, not dead defensiveness, even though the
 * `AppSettings` type claims these fields are always present: Dexie does not
 * validate stored shape against the TS type, so an old row really does come
 * back with these `undefined` at runtime.
 */
const DEFAULT_BAR_WEIGHT_KG = 20
const DEFAULT_AVAILABLE_PLATES: number[] = [25, 20, 15, 10, 5, 2.5, 1.25]
const DEFAULT_REST_SECONDS = 120

function withSettingsDefaults(row: AppSettings): AppSettings {
  return {
    ...row,
    barWeightKg: row.barWeightKg ?? DEFAULT_BAR_WEIGHT_KG,
    availablePlates: row.availablePlates ?? DEFAULT_AVAILABLE_PLATES,
    defaultRestSeconds: row.defaultRestSeconds ?? DEFAULT_REST_SECONDS,
  }
}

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
      routineId: null,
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

/**
 * The completed working sets of the most recent *other* workout containing
 * this exercise, in `setIndex` order — the source for both the "last time"
 * reference and this task's pre-fill (spec §5.1).
 *
 * Filtered with `counts()` (src/engines/volume.ts), the exact
 * completed/non-deleted/non-warm-up predicate `heaviestWeightByExercise`
 * already reuses — a warm-up must never pre-fill a working set, and an
 * uncompleted set is not something that happened, so it cannot be "last
 * time" either.
 *
 * "Most recent" is the workout whose own latest `completedAt` (among this
 * exercise's eligible sets) is greatest — not the workout's `startedAt` or
 * `endedAt`, and the candidate workout need not itself be finished
 * (`status === 'completed'`): the interface asks for "the most recent
 * *other* workout", and nothing here requires it to be closed out, only
 * that it isn't the CURRENT workout being excluded (`excludeWorkoutId`).
 * Excluding the current workout is what stops today's second set from
 * pre-filling off today's first — see this task's own brief for why that
 * would make the reference circular and meaningless.
 */
export async function lastSessionFor(
  exerciseId: string,
  excludeWorkoutId: string,
): Promise<SetLog[]> {
  const rows = await db.sets.where('exerciseId').equals(exerciseId).toArray()
  const eligible = rows.filter((s) => counts(s) && s.workoutId !== excludeWorkoutId)
  if (eligible.length === 0) return []

  const byWorkout = new Map<string, SetLog[]>()
  for (const s of eligible) {
    const group = byWorkout.get(s.workoutId)
    if (group) group.push(s)
    else byWorkout.set(s.workoutId, [s])
  }

  let bestWorkoutId: string | null = null
  let bestCompletedAt = -Infinity
  for (const [workoutId, group] of byWorkout) {
    const latest = Math.max(...group.map((s) => s.completedAt ?? 0))
    if (latest > bestCompletedAt) {
      bestCompletedAt = latest
      bestWorkoutId = workoutId
    }
  }

  return byWorkout.get(bestWorkoutId!)!.slice().sort((a, b) => a.setIndex - b.setIndex)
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
 *
 * **Do not call this from a `useLiveQuery` querier.** This always opens a
 * `'rw'` transaction (required for the create-on-first-call guarantee
 * above), and Dexie's `liveQuery` runs its querier under a read-only
 * tracking context that rejects any `'rw'` transaction with a
 * `ReadOnlyError` — a real bug this project shipped once, caught by
 * loading the app under `page.on('pageerror', ...)`. Use
 * `getSettingsSnapshot()` instead inside a live query; it's a plain read
 * and never creates the row.
 */
export async function getSettings(): Promise<AppSettings> {
  return db.transaction('rw', db.settings, async () => {
    const existing = await db.settings.get(SETTINGS_ID)
    if (existing) return withSettingsDefaults(existing)

    const s: AppSettings = {
      id: SETTINGS_ID,
      seededAt: null,
      cycleStartDate: null,
      barWeightKg: DEFAULT_BAR_WEIGHT_KG,
      availablePlates: DEFAULT_AVAILABLE_PLATES,
      defaultRestSeconds: DEFAULT_REST_SECONDS,
      ...stamp(),
    }
    await db.settings.add(s)
    return s
  })
}

/**
 * Validates before writing, not after: a stored `barWeightKg: 0` would make
 * the plate engine (Task 3) divide the whole target across plates and
 * produce nonsense for every subsequent read, not just this one write. So
 * this throws rather than clamping or silently ignoring the bad value —
 * every call site must `catch` it and surface an honest message, matching
 * this screen's own delete-error pattern.
 */
export async function patchSettings(
  patch: Partial<Pick<AppSettings, 'seededAt' | 'cycleStartDate' | 'barWeightKg' | 'availablePlates' | 'defaultRestSeconds'>>,
): Promise<void> {
  if (patch.barWeightKg !== undefined && !(patch.barWeightKg > 0)) {
    throw new Error('barWeightKg must be greater than 0')
  }
  if (patch.defaultRestSeconds !== undefined && !(patch.defaultRestSeconds > 0)) {
    throw new Error('defaultRestSeconds must be greater than 0')
  }
  if (patch.availablePlates !== undefined) {
    if (patch.availablePlates.length === 0 || patch.availablePlates.some((p) => !(p > 0))) {
      throw new Error('availablePlates must be a non-empty list of positive numbers')
    }
  }

  await getSettings()
  await db.settings.update(SETTINGS_ID, { ...patch, updatedAt: Date.now() })
}

/**
 * Read-only snapshot of the settings row — `undefined` if it doesn't exist
 * yet, and this NEVER creates it (see `getSettings()`'s own doc comment for
 * why that distinction matters inside a `useLiveQuery` querier). A missing
 * row here means exactly what `cycleStartDate: null` means to any caller:
 * the cycle isn't anchored yet.
 */
export async function getSettingsSnapshot(): Promise<AppSettings | undefined> {
  const row = await db.settings.get(SETTINGS_ID)
  return row ? withSettingsDefaults(row) : undefined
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
 * The authored rep target text and coaching note for each exercise in a
 * routine, keyed by exercise id. `repTargetText` is the verbatim authored
 * string — spec §2.1 forbids ever showing a parsed value to the user.
 *
 * A routine can list the same exercise twice; the first occurrence wins,
 * which matches the order the workout's set rows were created in.
 */
export async function routineTargetsFor(
  routineId: string | null | undefined,
): Promise<Map<string, { repTargetText: string; note: string }>> {
  const out = new Map<string, { repTargetText: string; note: string }>()
  if (!routineId) return out
  for (const ex of await listRoutineExercises(routineId)) {
    if (out.has(ex.exerciseId)) continue
    out.set(ex.exerciseId, { repTargetText: ex.repTarget.text, note: ex.note })
  }
  return out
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
 * history — only completed, non-deleted, non-warm-up sets with a positive
 * weight count. This is the single reusable implementation the Task 6 brief
 * requires: the routine list's load spine (F1) derives a routine's tier from
 * this map rather than duplicating a fourth ad-hoc "heaviest weight"
 * computation (three already exist across Today/History/Progress screens —
 * `src/engines/volume.ts`'s `counts()`, and the screens that mirror it — and
 * all three exclude `kind === 'warmup'`). Without that exclusion here, a
 * heavy warm-up single could tint a routine's spine on a tier the same
 * session's working sets never reach on Today/History, two screens
 * disagreeing about the same lift.
 */
export async function heaviestWeightByExercise(): Promise<Map<string, number>> {
  const rows = await db.sets.toArray()
  const map = new Map<string, number>()
  for (const s of rows) {
    if (s.deleted || !s.completed || s.kind === 'warmup') continue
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

/**
 * The most recently *completed* exercise ids, newest first, de-duplicated.
 * Warm-ups count here — this answers "what have you touched lately", not
 * "how heavy", so the warm-up exclusion that applies to weight maps
 * (heaviestWeightByExercise) is deliberately not applied.
 */
export async function recentExerciseIds(limit: number): Promise<string[]> {
  const rows = (await db.sets.toArray())
    .filter((s) => !s.deleted && s.completed && s.completedAt !== null)
    .sort((a, b) => (b.completedAt ?? 0) - (a.completedAt ?? 0))
  const out: string[] = []
  for (const s of rows) {
    if (!out.includes(s.exerciseId)) out.push(s.exerciseId)
    if (out.length === limit) break
  }
  return out
}

// --- Today / cycle (Task 7) --------------------------------------------------

/**
 * Starts a workout pre-populated from a routine's exercises: one set row per
 * `targetSets`, per exercise, each pre-filled (spec §5.1) from that
 * exercise's own `lastSessionFor` history, matched by `setIndex` — row 0
 * from history's set 0, row 1 from set 1, and so on. This is this app's
 * primary path into a workout (the user's whole programme runs through
 * routines, per Task 2's fix-round finding), so leaving every field `null`
 * here — as an earlier version of this function did — left the "last time"
 * reference sitting right above an empty box the user had to retype anyway.
 *
 * **When last time had fewer sets than this routine prescribes**, the
 * surplus rows are left empty (`seed` is `undefined` past the history
 * array's end, and `?? null` takes over) rather than repeating the final
 * historical value across them — repeating would assert a rep/weight for a
 * set the user has not actually done at that position, which is exactly the
 * kind of fabricated history this feature must never produce. This mirrors
 * the picker flow's own choice (`WorkoutScreen.pick()`), for the same
 * reason.
 *
 * Every row is still created `completed: false` regardless of what the
 * historical set had — pre-fill is a starting point, never a claim the set
 * already happened.
 *
 * `lastSessionFor` is called HERE, inside this transaction, rather than
 * before it (reading the history, then passing values in): `db.sets` is
 * already one of this transaction's tables, so the call joins the ambient
 * transaction via Dexie's zone tracking instead of opening a second one —
 * and reading inside the transaction (not before it starts) is what closes
 * the race a concurrent write to `sets` could otherwise open between the
 * read and this transaction's own inserts.
 *
 * `exerciseOrder` is the exercise's ARRAY INDEX in what `listRoutineExercises`
 * returns, deliberately not its stored `sortOrder` — see that function's own
 * doc comment. For a routine whose stored order violates the section-grouping
 * invariant, the two disagree, and the array index is what the user actually
 * saw on the Routines screen; pre-populating from the raw field would shuffle
 * the exercises relative to the display the user just looked at.
 *
 * Idempotent AND atomic, exactly like `createWorkout`: the read of "is a
 * workout already active" and every insert (the workout row and all its set
 * rows) share one Dexie transaction, so a double-tap on `start-routine`
 * cannot create two workouts, and a failure partway through cannot leave a
 * workout with only some of its sets. If a workout is already active, the
 * existing one is returned untouched rather than adding a second — the
 * caller (Today) is responsible for not offering this action in that state.
 */
export async function startWorkoutFromRoutine(routine: Routine): Promise<Workout> {
  return db.transaction('rw', [db.workouts, db.routineExercises, db.sets], async () => {
    const rows = await db.workouts.where('status').equals('active').toArray()
    const existing = rows.find((w) => !w.deleted)
    if (existing) return existing

    const exercises = await listRoutineExercises(routine.id)

    const w: Workout = {
      id: newId(),
      name: routine.name,
      startedAt: Date.now(),
      endedAt: null,
      status: 'active',
      notes: '',
      routineId: routine.id,
      ...stamp(),
    }
    await db.workouts.add(w)

    for (const [exerciseOrder, ex] of exercises.entries()) {
      const history = await lastSessionFor(ex.exerciseId, w.id)
      for (let setIndex = 0; setIndex < ex.targetSets; setIndex++) {
        const seed = history[setIndex]
        const s: SetLog = {
          id: newId(),
          workoutId: w.id,
          exerciseId: ex.exerciseId,
          exerciseOrder,
          setIndex,
          kind: 'working',
          weight: seed?.weight ?? null,
          reps: seed?.reps ?? null,
          durationSeconds: seed?.durationSeconds ?? null,
          completed: false,
          completedAt: null,
          notes: '',
          ...stamp(),
        }
        await db.sets.add(s)
      }
    }

    return w
  })
}

/** Non-deleted daily actions (both scopes), ordered by `sortOrder`. */
export async function listDailyActions(): Promise<DailyAction[]> {
  const rows = await db.dailyActions.toArray()
  return rows.filter((a) => !a.deleted).sort((a, b) => a.sortOrder - b.sortOrder)
}

/** Every (non-deleted) completion log for one local calendar date. */
export async function listDailyActionLogsForDate(date: string): Promise<DailyActionLog[]> {
  const rows = await db.dailyActionLogs.where('date').equals(date).toArray()
  return rows.filter((l) => !l.deleted)
}

/**
 * Flips one action's completion for one date. Upsert, not append: the
 * `[actionId+date]` compound index exists exactly so this can look up
 * "is there already a row for this action on this date" before deciding
 * whether to insert or update, guaranteeing exactly one row per
 * (actionId, date) no matter how many times it is toggled.
 *
 * The read-then-write is wrapped in one transaction on `dailyActionLogs`,
 * the same shape as `createWorkout`'s at-most-one-active-workout guarantee:
 * without it, two overlapping toggles (a double-tap on the checkbox) could
 * both observe "no row yet" and each insert one, leaving two rows for the
 * same (actionId, date) — the index is not declared unique, so nothing else
 * would stop that.
 */
export async function toggleDailyAction(actionId: string, date: string): Promise<void> {
  await db.transaction('rw', db.dailyActionLogs, async () => {
    const existing = await db.dailyActionLogs
      .where('[actionId+date]').equals([actionId, date]).first()

    if (existing) {
      await db.dailyActionLogs.update(existing.id, { done: !existing.done, updatedAt: Date.now() })
    } else {
      const row: DailyActionLog = { id: newId(), actionId, date, done: true, ...stamp() }
      await db.dailyActionLogs.add(row)
    }
  })
}

// --- Delete all data (Settings' danger zone) --------------------------------

/**
 * Soft-deletes every not-yet-deleted row of one table — the same one-line
 * shape `softDelete`/`softDeleteRoutine` already use, generalised so
 * `wipeAllData` doesn't need a sixth hand-written copy of it.
 *
 * Takes the raw rows and an updater callback rather than the `EntityTable`
 * itself: `table.update(row.id, patch)` fails to typecheck for a generic
 * `T extends SystemColumns` under `strict` — Dexie's `update()` wants
 * `T[' id']` exactly, and TS can't prove a bare `string` (what `row.id`
 * widens to through the generic) satisfies that for an unresolved `T`, even
 * though every concrete table's `id` really is a `string`. Threading the
 * update call itself through as a parameter sidesteps needing that proof.
 */
async function softDeleteAll<T extends SystemColumns>(
  rows: readonly T[],
  update: (id: string, patch: { deleted: true; updatedAt: number }) => Promise<unknown>,
): Promise<void> {
  const now = Date.now()
  for (const row of rows) {
    if (!row.deleted) await update(row.id, { deleted: true, updatedAt: now })
  }
}

/**
 * Settings' "Delete all data" — the app's only escape hatch (see
 * `ErrorBoundary`'s and `AppShell`'s own doc comments for why that matters:
 * navigation is kept outside the error boundary specifically so this stays
 * reachable even while a screen is crashing).
 *
 * Before this function existed, the escape hatch could only wipe `workouts`
 * and `sets` — Plan 2a's five new tables (`routines`, `routineExercises`,
 * `dailyActions`, `dailyActionLogs`, and the `settings` row itself) were
 * untouchable from here. Concretely: the e2e error-boundary test corrupts
 * `settings.cycleStartDate` into a number, which nothing else in the app can
 * clear — so a user who hit that crash and used "Delete all data" would
 * reload straight back into the same crash, forever, with no recourse short
 * of clearing site storage from the browser's own settings.
 *
 * Soft deletes only for every row table, matching `softDelete` /
 * `softDeleteRoutine` — this app never hard-deletes. `settings` is
 * different: there is exactly one row, at the fixed `SETTINGS_ID`, so
 * "deleting" it would just mean `getSettings()` recreating it identically
 * on the next read. A field reset — `seededAt`/`cycleStartDate` back to
 * `null` — is the honest description of what happens, and it is also what
 * makes the escape hatch actually work: `seedIfEmpty` (src/db/seed.ts) only
 * counts LIVE routines for its "routines empty" guard clause, precisely so
 * that resetting `seededAt` here, combined with soft-deleting every routine,
 * makes the very next launch re-seed the programme cleanly — see that
 * function's own doc comment.
 *
 * One transaction across every table, the same shape `seedIfEmpty` and
 * `saveRoutine` already use: a reload that lands mid-wipe must never see
 * some tables cleared and others not, which would leave the app in a state
 * no code path was ever meant to produce.
 */
export async function wipeAllData(): Promise<void> {
  await db.transaction(
    'rw',
    [db.workouts, db.sets, db.routines, db.routineExercises, db.dailyActions, db.dailyActionLogs, db.settings],
    async () => {
      await softDeleteAll(await db.workouts.toArray(), (id, patch) => db.workouts.update(id, patch))
      await softDeleteAll(await db.sets.toArray(), (id, patch) => db.sets.update(id, patch))
      await softDeleteAll(await db.routines.toArray(), (id, patch) => db.routines.update(id, patch))
      await softDeleteAll(await db.routineExercises.toArray(), (id, patch) => db.routineExercises.update(id, patch))
      await softDeleteAll(await db.dailyActions.toArray(), (id, patch) => db.dailyActions.update(id, patch))
      await softDeleteAll(await db.dailyActionLogs.toArray(), (id, patch) => db.dailyActionLogs.update(id, patch))

      const existing = await db.settings.get(SETTINGS_ID)
      if (existing) {
        await db.settings.update(SETTINGS_ID, { seededAt: null, cycleStartDate: null, updatedAt: Date.now() })
      }
    },
  )
}
