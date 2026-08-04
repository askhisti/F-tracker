import Dexie, { type EntityTable } from 'dexie'
import type { SetLog, Workout } from '../types'

export class FitnessDB extends Dexie {
  workouts!: EntityTable<Workout, 'id'>
  sets!: EntityTable<SetLog, 'id'>

  constructor(name = 'fitness') {
    super(name)
    // `deleted` is deliberately NOT indexed: IndexedDB keys must be
    // string/number/Date/binary/Array, so a boolean index can never be
    // queried (throws DataError). Soft-delete filtering happens in memory
    // in repo.ts. `updatedAt` is indexed and is what change-tracking uses.
    this.version(1).stores({
      workouts: 'id, status, startedAt, updatedAt',
      sets: 'id, workoutId, exerciseId, updatedAt, [workoutId+exerciseOrder]',
    })
  }
}

export const db = new FitnessDB()
