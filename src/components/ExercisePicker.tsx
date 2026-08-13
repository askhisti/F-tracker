import { useState } from 'react'
import { useLiveQuery } from 'dexie-react-hooks'
import { ALL_EXERCISES, exerciseById } from '../lib/exercises'
import { filterExercises, groupByMuscleGroup } from '../engines/pickerFilter'
import { heaviestWeightByExercise, recentExerciseIds } from '../db/repo'
import { MUSCLE_GROUPS } from '../types'
import type { Exercise, MuscleGroup } from '../types'
import { Button } from './Button'
import { WeightDisplay } from './WeightDisplay'
import styles from './ExercisePicker.module.css'

const RECENT_LIMIT = 8

const GROUP_LABELS: Record<MuscleGroup, string> = {
  chest: 'Chest',
  back: 'Back',
  legs: 'Legs',
  shoulders: 'Shoulders',
  arms: 'Arms',
  core: 'Core',
  fullBody: 'Full Body',
}

interface PickerData {
  recentIds: string[]
  weights: Map<string, number>
}

/** Both reads are independent and cheap, so they load together — matching
 *  RoutinesScreen's `loadRoutineRows` shape (one async loader for
 *  useLiveQuery, rather than two separate hooks racing each other). */
async function loadPickerData(): Promise<PickerData> {
  const [recentIds, weights] = await Promise.all([
    recentExerciseIds(RECENT_LIMIT),
    heaviestWeightByExercise(),
  ])
  return { recentIds, weights }
}

export function ExercisePicker({ onPick, onCancel }: {
  onPick: (id: string) => void
  onCancel: () => void
}) {
  const [q, setQ] = useState('')
  const [group, setGroup] = useState<MuscleGroup | null>(null)
  const data = useLiveQuery(loadPickerData, [])

  const recentIds = data?.recentIds ?? []
  const weights = data?.weights ?? new Map<string, number>()

  // Recent is a shortcut for the default browsing state only. Once the user
  // is searching or has picked a muscle group they are narrowing toward
  // something specific, and mixing in unrelated recent items above the
  // narrowed result would be noise rather than a shortcut — so Recent steps
  // aside rather than fighting the active filter for the top of the list.
  const showRecent = q.trim() === '' && group === null && recentIds.length > 0
  const recentExercises = recentIds
    .map((id) => exerciseById(id))
    .filter((e): e is Exercise => e !== undefined)

  const grouped = groupByMuscleGroup(filterExercises(ALL_EXERCISES, q, group))

  const renderOption = (e: Exercise) => {
    const kg = weights.get(e.id) ?? null
    return (
      <li key={e.id}>
        <button
          type="button"
          data-testid={`exercise-option-${e.id}`}
          className={styles.option}
          onClick={() => onPick(e.id)}
        >
          <span className={styles.body}>
            <span className={styles.name}>{e.name}</span>
            <span className={styles.group}>{GROUP_LABELS[e.muscleGroup]}</span>
          </span>
          {kg !== null && (
            <span className={styles.weight}>
              <WeightDisplay kg={kg} />
            </span>
          )}
        </button>
      </li>
    )
  }

  return (
    <div className={styles.sheet}>
      <div className={styles.head}>
        <input
          data-testid="exercise-search" autoFocus placeholder="Search exercises"
          value={q} onChange={(e) => setQ(e.target.value)} className={styles.search}
        />
        <Button variant="quiet" onClick={onCancel}>Cancel</Button>
      </div>

      {/* Monochrome — a muscle group is not a load. Overflow scopes to this
          row alone so a narrow viewport never scrolls the whole page. */}
      <div className={styles.chipRow} role="group" aria-label="Muscle group filter">
        <button
          type="button"
          data-testid="muscle-chip-all"
          className={group === null ? styles.chipActive : styles.chip}
          aria-pressed={group === null}
          onClick={() => setGroup(null)}
        >
          All
        </button>
        {MUSCLE_GROUPS.map((g) => (
          <button
            key={g}
            type="button"
            data-testid={`muscle-chip-${g}`}
            className={group === g ? styles.chipActive : styles.chip}
            aria-pressed={group === g}
            onClick={() => setGroup(g)}
          >
            {GROUP_LABELS[g]}
          </button>
        ))}
      </div>

      <ul className={styles.list}>
        {showRecent && (
          <li>
            <h2 className={styles.heading}>Recent</h2>
            <ul data-testid="picker-recent" className={styles.sectionList}>
              {recentExercises.map(renderOption)}
            </ul>
          </li>
        )}
        {grouped.map((section) => (
          <li key={section.group}>
            <h2 className={styles.heading}>{GROUP_LABELS[section.group]}</h2>
            <ul className={styles.sectionList}>
              {section.exercises.map(renderOption)}
            </ul>
          </li>
        ))}
      </ul>
    </div>
  )
}
