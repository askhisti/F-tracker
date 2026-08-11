import { FitnessDB, db as defaultDb } from './schema'
import { newId, getSettings, patchSettings } from './repo'
import type { Routine, RoutineExercise, DailyAction } from '../types'
import {
  DEFAULT_ROUTINES, DAILY_ACTIONS, REST_DAY_ACTIONS,
} from '../data/defaultProgramme'
import { ROUTINE_EXERCISE_MAP, resolveSourceName } from '../data/routineExerciseMap'
import { parseRepTarget } from '../engines/repTarget'

let db: FitnessDB = defaultDb
export function setDb(next: FitnessDB) { db = next }

const stamp = () => ({ updatedAt: Date.now(), deleted: false })

/**
 * Local (not UTC) 'YYYY-MM-DD', matching AppSettings.cycleStartDate /
 * DailyActionLog.date. Exported: this is the repo's only local-date
 * formatter, and Task 5's cycle maths and dailyActionLogs.date both need
 * exactly this — not a second, subtly different copy.
 */
export function todayLocal(): string {
  const d = new Date()
  const y = d.getFullYear()
  const m = String(d.getMonth() + 1).padStart(2, '0')
  const day = String(d.getDate()).padStart(2, '0')
  return `${y}-${m}-${day}`
}

const alternativeNoteBySource = new Map(
  ROUTINE_EXERCISE_MAP.map((m) => [m.source, m.alternativeNote]),
)

/**
 * Seeds the user's authored 6-day programme (legacy-ios/WorkoutPlan.swift)
 * on first run only.
 *
 * Guard: both `settings.seededAt` unset AND `routines` empty must hold.
 * Either alone is wrong — the stamp alone would refuse to re-seed a
 * genuinely fresh install after a full delete (routines table empty, but a
 * stale non-null seededAt was never cleared); the emptiness check alone
 * would resurrect routines the user soft-deleted (their rows stay in the
 * table, so it is not "empty", which is exactly what stops resurrection).
 *
 * "Empty" here means no LIVE (non-deleted) routine, not zero rows total —
 * deliberately, so that `wipeAllData` (src/db/repo.ts, Settings' "Delete
 * all data") can soft-delete every routine, matching this app's never-hard-
 * delete pattern, and still get a clean re-seed on the very next launch
 * once it also resets `seededAt` to null. That combination is exactly what
 * distinguishes an intentional full wipe from an ordinary one-at-a-time
 * routine deletion: deleting routines individually through the edit screen
 * never touches `seededAt`, so it stays non-null and the guard's first
 * clause alone keeps blocking a reseed — nothing is ever resurrected by
 * this looser emptiness check on its own.
 *
 * The guard read and every insert run inside one Dexie transaction so two
 * overlapping calls cannot both observe "not yet seeded" and each insert a
 * copy — the same non-transactional check-then-write bug `createWorkout`
 * (src/db/repo.ts) already shipped and fixed once.
 */
export async function seedIfEmpty(): Promise<void> {
  await db.transaction(
    'rw',
    [db.routines, db.routineExercises, db.dailyActions, db.settings],
    async () => {
      const settings = await getSettings()
      const routines = await db.routines.toArray()
      const liveRoutineCount = routines.filter((r) => !r.deleted).length
      if (settings.seededAt !== null || liveRoutineCount > 0) return

      for (const [routineIndex, routine] of DEFAULT_ROUTINES.entries()) {
        const routineId = newId()
        const routineRow: Routine = {
          id: routineId,
          name: routine.name,
          subtitle: routine.subtitle,
          kind: routine.kind,
          estimatedMinutes: routine.estimatedMinutes,
          cycleDay: routine.cycleDay,
          sortOrder: routineIndex,
          ...stamp(),
        }
        await db.routines.add(routineRow)

        for (const [exerciseIndex, exercise] of routine.exercises.entries()) {
          const alternativeNote = alternativeNoteBySource.get(exercise.name) ?? null
          const note = alternativeNote ? `${exercise.notes} ${alternativeNote}` : exercise.notes

          const exerciseRow: RoutineExercise = {
            id: newId(),
            routineId,
            exerciseId: resolveSourceName(exercise.name),
            sortOrder: exerciseIndex,
            targetSets: exercise.targetSets,
            repTarget: parseRepTarget(exercise.targetReps),
            section: exercise.section,
            note,
            ...stamp(),
          }
          await db.routineExercises.add(exerciseRow)
        }
      }

      for (const [sortOrder, action] of DAILY_ACTIONS.entries()) {
        const row: DailyAction = {
          id: newId(),
          title: action.title,
          detail: action.detail,
          scope: 'daily',
          sortOrder,
          ...stamp(),
        }
        await db.dailyActions.add(row)
      }

      for (const [sortOrder, action] of REST_DAY_ACTIONS.entries()) {
        const row: DailyAction = {
          id: newId(),
          title: action.title,
          detail: action.detail,
          scope: 'restDay',
          sortOrder,
          ...stamp(),
        }
        await db.dailyActions.add(row)
      }

      await patchSettings({ seededAt: Date.now(), cycleStartDate: todayLocal() })
    },
  )
}
