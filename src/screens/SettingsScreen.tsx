import { useState } from 'react'
import { useLiveQuery } from 'dexie-react-hooks'
import { PageHeader } from '../components/PageHeader'
import { Card } from '../components/Card'
import { Button } from '../components/Button'
import { getSettingsSnapshot, listRoutines, patchSettings, wipeAllData } from '../db/repo'
import { todayLocal } from '../db/seed'
import { todaysRoutine } from '../engines/cycle'
import styles from './SettingsScreen.module.css'

type DeleteState = 'idle' | 'confirming' | 'deleting' | 'done' | 'error'

interface CycleAnchorData {
  /** null when there is no anchor yet (e.g. right after "Delete all data",
   *  before the app has re-seeded) — an honest absence, not a placeholder. */
  cycleStartDate: string | null
  /** The routine today resolves to under the CURRENT anchor, or null if
   *  there is no anchor or no cycle routine resolves. */
  todaysRoutineName: string | null
}

/** True only for a genuine local 'YYYY-MM-DD' string — not merely a non-null
 *  value. `AppSettings.cycleStartDate` is typed `string | null`, but nothing
 *  enforces that at the storage boundary (see `todaysRoutine`'s callers and
 *  e2e/today.spec.ts's own corruption tests, which write a raw number into
 *  this exact field). `todaysRoutine`'s `utcMidnight` calls `dateStr.split`
 *  and throws a `TypeError` given anything else, which would otherwise crash
 *  this card's `useLiveQuery` — and, unlike Today, Settings is the app's one
 *  required escape hatch (see `wipeAllData`'s doc comment), so it must
 *  survive exactly this corruption rather than propagate the throw. */
function isLocalDateString(value: unknown): value is string {
  return typeof value === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(value)
}

/**
 * Mirrors TodayScreen's own `loadTodayCycleData`: `getSettingsSnapshot`
 * (never `getSettings`, which opens an `'rw'` transaction and throws
 * `ReadOnlyError` under `useLiveQuery`'s read-only tracking context) plus
 * `listRoutines` and the shared `todaysRoutine` engine, so this card shows
 * exactly the routine Today would resolve to right now, not a re-derived
 * guess at it.
 */
async function loadCycleAnchorData(): Promise<CycleAnchorData> {
  const [settings, routines] = await Promise.all([getSettingsSnapshot(), listRoutines()])
  const rawCycleStartDate = settings?.cycleStartDate ?? null
  const cycleStartDate = isLocalDateString(rawCycleStartDate) ? rawCycleStartDate : null
  const routine = cycleStartDate === null ? null : todaysRoutine(routines, cycleStartDate, todayLocal())
  return { cycleStartDate, todaysRoutineName: routine?.name ?? null }
}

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
 *
 * This is also the app's only escape hatch (see `ErrorBoundary`'s and
 * `AppShell`'s own doc comments): navigation is deliberately kept outside
 * the error boundary specifically so this stays reachable even while a
 * screen is crashing. `wipeAllData` (src/db/repo.ts) is what makes it a
 * genuine one — it reaches every table this app writes, including the
 * settings row itself, not just workouts and sets.
 */
export function SettingsScreen() {
  const [state, setState] = useState<DeleteState>('idle')
  const [cycleSaveError, setCycleSaveError] = useState(false)

  const cycleData = useLiveQuery(loadCycleAnchorData, [])

  const handleConfirmDelete = async () => {
    setState('deleting')
    try {
      await wipeAllData()
      setState('done')
    } catch {
      setState('error')
    }
  }

  /**
   * `<input type="date">` already hands back a local 'YYYY-MM-DD' string —
   * never `toISOString()`, which is UTC and would shift the day for a user
   * in UTC+1/+2. An empty value (the field cleared mid-edit) is not a valid
   * anchor, so it is ignored rather than written.
   *
   * `catch`ing this write matters here specifically: a silent unhandled
   * rejection is a failure mode this codebase has shipped twice (an
   * uncaught seed rejection blanking the whole app, and a save button that
   * did nothing) — this mirrors `handleConfirmDelete`'s own pattern above.
   */
  const handleCycleStartDateChange = async (value: string) => {
    setCycleSaveError(false)
    if (value === '') return
    try {
      await patchSettings({ cycleStartDate: value })
    } catch {
      setCycleSaveError(true)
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
          <p className={styles.hint}>These are hardcoded defaults; there is no settings screen for them yet.</p>
        </Card>

        <Card>
          <div className={styles.cycleField}>
            <label className={styles.label} htmlFor="cycle-start-date-input">Cycle start date</label>
            <input
              id="cycle-start-date-input"
              type="date"
              data-testid="cycle-start-date"
              className={styles.dateInput}
              value={cycleData?.cycleStartDate ?? ''}
              onChange={(e) => void handleCycleStartDateChange(e.target.value)}
            />
          </div>
          <p data-testid="cycle-today-name" className={styles.cycleToday}>
            {cycleData?.todaysRoutineName ? `Today: ${cycleData.todaysRoutineName}` : 'No routine scheduled for today.'}
          </p>
          {cycleSaveError && <p className={styles.message}>Could not save the cycle start date. Try again.</p>}
        </Card>

        <Card>
          <p className={styles.syncText}>Not connected. Google Sheets sync arrives later.</p>
        </Card>

        <Card>
          <p className={styles.dangerLabel}>Danger zone</p>
          <p className={styles.dangerCopy}>
            Deleting your data marks every workout, set, routine and daily action as deleted, and clears the
            programme so it starts fresh again on your next reload. This cannot be undone from the app.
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

          {state === 'done' && <p className={styles.message}>All data deleted. Reload to start fresh.</p>}
          {state === 'error' && (
            <p className={styles.message}>Could not delete everything. Some data may remain.</p>
          )}
        </Card>
      </div>
    </div>
  )
}
