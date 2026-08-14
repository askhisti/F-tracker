import { useState } from 'react'
import { useLiveQuery } from 'dexie-react-hooks'
import { ALL_EXERCISES, exerciseById } from '../lib/exercises'
import { filterExercises, groupByMuscleGroup } from '../engines/pickerFilter'
import { heaviestWeightByExercise, recentExerciseIds } from '../db/repo'
import { EQUIPMENT, MUSCLE_GROUPS } from '../types'
import type { Equipment, Exercise, MuscleGroup } from '../types'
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

const EQUIPMENT_LABELS: Record<Equipment, string> = {
  barbell: 'Barbell',
  dumbbell: 'Dumbbell',
  machine: 'Machine',
  cable: 'Cable',
  bodyweight: 'Bodyweight',
  kettlebell: 'Kettlebell',
  band: 'Band',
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
  const [equipment, setEquipment] = useState<Equipment | null>(null)
  const data = useLiveQuery(loadPickerData, [])

  const recentIds = data?.recentIds ?? []
  const weights = data?.weights ?? new Map<string, number>()

  // Recent's value is proportional to how far away the item otherwise sits.
  // Unfiltered, the exercise you just did may be 100 rows down the full
  // catalog, so Recent earns its place at the top. Under a muscle-group or
  // equipment chip the list is much shorter, and Recent would just
  // duplicate a row already at (or near) the top — so it steps aside once
  // the user is searching or has picked either filter, rather than fighting
  // the narrowed result for the top of the list.
  const recentExercises = recentIds
    .map((id) => exerciseById(id))
    .filter((e): e is Exercise => e !== undefined)
  const showRecent = q.trim() === '' && group === null && equipment === null
    && recentExercises.length > 0

  const grouped = groupByMuscleGroup(filterExercises(ALL_EXERCISES, q, group, equipment))

  const renderOption = (e: Exercise, testIdPrefix: 'exercise-option' | 'recent-option') => {
    const kg = weights.get(e.id) ?? null
    return (
      <li key={e.id}>
        <button
          type="button"
          data-testid={`${testIdPrefix}-${e.id}`}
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
      {/* With no history, the resolved and still-loading states render
          identically (Recent absent either way), so nothing else in the
          DOM can prove the useLiveQuery read is actually done. This marker
          exists purely so a test can wait for that before asserting
          Recent's absence — see e2e/picker.spec.ts. */}
      {data !== undefined && <span data-testid="picker-ready" className={styles.ready} />}
      <div className={styles.head}>
        <input
          data-testid="exercise-search" autoFocus placeholder="Search exercises"
          value={q} onChange={(e) => setQ(e.target.value)} className={styles.search}
        />
        <Button variant="quiet" onClick={onCancel}>Cancel</Button>
      </div>

      {/* Monochrome — a muscle group is not a load. Wraps onto a second row
          rather than scrolling: at 8 chips (7 groups + All) a scroll
          container hides some chips off-screen with no affordance beyond a
          drag, which made three of the eight filters undiscoverable. */}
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

      {/* Second monochrome row — equipment is not a load either, so it gets
          the identical chip treatment as the muscle-group row above:
          wraps rather than scrolls, same 44px targets, same inversion on
          selection. */}
      <div className={styles.chipRow} role="group" aria-label="Equipment filter">
        <button
          type="button"
          data-testid="equipment-chip-all"
          className={equipment === null ? styles.chipActive : styles.chip}
          aria-pressed={equipment === null}
          onClick={() => setEquipment(null)}
        >
          All
        </button>
        {EQUIPMENT.map((eq) => (
          <button
            key={eq}
            type="button"
            data-testid={`equipment-chip-${eq}`}
            className={equipment === eq ? styles.chipActive : styles.chip}
            aria-pressed={equipment === eq}
            onClick={() => setEquipment(eq)}
          >
            {EQUIPMENT_LABELS[eq]}
          </button>
        ))}
      </div>

      <ul className={styles.list}>
        {showRecent && (
          <li>
            <h2 className={styles.heading}>Recent</h2>
            <ul data-testid="picker-recent" className={styles.sectionList}>
              {recentExercises.map((e) => renderOption(e, 'recent-option'))}
            </ul>
          </li>
        )}
        {grouped.map((section) => (
          <li key={section.group}>
            <h2 className={styles.heading}>{GROUP_LABELS[section.group]}</h2>
            <ul className={styles.sectionList}>
              {section.exercises.map((e) => renderOption(e, 'exercise-option'))}
            </ul>
          </li>
        ))}
      </ul>
    </div>
  )
}
