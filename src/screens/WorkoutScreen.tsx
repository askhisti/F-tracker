import { useState } from 'react'
import { useLiveQuery } from 'dexie-react-hooks'
import { Button } from '../components/Button'
import { ExercisePicker } from '../components/ExercisePicker'
import { SetRow } from '../components/SetRow'
import { useActiveWorkout } from '../hooks/useActiveWorkout'
import { exerciseById } from '../lib/exercises'
import type { SetLog } from '../types'
import { lastSessionFor, listSets, routineTargetsFor, updateSet } from '../db/repo'
import styles from './WorkoutScreen.module.css'

export function WorkoutScreen({ onFinished }: { onFinished: () => void }) {
  const { workout, sets, addExerciseSet, completeSet, finish } = useActiveWorkout()
  const [picking, setPicking] = useState(false)

  // routineTargetsFor is read-only, so it's safe inside a useLiveQuery
  // querier (contrast getSettings, which opens an 'rw' transaction and would
  // blank the app here — see that function's own doc comment). Keyed on
  // routineId so it only reloads when the workout itself changes, not on
  // every set edit.
  const targets = useLiveQuery(
    () => routineTargetsFor(workout?.routineId),
    [workout?.routineId],
  )

  // The "last time" reference (spec §5.1) for every exercise currently in
  // this workout, one lookup per exercise rather than per row — also
  // read-only, so safe inside a useLiveQuery querier for the same reason as
  // `targets` above. Keyed on the workout id and the exercise-id set (not on
  // `sets` itself) so a keystroke in an unrelated field doesn't requery.
  const exerciseIdKey = [...new Set(sets.map((s) => s.exerciseId))].sort().join(',')
  const lastSessions = useLiveQuery(async () => {
    const map = new Map<string, SetLog[]>()
    if (!workout) return map
    for (const exerciseId of exerciseIdKey ? exerciseIdKey.split(',') : []) {
      map.set(exerciseId, await lastSessionFor(exerciseId, workout.id))
    }
    return map
  }, [workout?.id, exerciseIdKey])

  if (!workout) return null

  const orders = [...new Set(sets.map((s) => s.exerciseOrder))].sort((a, b) => a - b)
  const nextOrder = orders.length ? Math.max(...orders) + 1 : 0

  const pick = async (exerciseId: string) => {
    setPicking(false)
    // Pre-fill (spec §5.1) from the most recent OTHER workout's matching
    // set — never this workout, which does not exist as history yet for a
    // brand-new exercise being added right now anyway. The set is still
    // created `completed: false`: pre-fill is a starting point the user can
    // overtype or complete as-is, never a claim the set already happened.
    const last = (await lastSessionFor(exerciseId, workout.id))[0]
    await addExerciseSet({
      workoutId: workout.id, exerciseId, exerciseOrder: nextOrder, setIndex: 0,
      kind: 'working',
      weight: last?.weight ?? null,
      reps: last?.reps ?? null,
      durationSeconds: last?.durationSeconds ?? null,
      completed: false, notes: '',
    })
  }

  const addAnotherSet = async (s: SetLog) => {
    // Read fresh from the repo rather than trusting the in-memory `sets`.
    // SetRow persists keystrokes via updateSet(), which deliberately does NOT
    // refresh the hook (that would re-render on every character and fight
    // SetRow's local input state). So `sets` is stale until the next
    // add/complete, and copying it forward would drop values the user has
    // typed but not yet completed.
    const fresh = await listSets(workout.id)
    const siblings = fresh.filter((x) => x.exerciseOrder === s.exerciseOrder)
    const source = siblings[siblings.length - 1] ?? s
    await addExerciseSet({
      workoutId: workout.id,
      exerciseId: s.exerciseId,
      exerciseOrder: s.exerciseOrder,
      setIndex: siblings.length,
      kind: 'working',
      weight: source.weight,
      reps: source.reps,
      durationSeconds: source.durationSeconds,
      completed: false,
      notes: '',
    })
  }

  return (
    <div className={styles.screen}>
      <header className={styles.header}>
        <h1>{workout.name}</h1>
        <Button
          testId="finish-workout" variant="quiet"
          onClick={async () => { await finish(); onFinished() }}
        >
          Finish
        </Button>
      </header>

      <div className={styles.body}>
        {orders.map((order) => {
          const group = sets.filter((s) => s.exerciseOrder === order)
          const first = group[0]!
          const ex = exerciseById(first.exerciseId)
          if (!ex) {
            return (
              <section key={order} className={styles.block}>
                <h2 className={styles.exName}>Unknown exercise</h2>
                <p className={styles.unknown}>
                  This set refers to an exercise that is no longer in the catalog
                  ({first.exerciseId}). Your data is safe; the set cannot be edited here.
                </p>
              </section>
            )
          }
          const target = targets?.get(ex.id)
          const lastSession = lastSessions?.get(ex.id) ?? []
          return (
            <section key={order} className={styles.block}>
              <h2 className={styles.exName}>{ex.name}</h2>
              {target && (
                <p className={styles.repTarget} data-testid="exercise-rep-target">
                  {target.repTargetText}
                </p>
              )}
              {target && target.note !== '' && (
                <p className={styles.note} data-testid="exercise-note">
                  {target.note}
                </p>
              )}
              {group.map((s, i) => (
                <SetRow
                  key={s.id} index={i} tracks={ex.tracks}
                  weight={s.weight} reps={s.reps} durationSeconds={s.durationSeconds}
                  completed={s.completed}
                  lastTime={lastSession[i] ?? null}
                  onChange={(patch) => void updateSet(s.id, patch)}
                  onComplete={() => void completeSet(s.id, {})}
                />
              ))}
              <Button testId="add-set" variant="quiet" onClick={() => void addAnotherSet(first)}>
                + Add set
              </Button>
            </section>
          )
        })}

        <Button testId="add-exercise" variant="quiet" fullWidth onClick={() => setPicking(true)}>
          + Add exercise
        </Button>
      </div>

      {picking && <ExercisePicker onPick={pick} onCancel={() => setPicking(false)} />}
    </div>
  )
}
