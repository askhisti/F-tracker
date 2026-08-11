import { useEffect, useState } from 'react'
import { useLiveQuery } from 'dexie-react-hooks'
import { Button } from '../components/Button'
import { EmptyState } from '../components/EmptyState'
import { PageHeader } from '../components/PageHeader'
import { Row } from '../components/Row'
import { WeightDisplay } from '../components/WeightDisplay'
import {
  getSettingsSnapshot, listCompletedWorkouts, listDailyActionLogsForDate, listDailyActions,
  listRoutines, listSets, toggleDailyAction,
} from '../db/repo'
import { todayLocal } from '../db/seed'
import { todaysRoutine } from '../engines/cycle'
import { loadTier } from '../engines/load'
import { setVolumeKg } from '../engines/volume'
import { useActiveWorkout } from '../hooks/useActiveWorkout'
import { exerciseById } from '../lib/exercises'
import type { DailyAction, Routine, SetLog, Workout } from '../types'
import styles from './TodayScreen.module.css'

const RECENT_COUNT = 5

interface RecentSession {
  workout: Workout
  heaviestWeight: number | null
  intensity: number | undefined
}

interface TodayCycleData {
  /** null whenever there is no cycle anchor or no routine resolves — an
   *  honest absence rendered as no card at all, never a placeholder. */
  routine: Routine | null
  dailyActions: DailyAction[]
  restDayActions: DailyAction[]
  /** actionIds marked `done: true` for today's date. */
  doneIds: Set<string>
}

/**
 * Everything Today needs to render the cycle card and the daily actions,
 * loaded in one `useLiveQuery` call so a change to any of the underlying
 * tables (routines, settings, dailyActions, dailyActionLogs) refreshes the
 * screen. `today` is computed once per call via the shared `todayLocal()`
 * helper — never `toISOString()`, which is UTC and shifts the day for a
 * user in UTC+1/+2.
 */
async function loadTodayCycleData(): Promise<TodayCycleData> {
  const today = todayLocal()
  const [settings, routines, actions, logs] = await Promise.all([
    getSettingsSnapshot(),
    listRoutines(),
    listDailyActions(),
    listDailyActionLogsForDate(today),
  ])

  const cycleStartDate = settings?.cycleStartDate ?? null
  const routine = cycleStartDate === null
    ? null
    : todaysRoutine(routines, cycleStartDate, today)

  return {
    routine,
    dailyActions: actions.filter((a) => a.scope === 'daily'),
    restDayActions: actions.filter((a) => a.scope === 'restDay'),
    doneIds: new Set(logs.filter((l) => l.done).map((l) => l.actionId)),
  }
}

/** A completed, non-warmup set is the only kind that counts toward load or volume. */
function isCountedSet(set: SetLog): boolean {
  return set.completed && set.kind !== 'warmup'
}

/** Guards null, NaN, Infinity and non-positive values in one place. */
function isUsableNumber(v: number | null): v is number {
  return v !== null && Number.isFinite(v) && v > 0
}

/**
 * Heaviest weight lifted and total kg volume across a session's countable
 * sets. Both are null/0 when the session has no usable weight — e.g. a
 * bodyweight-only session — never a fabricated number.
 */
function computeSessionStats(sets: SetLog[]): { heaviestWeight: number | null; volume: number } {
  let heaviestWeight: number | null = null
  let volume = 0
  for (const s of sets) {
    if (!isCountedSet(s)) continue
    if (isUsableNumber(s.weight)) {
      if (heaviestWeight === null || s.weight > heaviestWeight) heaviestWeight = s.weight
    }
    // exerciseById first, always — tracksFor throws on an unknown id and
    // would blank the whole screen mid-render.
    const exercise = exerciseById(s.exerciseId)
    if (exercise) {
      volume += setVolumeKg(s, exercise.tracks)
    }
  }
  return { heaviestWeight, volume }
}

function formatSessionDate(startedAt: number): string {
  return new Date(startedAt).toLocaleDateString('en-GB', { day: 'numeric', month: 'short' })
}

export function TodayScreen({ onOpenWorkout }: { onOpenWorkout: () => void }) {
  const { workout, start, startFromRoutine, isLoading } = useActiveWorkout()
  const [recent, setRecent] = useState<RecentSession[] | null>(null)
  const [startError, setStartError] = useState(false)
  const [routineStartError, setRoutineStartError] = useState(false)
  const [actionError, setActionError] = useState(false)

  const cycleData = useLiveQuery(loadTodayCycleData, [])

  useEffect(() => {
    let cancelled = false

    async function load() {
      const completed = await listCompletedWorkouts()
      const top = completed.slice(0, RECENT_COUNT)
      const withStats = await Promise.all(
        top.map(async (w) => {
          const sets = await listSets(w.id)
          return { workout: w, ...computeSessionStats(sets) }
        }),
      )
      if (cancelled) return

      const maxVolume = Math.max(0, ...withStats.map((s) => s.volume))
      setRecent(
        withStats.map(({ workout: w, heaviestWeight, volume }) => ({
          workout: w,
          heaviestWeight,
          intensity: maxVolume > 0 ? volume / maxVolume : undefined,
        })),
      )
    }

    void load()
    return () => { cancelled = true }
  }, [workout])

  if (isLoading || recent === null) return null

  const subtitle = new Date().toLocaleDateString('en-GB', {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
  })

  const handleStart = async () => {
    setStartError(false)
    try {
      await start('Workout')
      onOpenWorkout()
    } catch {
      setStartError(true)
    }
  }

  // An honest absence when there's no cycle anchor or no routine resolves —
  // no card at all, not a placeholder (G1). `cycleData` is undefined only
  // while the live query has not resolved even once yet.
  const routine = cycleData?.routine ?? null
  const isRestDay = routine?.kind === 'rest'
  const dailyActions = cycleData?.dailyActions ?? []
  const restDayActions = cycleData?.restDayActions ?? []
  const actionsToShow = isRestDay ? [...dailyActions, ...restDayActions] : dailyActions
  const doneIds = cycleData?.doneIds ?? new Set<string>()

  // Whether the routine's own Start control is on screen at all. Two things
  // hang off it (Task 8, H3b): the action group renders it, and
  // `start-workout` steps back to `quiet` while it's there, so exactly one
  // primary action exists per `Button.tsx`'s own fullWidth rule. When a
  // workout is already active this is false, so "Resume …" is the primary.
  const showStartRoutine = routine !== null && routine.kind === 'training' && !workout

  const handleStartRoutine = async (r: Routine) => {
    setRoutineStartError(false)
    try {
      await startFromRoutine(r)
      onOpenWorkout()
    } catch {
      setRoutineStartError(true)
    }
  }

  const handleToggleAction = async (actionId: string) => {
    setActionError(false)
    try {
      await toggleDailyAction(actionId, todayLocal())
    } catch {
      setActionError(true)
    }
  }

  return (
    <div className={styles.screen}>
      <PageHeader title="Today" subtitle={subtitle} />

      <div className={styles.body}>
        {routine && (
          <section data-testid="todays-routine" className={styles.routineCard}>
            <h2 className={styles.routineName}>{routine.name}</h2>
            {routine.subtitle && <p className={styles.routineSubtitle}>{routine.subtitle}</p>}
            {routine.estimatedMinutes !== null && (
              <p className={styles.routineMeta}>{routine.estimatedMinutes} min</p>
            )}
          </section>
        )}

        {actionsToShow.length > 0 && (
          <section className={styles.section}>
            <h2 className={styles.sectionTitle}>Daily actions</h2>
            <ul className={styles.list}>
              {actionsToShow.map((action) => (
                <li key={action.id}>
                  <label className={styles.actionRow} data-testid="daily-action">
                    <input
                      type="checkbox"
                      data-testid="daily-action-check"
                      className={styles.actionCheckbox}
                      checked={doneIds.has(action.id)}
                      onChange={() => void handleToggleAction(action.id)}
                    />
                    <span className={styles.actionBody}>
                      <span className={styles.actionTitle}>{action.title}</span>
                      <span className={styles.actionDetail}>{action.detail}</span>
                    </span>
                  </label>
                </li>
              ))}
            </ul>
            {actionError && <p className={styles.errorText}>Could not save. Try again.</p>}
          </section>
        )}

        {recent.length === 0 ? (
          <EmptyState message="Nothing logged today." />
        ) : (
          <section className={styles.section}>
            <h2 className={styles.sectionTitle}>Recent</h2>
            <ul data-testid="session-list" className={styles.list}>
              {recent.map((r) => (
                <li key={r.workout.id} data-testid="session-item">
                  <Row
                    spine={{ tier: loadTier(r.heaviestWeight), intensity: r.intensity }}
                    title={r.workout.name}
                    meta={formatSessionDate(r.workout.startedAt)}
                    right={<WeightDisplay kg={r.heaviestWeight} size="inline" />}
                  />
                </li>
              ))}
            </ul>
          </section>
        )}

        {/*
          Both start controls live here, last in the body and pushed to the
          bottom of the available space by `.actions { margin-top: auto }` —
          design contract §4, "every primary action sits in the bottom third"
          and "one-handed geometry". Before this (Task 8, H3b) `start-routine`
          sat inside the routine card and measured at y=223 on a 390x844
          phone: the top third, the hardest place on the screen to reach with
          a thumb. The card above stays purely informational — it says what to
          train, the buttons do it.

          `start-routine` carries the routine's own name, so pulling it out of
          the card costs nothing in clarity: "Start Lower A" identifies itself
          without needing to sit next to the "Lower A" heading, and it is no
          longer one of two near-identical "Start"/"Start workout" pills.
        */}
        <div data-testid="today-actions" className={styles.actions}>
          {showStartRoutine && (
            <>
              <Button
                testId="start-routine"
                fullWidth
                onClick={() => void handleStartRoutine(routine)}
              >
                Start {routine.name}
              </Button>
              {routineStartError && (
                <p className={styles.errorText}>Could not start the workout. Try again.</p>
              )}
            </>
          )}

          {workout ? (
            <Button
              testId="start-workout"
              variant={showStartRoutine ? 'quiet' : 'primary'}
              fullWidth
              onClick={onOpenWorkout}
            >
              Resume {workout.name}
            </Button>
          ) : (
            <Button
              testId="start-workout"
              variant={showStartRoutine ? 'quiet' : 'primary'}
              fullWidth
              onClick={() => void handleStart()}
            >
              Start workout
            </Button>
          )}
          {startError && <p className={styles.errorText}>Could not start the workout. Try again.</p>}
        </div>
      </div>
    </div>
  )
}
