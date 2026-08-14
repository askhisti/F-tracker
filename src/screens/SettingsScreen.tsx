import { useEffect, useState } from 'react'
import { useLiveQuery } from 'dexie-react-hooks'
import { PageHeader } from '../components/PageHeader'
import { Card } from '../components/Card'
import { Button } from '../components/Button'
import { getSettingsSnapshot, listRoutines, patchSettings, wipeAllData } from '../db/repo'
import { todayLocal } from '../db/seed'
import { todaysRoutine } from '../engines/cycle'
import styles from './SettingsScreen.module.css'

type DeleteState = 'idle' | 'confirming' | 'deleting' | 'done' | 'error'

interface SettingsData {
  /** null when there is no anchor yet (e.g. right after "Delete all data",
   *  before the app has re-seeded) — an honest absence, not a placeholder. */
  cycleStartDate: string | null
  /** The routine today resolves to under the CURRENT anchor, or null if
   *  there is no anchor or no cycle routine resolves. */
  todaysRoutineName: string | null
  /** Always a real number here — `getSettingsSnapshot` defaults every field
   *  below for a settings row that predates them (or doesn't exist yet). */
  barWeightKg: number
  availablePlates: number[]
  defaultRestSeconds: number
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
 *
 * `barWeightKg`/`availablePlates`/`defaultRestSeconds` fall back here too
 * (`?? 20` etc.) for the one case `getSettingsSnapshot`'s own defaulting
 * cannot cover: no settings row existing yet at all, when it returns
 * `undefined` outright rather than a row to default fields on.
 */
async function loadSettingsData(): Promise<SettingsData> {
  const [settings, routines] = await Promise.all([getSettingsSnapshot(), listRoutines()])
  const rawCycleStartDate = settings?.cycleStartDate ?? null
  const cycleStartDate = isLocalDateString(rawCycleStartDate) ? rawCycleStartDate : null
  const routine = cycleStartDate === null ? null : todaysRoutine(routines, cycleStartDate, todayLocal())
  return {
    cycleStartDate,
    todaysRoutineName: routine?.name ?? null,
    barWeightKg: settings?.barWeightKg ?? 20,
    availablePlates: settings?.availablePlates ?? [25, 20, 15, 10, 5, 2.5, 1.25],
    defaultRestSeconds: settings?.defaultRestSeconds ?? 120,
  }
}

/** Renders a plates array the way the field expects to be typed: descending,
 *  comma-and-space separated. Used both to seed the draft from storage and
 *  to redisplay it after a successful save, so the field always shows
 *  exactly what got persisted. */
function formatPlates(plates: readonly number[]): string {
  return plates.join(', ')
}

/**
 * Settings. The danger-zone delete, the cycle anchor, and — as of this task
 * — bar weight, available plates and default rest are all wired to real
 * storage. Units and version stay plain label/value rows (no switch, no
 * chevron, no pointer cursor): there is nowhere for either to go yet.
 *
 * The delete button is `quiet`, not red: colour means load everywhere in
 * this app, and this is the only genuinely destructive control on screen.
 * Danger is communicated by the section label and the two-step confirm,
 * not by tinting a button the same red reserved for a 25 kg plate. The new
 * numeric fields are chalk for the same reason — they're editable numbers,
 * not a load value, so tinting one would misread as a validation state.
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

  const [barWeightInput, setBarWeightInput] = useState('')
  const [barWeightError, setBarWeightError] = useState(false)
  const [restInput, setRestInput] = useState('')
  const [restError, setRestError] = useState(false)
  const [platesInput, setPlatesInput] = useState('')
  const [platesError, setPlatesError] = useState(false)

  const data = useLiveQuery(loadSettingsData, [])

  // Seeds each draft field from storage on first load, and re-syncs it
  // after any successful write (this screen's own, or another tab's) —
  // but only then: these effects key off the COMMITTED value, not `data`
  // itself, so they never fire mid-keystroke and can't fight the user's
  // typing the way binding the input directly to `data` would.
  useEffect(() => {
    if (data === undefined) return
    setBarWeightInput(String(data.barWeightKg))
  }, [data?.barWeightKg])

  useEffect(() => {
    if (data === undefined) return
    setRestInput(String(data.defaultRestSeconds))
  }, [data?.defaultRestSeconds])

  // Keyed on the joined value, not the array reference: `loadSettingsData`
  // returns a fresh array every query, so keying on the array itself would
  // re-sync (and clobber in-progress typing) on every unrelated settings
  // write, not only when the plates themselves actually changed.
  const platesKey = data?.availablePlates.join(',')
  useEffect(() => {
    if (data === undefined) return
    setPlatesInput(formatPlates(data.availablePlates))
  }, [platesKey]) // eslint-disable-line react-hooks/exhaustive-deps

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

  /**
   * Commits on blur, not on every keystroke — typing "20" one digit at a
   * time would otherwise attempt a write on the intermediate "2", and a
   * comma-separated plates list is unreadable as a partial value anyway.
   * Validation itself lives in `patchSettings` (storage is the one place
   * that must never accept a non-positive bar weight, since Task 3's plate
   * engine divides the whole target across it); this only parses text into
   * the shape storage expects and surfaces whatever storage rejects.
   */
  const commitBarWeight = async () => {
    setBarWeightError(false)
    try {
      await patchSettings({ barWeightKg: Number(barWeightInput) })
    } catch {
      setBarWeightError(true)
    }
  }

  const commitDefaultRest = async () => {
    setRestError(false)
    try {
      await patchSettings({ defaultRestSeconds: Number(restInput) })
    } catch {
      setRestError(true)
    }
  }

  /** Parsed and re-sorted descending on blur, per the brief — the stored
   *  order is what the plate engine (Task 3) will read directly, largest
   *  first, so the sort belongs here rather than being re-derived by every
   *  future reader. */
  const commitPlates = async () => {
    setPlatesError(false)
    const parsed = platesInput.split(',').map((entry) => Number(entry.trim())).sort((a, b) => b - a)
    try {
      await patchSettings({ availablePlates: parsed })
    } catch {
      setPlatesError(true)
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
              <span className={styles.label}>Version</span>
              <span className={styles.value}>0.1.0</span>
            </div>
          </div>
          <p className={styles.hint}>Units and version are fixed for now; there is no settings screen for them yet.</p>
        </Card>

        <Card>
          <div className={styles.editableField}>
            <label className={styles.label} htmlFor="bar-weight-input">Bar weight (kg)</label>
            <input
              id="bar-weight-input"
              type="number"
              inputMode="decimal"
              data-testid="bar-weight"
              className={styles.textInput}
              value={barWeightInput}
              onChange={(e) => setBarWeightInput(e.target.value)}
              onBlur={() => void commitBarWeight()}
            />
          </div>
          {barWeightError && (
            <p className={styles.message}>Bar weight must be greater than 0. Not saved.</p>
          )}

          <div className={styles.editableField}>
            <label className={styles.label} htmlFor="default-rest-input">Default rest (seconds)</label>
            <input
              id="default-rest-input"
              type="number"
              inputMode="numeric"
              data-testid="default-rest"
              className={styles.textInput}
              value={restInput}
              onChange={(e) => setRestInput(e.target.value)}
              onBlur={() => void commitDefaultRest()}
            />
          </div>
          {restError && (
            <p className={styles.message}>Default rest must be greater than 0. Not saved.</p>
          )}

          <div className={styles.editableField}>
            <label className={styles.label} htmlFor="available-plates-input">Available plates (kg, comma-separated)</label>
            <input
              id="available-plates-input"
              type="text"
              inputMode="decimal"
              data-testid="available-plates"
              className={styles.textInput}
              value={platesInput}
              onChange={(e) => setPlatesInput(e.target.value)}
              onBlur={() => void commitPlates()}
            />
          </div>
          {platesError && (
            <p className={styles.message}>Plates must be a list of numbers greater than 0. Not saved.</p>
          )}
        </Card>

        <Card>
          <div className={styles.editableField}>
            <label className={styles.label} htmlFor="cycle-start-date-input">Cycle start date</label>
            <input
              id="cycle-start-date-input"
              type="date"
              data-testid="cycle-start-date"
              className={styles.textInput}
              value={data?.cycleStartDate ?? ''}
              onChange={(e) => void handleCycleStartDateChange(e.target.value)}
            />
          </div>
          <p data-testid="cycle-today-name" className={styles.cycleToday}>
            {data?.todaysRoutineName ? `Today: ${data.todaysRoutineName}` : 'No routine scheduled for today.'}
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
