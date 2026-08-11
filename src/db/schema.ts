import Dexie, { type EntityTable } from 'dexie'
import type {
  AppSettings, DailyAction, DailyActionLog, Routine, RoutineExercise, SetLog, Workout,
} from '../types'

export class FitnessDB extends Dexie {
  workouts!: EntityTable<Workout, 'id'>
  sets!: EntityTable<SetLog, 'id'>
  routines!: EntityTable<Routine, 'id'>
  routineExercises!: EntityTable<RoutineExercise, 'id'>
  dailyActions!: EntityTable<DailyAction, 'id'>
  dailyActionLogs!: EntityTable<DailyActionLog, 'id'>
  settings!: EntityTable<AppSettings, 'id'>

  constructor(name = 'fitness') {
    super(name)
    // `deleted` is deliberately NOT indexed: IndexedDB keys must be
    // string/number/Date/binary/Array, so a boolean index can never be
    // queried (throws DataError). Soft-delete filtering happens in memory
    // in repo.ts. `updatedAt` is indexed and is what change-tracking uses.
    // Same reasoning applies to `done` on `dailyActionLogs` — also a
    // boolean, also deliberately left out of the index list below.
    this.version(1).stores({
      workouts: 'id, status, startedAt, updatedAt',
      sets: 'id, workoutId, exerciseId, updatedAt, [workoutId+exerciseOrder]',
    })

    // Additive only: new tables for Plan 2a (routines). No migration of
    // v1 rows is needed, so there is no upgrade function.
    this.version(2).stores({
      routines: 'id, updatedAt',
      routineExercises: 'id, routineId, updatedAt, [routineId+sortOrder]',
      dailyActions: 'id, updatedAt',
      dailyActionLogs: 'id, updatedAt, date, [actionId+date]',
      settings: 'id, updatedAt',
    })
  }
}

export const db = new FitnessDB()
