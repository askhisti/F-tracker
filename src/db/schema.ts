import Dexie, { type EntityTable } from 'dexie'
import type { SetLog, Workout } from '../types'

export class FitnessDB extends Dexie {
  workouts!: EntityTable<Workout, 'id'>
  sets!: EntityTable<SetLog, 'id'>

  constructor(name = 'fitness') {
    super(name)
    this.version(1).stores({
      workouts: 'id, status, startedAt, updatedAt, deleted',
      sets: 'id, workoutId, exerciseId, updatedAt, deleted, [workoutId+exerciseOrder]',
    })
  }
}

export const db = new FitnessDB()
