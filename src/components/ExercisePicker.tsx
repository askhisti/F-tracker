import { useState } from 'react'
import { searchExercises } from '../lib/exercises'
import { Button } from './Button'
import styles from './ExercisePicker.module.css'

export function ExercisePicker({ onPick, onCancel }: {
  onPick: (id: string) => void
  onCancel: () => void
}) {
  const [q, setQ] = useState('')
  const results = searchExercises(q).slice(0, 60)

  return (
    <div className={styles.sheet}>
      <div className={styles.head}>
        <input
          data-testid="exercise-search" autoFocus placeholder="Search exercises"
          value={q} onChange={(e) => setQ(e.target.value)} className={styles.search}
        />
        <Button variant="quiet" onClick={onCancel}>Cancel</Button>
      </div>
      <ul className={styles.list}>
        {results.map((e) => (
          <li key={e.id}>
            <button
              data-testid={`exercise-option-${e.id}`} className={styles.option}
              onClick={() => onPick(e.id)}
            >
              <span className={styles.name}>{e.name}</span>
              <span className={styles.group}>{e.muscleGroup}</span>
            </button>
          </li>
        ))}
      </ul>
    </div>
  )
}
