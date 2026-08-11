import 'fake-indexeddb/auto'
import { readFileSync } from 'node:fs'
import { describe, it, expect, beforeEach } from 'vitest'
import { FitnessDB } from '../src/db/schema'
import { setDb as setRepoDb, getSettings, patchSettings } from '../src/db/repo'
import { setDb as setSeedDb, seedIfEmpty } from '../src/db/seed'
import { exerciseById } from '../src/lib/exercises'
import { ROUTINE_EXERCISE_MAP } from '../src/data/routineExerciseMap'
import type { Routine, RoutineExercise, RoutineKind } from '../src/types'

let db: FitnessDB
let dbCounter = 0

beforeEach(async () => {
  db = new FitnessDB(`test-seed-${dbCounter++}`)
  setRepoDb(db)
  setSeedDb(db)
  await db.open()
})

/** Only `softDelete`'s two known tables are typed; routines aren't among them,
 *  so this test-only helper flips `deleted` directly the same way. */
async function softDeleteRoutine(id: string): Promise<void> {
  await db.routines.update(id, { deleted: true, updatedAt: Date.now() })
}

/** Test-only helper: inserts one bare routine row directly, bypassing
 *  seedIfEmpty entirely — used to hand-set "routines non-empty" without
 *  also setting seededAt, so the two guard clauses can be tested in
 *  isolation from each other. */
async function insertBareRoutine(): Promise<void> {
  const row: Routine = {
    id: 'hand-inserted-routine',
    name: 'Hand-Inserted',
    subtitle: null,
    kind: 'training',
    estimatedMinutes: null,
    cycleDay: null,
    sortOrder: 0,
    updatedAt: Date.now(),
    deleted: false,
  }
  await db.routines.add(row)
}

const bySortOrder = <T extends { sortOrder: number }>(rows: T[]) =>
  [...rows].sort((a, b) => a.sortOrder - b.sortOrder)

describe('seedIfEmpty', () => {
  it('inserts 6 routines, 40 routine exercises, and 7 daily actions', async () => {
    await seedIfEmpty()
    expect(await db.routines.count()).toBe(6)
    expect(await db.routineExercises.count()).toBe(40)
    expect(await db.dailyActions.count()).toBe(7)
  })

  it('stamps seededAt and anchors cycleStartDate to a local YYYY-MM-DD', async () => {
    await seedIfEmpty()
    const settings = await getSettings()
    expect(settings.seededAt).not.toBeNull()
    expect(settings.cycleStartDate).toMatch(/^\d{4}-\d{2}-\d{2}$/)
  })

  it('seeding twice inserts once (sequential calls)', async () => {
    await seedIfEmpty()
    await seedIfEmpty()
    expect(await db.routines.count()).toBe(6)
    expect(await db.routineExercises.count()).toBe(40)
    expect(await db.dailyActions.count()).toBe(7)
  })

  // The concurrency test must use genuinely overlapping calls (Promise.all),
  // not sequential awaits — createWorkout's double-insert bug (src/db/repo.ts)
  // passed under sequential calls and only failed under real overlap, which is
  // why seedIfEmpty runs the guard read and every insert inside one transaction.
  it('stays idempotent under concurrent calls, not just sequential ones', async () => {
    await Promise.all([seedIfEmpty(), seedIfEmpty()])
    expect(await db.routines.count()).toBe(6)
    expect(await db.routineExercises.count()).toBe(40)
    expect(await db.dailyActions.count()).toBe(7)
  })

  it('does not resurrect routines after seeding, deleting all of them, then seeding again', async () => {
    await seedIfEmpty()
    const all = await db.routines.toArray()
    for (const r of all) await softDeleteRoutine(r.id)

    await seedIfEmpty()

    const rows = await db.routines.toArray()
    expect(rows).toHaveLength(6) // soft-deleted rows remain — table is not "empty"
    expect(rows.every((r) => r.deleted)).toBe(true) // none resurrected as live rows
  })

  // The guard is `settings.seededAt unset AND routines empty` — both clauses
  // must independently block seeding. The two tests above only ever run with
  // seededAt already stamped by a prior seedIfEmpty() call, so neither one
  // actually exercises the `routineCount > 0` clause on its own: deleting
  // ROUTINE_COUNT's guard entirely would still pass them. These two tests
  // hand-set each half of the guard state without going through
  // seedIfEmpty(), so each clause is pinned independently.
  it('does not seed when routines is non-empty but seededAt is still null', async () => {
    await insertBareRoutine()
    expect((await getSettings()).seededAt).toBeNull()

    await seedIfEmpty()

    expect(await db.routines.count()).toBe(1) // still just the hand-inserted row
    expect(await db.routineExercises.count()).toBe(0)
    expect(await db.dailyActions.count()).toBe(0)
    expect((await getSettings()).seededAt).toBeNull() // guard returned before patchSettings
  })

  it('does not seed when seededAt is set but routines is empty', async () => {
    await patchSettings({ seededAt: Date.now() })
    expect(await db.routines.count()).toBe(0)

    await seedIfEmpty()

    expect(await db.routines.count()).toBe(0)
    expect(await db.routineExercises.count()).toBe(0)
    expect(await db.dailyActions.count()).toBe(0)
  })

  // Finding 3 (final review): "Delete all data" must soft-delete every
  // routine (matching this app's never-hard-delete pattern) AND reset
  // seededAt to null, and the combination of those two must make the next
  // launch re-seed cleanly. This is the one guard behaviour that makes that
  // possible: "routines empty" is evaluated over LIVE rows only, so a table
  // full of soft-deleted rows still reads as empty once seededAt is also
  // cleared. Without this, `wipeAllData` could never be soft-delete-only —
  // it would need a real hard delete of the routines table to ever unblock
  // reseeding, contradicting the pattern every other delete in this app follows.
  it('re-seeds after every routine is soft-deleted AND seededAt is reset to null — the exact state "Delete all data" leaves behind', async () => {
    await seedIfEmpty()
    const all = await db.routines.toArray()
    for (const r of all) await softDeleteRoutine(r.id)
    await patchSettings({ seededAt: null, cycleStartDate: null })

    await seedIfEmpty()

    const rows = await db.routines.toArray()
    // 6 old soft-deleted rows + 6 freshly re-seeded live ones.
    expect(rows).toHaveLength(12)
    expect(rows.filter((r) => !r.deleted)).toHaveLength(6)
    expect(await db.routineExercises.count()).toBeGreaterThan(0)
    const settings = await getSettings()
    expect(settings.seededAt).not.toBeNull()
  })

  describe('routine content', () => {
    const expected: Array<{
      cycleDay: number
      name: string
      subtitle: string
      kind: RoutineKind
      estimatedMinutes: number | null
      exerciseCount: number
    }> = [
      { cycleDay: 1, name: 'Lower A', subtitle: 'Squat focus', kind: 'training', estimatedMinutes: 55, exerciseCount: 9 },
      { cycleDay: 2, name: 'Upper A', subtitle: 'Push primary', kind: 'training', estimatedMinutes: 58, exerciseCount: 10 },
      { cycleDay: 3, name: 'Rest', subtitle: 'Mobility and walking', kind: 'rest', estimatedMinutes: null, exerciseCount: 0 },
      { cycleDay: 4, name: 'Lower B', subtitle: 'Hinge focus', kind: 'training', estimatedMinutes: 60, exerciseCount: 11 },
      { cycleDay: 5, name: 'Upper B', subtitle: 'Pull primary', kind: 'training', estimatedMinutes: 58, exerciseCount: 10 },
      { cycleDay: 6, name: 'Rest', subtitle: 'Mobility and walking', kind: 'rest', estimatedMinutes: null, exerciseCount: 0 },
    ]

    let routines: Routine[]
    let exercises: RoutineExercise[]

    beforeEach(async () => {
      await seedIfEmpty()
      routines = await db.routines.toArray()
      exercises = await db.routineExercises.toArray()
    })

    it('has all 6 routines with the exact cycleDay/name/subtitle/kind/estimatedMinutes and exercise counts', () => {
      // Keyed on cycleDay, never name — both rest days share the name "Rest".
      for (const e of expected) {
        const routine = routines.find((r) => r.cycleDay === e.cycleDay)
        expect(routine, `routine for cycleDay ${e.cycleDay}`).toBeDefined()
        expect(routine!.name).toBe(e.name)
        expect(routine!.subtitle).toBe(e.subtitle)
        expect(routine!.kind).toBe(e.kind)
        expect(routine!.estimatedMinutes).toBe(e.estimatedMinutes)

        const count = exercises.filter((ex) => ex.routineId === routine!.id).length
        expect(count, `exercise count for cycleDay ${e.cycleDay}`).toBe(e.exerciseCount)
      }
    })

    it('gives both rest days kind "rest" and zero routine exercises', () => {
      const restDays = routines.filter((r) => r.kind === 'rest')
      expect(restDays).toHaveLength(2)
      expect(restDays.map((r) => r.cycleDay).sort()).toEqual([3, 6])
      for (const r of restDays) {
        expect(exercises.filter((ex) => ex.routineId === r.id)).toHaveLength(0)
      }
    })

    it('every routineExercise.exerciseId resolves via exerciseById — no dangling id', () => {
      const dangling = exercises.filter((ex) => !exerciseById(ex.exerciseId))
      expect(dangling.map((ex) => ex.exerciseId)).toEqual([])
    })

    it('gives the two compound-name notes their alternativeNote, and a non-compound note none', () => {
      const barbellCurl = exercises.find((ex) => ex.note.startsWith('3-second negative on the way down.'))
      expect(barbellCurl?.note).toBe('3-second negative on the way down. Dumbbells work equally well.')

      const pullUps = exercises.find((ex) => ex.note.startsWith('Heavy. 3 min rest. Add weight when bodyweight pull-ups are easy.'))
      expect(pullUps?.note).toBe('Heavy. 3 min rest. Add weight when bodyweight pull-ups are easy. Lat pulldown is an acceptable substitute.')

      // Non-compound: Back Squat's note must NOT have anything appended.
      const backSquat = exercises.find((ex) => ex.note.startsWith('Heavy. Full depth. 3 min rest.'))
      expect(backSquat?.note).toBe('Heavy. Full depth. 3 min rest.')
    })
  })

  describe('verbatim transcription against legacy-ios/WorkoutPlan.swift', () => {
    // Read at test time, not compared against a hardcoded copy — a hardcoded
    // expectation only proves internal consistency, not fidelity to the source.
    const source = readFileSync('legacy-ios/WorkoutPlan.swift', 'utf-8')

    function sourceNote(exerciseName: string): string {
      const escaped = exerciseName.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
      const re = new RegExp(`ExerciseTemplate\\(name:\\s*"${escaped}"[^\\n]*?notes:\\s*"([^"]*)"`)
      const match = re.exec(source)
      if (!match) throw new Error(`Could not find notes for "${exerciseName}" in source`)
      return match[1]!
    }

    it('spot-checks three coaching notes byte-for-byte against the source (base note, before any alternativeNote append)', async () => {
      await seedIfEmpty()
      const exercises = await db.routineExercises.toArray()

      // "Key for descent." — Eccentric Step-Down (Knee Prehab).
      const stepDown = exercises.find((ex) => ex.note.includes('Key for descent.'))
      expect(stepDown?.note).toBe(sourceNote('Eccentric Step-Down'))

      // "Reduces medial knee load." — Clamshells with Band (Knee Prehab).
      const clamshells = exercises.find((ex) => ex.note.includes('Reduces medial knee load.'))
      expect(clamshells?.note).toBe(sourceNote('Clamshells with Band'))

      // "Upper trap support for backpack load." — DB Shrugs.
      const shrugs = exercises.find((ex) => ex.note.includes('Upper trap support for backpack load.'))
      expect(shrugs?.note).toBe(sourceNote('DB Shrugs'))
    })

    it("every seeded repTarget.text, section and note (pre-alternativeNote) equals the source's 40 exercises, in order", async () => {
      await seedIfEmpty()
      const routines = bySortOrder(await db.routines.toArray())
      const exercises = await db.routineExercises.toArray()

      // Derived from the map itself (not hardcoded a second time): the
      // single space + alternativeNote suffix seed.ts appends to the two
      // compound-name entries' notes.
      const alternativeNoteSuffixes = ROUTINE_EXERCISE_MAP
        .filter((m) => m.alternativeNote !== null)
        .map((m) => ` ${m.alternativeNote}`)

      function stripAlternativeNote(note: string): string {
        const suffix = alternativeNoteSuffixes.find((s) => note.endsWith(s))
        return suffix ? note.slice(0, -suffix.length) : note
      }

      // A single field per exercise, in routine-then-sortOrder order — the
      // same order a whole-file top-to-bottom regex scan of the source
      // produces, since WorkoutTemplate blocks appear in cycleDay order and
      // ExerciseTemplate entries within each appear in source order.
      const seeded = routines.flatMap((r) =>
        bySortOrder(exercises.filter((ex) => ex.routineId === r.id)).map((ex) => ({
          targetReps: ex.repTarget.text,
          section: ex.section,
          // Strip the appended alternativeNote (present on exactly the two
          // compound-name entries) before comparing to the source's own
          // `notes:` string, which never contains it.
          note: stripAlternativeNote(ex.note),
        })),
      )

      // One pass per ExerciseTemplate occurrence, capturing its optional
      // `section` and its `targetReps`/`notes` strings together so all three
      // stay aligned to the same exercise.
      const exerciseRe =
        /ExerciseTemplate\(name:\s*"[^"]*"(?:,\s*section:\s*"([^"]*)")?,\s*targetSets:\s*\d+,\s*targetReps:\s*"([^"]*)",\s*notes:\s*"([^"]*)"\)/g
      const fromSource = Array.from(source.matchAll(exerciseRe)).map((m) => ({
        section: m[1] ?? null,
        targetReps: m[2]!,
        note: m[3]!,
      }))

      expect(seeded).toHaveLength(40)
      expect(fromSource).toHaveLength(40)
      expect(seeded).toEqual(fromSource)
    })
  })

  describe('daily actions, verbatim against legacy-ios/WorkoutPlan.swift', () => {
    const source = readFileSync('legacy-ios/WorkoutPlan.swift', 'utf-8')

    function parseActionsBlock(constName: string): Array<{ title: string; detail: string }> {
      const blockRe = new RegExp(`${constName}\\s*=\\s*\\[([\\s\\S]*?)\\]`)
      const block = blockRe.exec(source)
      if (!block) throw new Error(`could not find block ${constName} in source`)
      const actionRe = /DailyAction\(title:\s*"([^"]*)",\s*detail:\s*"([^"]*)"\)/g
      return Array.from(block[1]!.matchAll(actionRe)).map((m) => ({ title: m[1]!, detail: m[2]! }))
    }

    it('seeds exactly the 4 daily + 3 restDay actions, titles and details verbatim, in source order', async () => {
      await seedIfEmpty()
      const actions = await db.dailyActions.toArray()

      const daily = bySortOrder(actions.filter((a) => a.scope === 'daily'))
      const restDay = bySortOrder(actions.filter((a) => a.scope === 'restDay'))
      expect(daily).toHaveLength(4)
      expect(restDay).toHaveLength(3)
      expect(actions).toHaveLength(7)

      const sourceDaily = parseActionsBlock('dailyNonNegotiables')
      const sourceRestDay = parseActionsBlock('restDayActions')
      expect(sourceDaily).toHaveLength(4)
      expect(sourceRestDay).toHaveLength(3)

      expect(daily.map((a) => ({ title: a.title, detail: a.detail }))).toEqual(sourceDaily)
      expect(restDay.map((a) => ({ title: a.title, detail: a.detail }))).toEqual(sourceRestDay)
    })
  })
})
