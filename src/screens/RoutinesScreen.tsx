import { useLiveQuery } from 'dexie-react-hooks'
import styles from './RoutinesScreen.module.css'
import { PageHeader } from '../components/PageHeader'
import { EmptyState } from '../components/EmptyState'
import { Button } from '../components/Button'
import { Row } from '../components/Row'
import { heaviestWeightByExercise, listRoutineExercises, listRoutines } from '../db/repo'
import { loadTier, type LoadTier } from '../engines/load'
import type { Routine } from '../types'

interface RoutineRow {
  routine: Routine
  /** null when the routine has no logged history for any of its exercises
   *  (or is a rest routine, which has none by definition) — F1 requires no
   *  spine at all in that case, not a grey stub. */
  tier: LoadTier | null
}

/**
 * F1's precise spine rule: a routine's tier comes from the single heaviest
 * completed set weight ever logged on ANY of its exercises — never an
 * aggregate, never a count. Rest routines have no exercises, so they always
 * resolve to `tier: null` (no spine) without needing a special case.
 */
async function loadRoutineRows(): Promise<RoutineRow[]> {
  const [routines, weights] = await Promise.all([listRoutines(), heaviestWeightByExercise()])

  return Promise.all(
    routines.map(async (routine) => {
      const exercises = await listRoutineExercises(routine.id)
      let heaviest: number | null = null
      for (const ex of exercises) {
        const w = weights.get(ex.exerciseId)
        if (w !== undefined && (heaviest === null || w > heaviest)) heaviest = w
      }
      return { routine, tier: heaviest === null ? null : loadTier(heaviest) }
    }),
  )
}

function routineMeta(routine: Routine): string | undefined {
  return routine.subtitle ?? undefined
}

export function RoutinesScreen({ onCreate, onEdit }: {
  onCreate: () => void
  onEdit: (routineId: string) => void
}) {
  const rows = useLiveQuery(loadRoutineRows, [])

  return (
    <div data-testid="routines-screen" className={styles.screen}>
      <PageHeader title="Routines" />

      <div className={styles.body}>
        <Button testId="new-routine" variant="quiet" fullWidth onClick={onCreate}>
          New routine
        </Button>

        {rows === undefined ? null : rows.length === 0 ? (
          <EmptyState message="No routines yet. Build one and it'll be ready to start next time." />
        ) : (
          <ul className={styles.list}>
            {rows.map(({ routine, tier }) => (
              <li key={routine.id}>
                <Row
                  testId="routine-item"
                  spine={tier === null ? undefined : { tier }}
                  title={routine.name}
                  meta={routineMeta(routine)}
                  right={routine.kind === 'rest'
                    ? <span data-testid="rest-label" className={styles.restLabel}>Rest</span>
                    : undefined}
                  onClick={() => onEdit(routine.id)}
                />
              </li>
            ))}
          </ul>
        )}
      </div>
    </div>
  )
}
