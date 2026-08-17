import { useState } from 'react'
import { loadTier } from '../engines/load'
import { formatLastTime, isSetComplete, requiredFields, type LastTimeValues } from '../engines/setShape'
import type { Tracks } from '../types'
import { LoadSpine } from './LoadSpine'
import styles from './SetRow.module.css'

interface Props {
  index: number
  tracks: Tracks
  weight: number | null
  reps: number | null
  durationSeconds: number | null
  completed: boolean
  /** The matching-index set from `lastSessionFor`, or `null` with no history
   *  for this row — rendered as the muted "last time" reference beneath the
   *  row, never as a placeholder. */
  lastTime: LastTimeValues | null
  onChange: (patch: { weight?: number | null; reps?: number | null; durationSeconds?: number | null }) => void
  onComplete: () => void
}

export function SetRow(p: Props) {
  const rules = requiredFields(p.tracks)
  const num = (v: string) => (v === '' ? null : Number(v))
  const lastTimeText = formatLastTime(p.lastTime, p.tracks)

  // Local echo of the numeric fields, seeded from props. WorkoutScreen's
  // onChange persists straight to the repo via `updateSet` without refreshing
  // the parent's `sets` state, so props never change as the user types — a
  // purely prop-controlled input would have React's controlled-input event
  // system snap every keystroke back to the last-known (stale) value,
  // making the fields untypeable. Keeping the live values here, and letting
  // `onChange` fire-and-forget the persistence, keeps typing responsive
  // while still computing `valid` from what the user actually entered.
  const [weight, setWeight] = useState(p.weight)
  const [reps, setReps] = useState(p.reps)
  const [durationSeconds, setDurationSeconds] = useState(p.durationSeconds)

  const valid = isSetComplete(
    {
      id: '', updatedAt: 0, deleted: false, workoutId: '', exerciseId: '',
      exerciseOrder: 0, setIndex: 0, kind: 'working', notes: '',
      completed: false, completedAt: null,
      weight, reps, durationSeconds,
    },
    p.tracks,
  )

  return (
    <div className={`${styles.row} ${p.completed ? styles.done : ''}`} data-testid="set-row">
      {/* Tier from this set's own (live, not yet-persisted) weight, so the
          spine updates as the user types rather than waiting on a save. */}
      <LoadSpine tier={loadTier(weight)} />
      <span className={styles.index}>{p.index + 1}</span>

      {rules.weight !== 'hidden' && (
        <label className={styles.field}>
          <span>kg</span>
          <input
            data-testid="set-weight" type="number" inputMode="decimal" step="0.5" min="0"
            value={weight ?? ''} disabled={p.completed}
            onChange={(e) => { const v = num(e.target.value); setWeight(v); p.onChange({ weight: v }) }}
          />
        </label>
      )}

      {rules.reps !== 'hidden' && (
        <label className={styles.field}>
          <span>reps</span>
          <input
            data-testid="set-reps" type="number" inputMode="numeric" step="1" min="0"
            value={reps ?? ''} disabled={p.completed}
            onChange={(e) => { const v = num(e.target.value); setReps(v); p.onChange({ reps: v }) }}
          />
        </label>
      )}

      {rules.duration !== 'hidden' && (
        <label className={styles.field}>
          <span>sec</span>
          <input
            data-testid="set-duration" type="number" inputMode="numeric" step="1" min="0"
            value={durationSeconds ?? ''} disabled={p.completed}
            onChange={(e) => { const v = num(e.target.value); setDurationSeconds(v); p.onChange({ durationSeconds: v }) }}
          />
        </label>
      )}

      <button
        data-testid="complete-set" className={`${styles.check} ${p.completed ? styles.checkDone : ''}`}
        onClick={p.onComplete} disabled={p.completed || !valid}
        aria-label={`Complete set ${p.index + 1}`}
      >
        ✓
      </button>

      {lastTimeText && (
        <p className={styles.lastTime} data-testid="last-time">{lastTimeText}</p>
      )}
    </div>
  )
}
