import { useEffect, useState } from 'react'
import { listCompletedWorkouts } from '../db/repo'
import { useActiveWorkout } from '../hooks/useActiveWorkout'
import type { Workout } from '../types'
import styles from './HomeScreen.module.css'

export function HomeScreen({ onOpenWorkout }: { onOpenWorkout: () => void }) {
  const { workout, start, isLoading } = useActiveWorkout()
  const [past, setPast] = useState<Workout[]>([])

  useEffect(() => { void listCompletedWorkouts().then(setPast) }, [workout])

  if (isLoading) return null

  return (
    <div className={styles.screen}>
      <h1 className={styles.title}>Fitness</h1>

      {workout ? (
        <button data-testid="start-workout" className={styles.primary} onClick={onOpenWorkout}>
          Resume {workout.name}
        </button>
      ) : (
        <button
          data-testid="start-workout" className={styles.primary}
          onClick={async () => { await start('Workout'); onOpenWorkout() }}
        >
          Start workout
        </button>
      )}

      <h2 className={styles.subtitle}>History</h2>
      <ul data-testid="session-list" className={styles.list}>
        {past.map((w) => (
          <li key={w.id} data-testid="session-item" className={styles.item}>
            <span>{w.name}</span>
            <span className={styles.date}>
              {new Date(w.startedAt).toLocaleDateString()}
            </span>
          </li>
        ))}
      </ul>
      {past.length === 0 && <p className={styles.empty}>No sessions yet.</p>}
    </div>
  )
}
