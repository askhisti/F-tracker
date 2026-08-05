import { useState } from 'react'
import { PageHeader } from '../components/PageHeader'
import { Card } from '../components/Card'
import { Button } from '../components/Button'
import { listCompletedWorkouts, listSets, softDelete, getActiveWorkout } from '../db/repo'
import styles from './SettingsScreen.module.css'

type DeleteState = 'idle' | 'confirming' | 'deleting' | 'done' | 'error'

/**
 * Settings. Only the danger-zone delete is wired to anything real — units,
 * bar weight and version are hardcoded defaults, so they render as plain
 * label/value rows (no switch, no chevron, no pointer cursor) rather than
 * fake controls that imply they can be changed.
 *
 * The delete button is `quiet`, not red: colour means load everywhere in
 * this app, and this is the only genuinely destructive control on screen.
 * Danger is communicated by the section label and the two-step confirm,
 * not by tinting a button the same red reserved for a 25 kg plate.
 */
export function SettingsScreen() {
  const [state, setState] = useState<DeleteState>('idle')

  const handleConfirmDelete = async () => {
    setState('deleting')
    try {
      const [completed, active] = await Promise.all([
        listCompletedWorkouts(),
        getActiveWorkout(),
      ])
      const workouts = active ? [...completed, active] : completed

      for (const workout of workouts) {
        const sets = await listSets(workout.id)
        for (const set of sets) {
          await softDelete('sets', set.id)
        }
        await softDelete('workouts', workout.id)
      }

      setState('done')
    } catch {
      setState('error')
    }
  }

  return (
    <div className={styles.screen} data-testid="settings-screen">
      <PageHeader title="Settings" />

      <div className={styles.body}>
        <Card>
          <div className={styles.readonlyList}>
            <div className={styles.readonlyRow}>
              <span className={styles.label}>Units</span>
              <span className={styles.value}>kg</span>
            </div>
            <div className={styles.readonlyRow}>
              <span className={styles.label}>Bar weight</span>
              <span className={styles.value}>20 kg</span>
            </div>
            <div className={styles.readonlyRow}>
              <span className={styles.label}>Version</span>
              <span className={styles.value}>0.1.0</span>
            </div>
          </div>
          <p className={styles.hint}>These become editable when routines arrive.</p>
        </Card>

        <Card>
          <p className={styles.syncText}>Not connected. Google Sheets sync arrives later.</p>
        </Card>

        <Card>
          <p className={styles.dangerLabel}>Danger zone</p>
          <p className={styles.dangerCopy}>
            Deleting your data marks every workout and set as deleted. This cannot be undone from the app.
          </p>

          {state === 'idle' && (
            <div className={styles.deleteWrap}>
              <Button testId="delete-all-data" variant="quiet" onClick={() => setState('confirming')}>
                Delete all data
              </Button>
            </div>
          )}

          {(state === 'confirming' || state === 'deleting') && (
            <div className={styles.confirmRow}>
              <Button
                testId="confirm-delete"
                variant="quiet"
                disabled={state === 'deleting'}
                onClick={handleConfirmDelete}
              >
                Delete everything
              </Button>
              <Button
                testId="cancel-delete"
                variant="quiet"
                disabled={state === 'deleting'}
                onClick={() => setState('idle')}
              >
                Cancel
              </Button>
            </div>
          )}

          {state === 'done' && <p className={styles.message}>All data deleted.</p>}
          {state === 'error' && (
            <p className={styles.message}>Could not delete everything. Some data may remain.</p>
          )}
        </Card>
      </div>
    </div>
  )
}
