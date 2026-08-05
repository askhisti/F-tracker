import { useEffect, useState } from 'react'
import { EmptyState } from '../components/EmptyState'
import { PageHeader } from '../components/PageHeader'
import { Row } from '../components/Row'
import { WeightDisplay } from '../components/WeightDisplay'
import { listCompletedWorkouts, listSets } from '../db/repo'
import { loadTier, loadTierVar } from '../engines/load'
import { setVolumeKg } from '../engines/volume'
import { exerciseById } from '../lib/exercises'
import type { SetLog, Workout } from '../types'
import styles from './HistoryScreen.module.css'

const MONTH_FULL = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
]
const MONTH_SHORT = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
]
const WEEKDAY_SHORT = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
// Grid header initials, Monday-first per the design contract.
const WEEKDAY_INITIALS = ['M', 'T', 'W', 'T', 'F', 'S', 'S']

/**
 * Heaviest weight and total volume for a session, restricted to completed,
 * non-warmup sets — the same filter the design contract's spine intensity
 * and per-day dot colour are both derived from. `heaviest` is null when no
 * qualifying set has a logged weight (e.g. bodyweight-only session).
 */
function sessionStats(sets: SetLog[]): { heaviest: number | null; volume: number } {
  let heaviest: number | null = null
  let volume = 0
  for (const s of sets) {
    if (!s.completed || s.kind === 'warmup') continue
    const weight = s.weight
    if (weight !== null && Number.isFinite(weight)) {
      if (heaviest === null || weight > heaviest) heaviest = weight
    }
    // exerciseById first, always — tracksFor throws on an unknown id and
    // would blank the whole screen mid-render.
    const exercise = exerciseById(s.exerciseId)
    if (exercise) {
      volume += setVolumeKg(s, exercise.tracks)
    }
  }
  return { heaviest, volume }
}

interface Cell {
  day: number
  hasWorkout: boolean
  heaviest: number | null
  isToday: boolean
}

export function HistoryScreen() {
  const [workouts, setWorkouts] = useState<Workout[] | null>(null)
  const [setsByWorkout, setSetsByWorkout] = useState<Record<string, SetLog[]>>({})

  useEffect(() => {
    let cancelled = false
    async function load() {
      const all = await listCompletedWorkouts()
      const now = new Date()
      const year = now.getFullYear()
      const month = now.getMonth()
      const monthWorkouts = all.filter((w) => {
        const d = new Date(w.startedAt)
        return d.getFullYear() === year && d.getMonth() === month
      })
      const entries = await Promise.all(
        monthWorkouts.map(async (w) => [w.id, await listSets(w.id)] as const),
      )
      if (cancelled) return
      setWorkouts(monthWorkouts)
      setSetsByWorkout(Object.fromEntries(entries))
    }
    void load()
    return () => { cancelled = true }
  }, [])

  if (workouts === null) return null

  const now = new Date()
  const year = now.getFullYear()
  const month = now.getMonth()
  const todayDate = now.getDate()

  // Per-day heaviest weight, for the calendar dot. A day is present in the
  // map iff it has at least one completed workout — the presence, not the
  // value, decides whether a dot is drawn (a bodyweight-only day still gets
  // a grey dot, it just has no weight to colour it by).
  const dayHeaviest = new Map<number, number | null>()
  for (const w of workouts) {
    const day = new Date(w.startedAt).getDate()
    const { heaviest } = sessionStats(setsByWorkout[w.id] ?? [])
    if (!dayHeaviest.has(day)) {
      dayHeaviest.set(day, heaviest)
    } else {
      const prev = dayHeaviest.get(day) ?? null
      if (heaviest !== null && (prev === null || heaviest > prev)) {
        dayHeaviest.set(day, heaviest)
      }
    }
  }

  const daysInMonth = new Date(year, month + 1, 0).getDate()
  const firstWeekday = new Date(year, month, 1).getDay() // 0 Sun..6 Sat
  const leadingBlanks = (firstWeekday + 6) % 7 // Monday-first offset

  const cells: (Cell | null)[] = []
  for (let i = 0; i < leadingBlanks; i++) cells.push(null)
  for (let day = 1; day <= daysInMonth; day++) {
    const hasWorkout = dayHeaviest.has(day)
    cells.push({
      day,
      hasWorkout,
      heaviest: hasWorkout ? dayHeaviest.get(day) ?? null : null,
      isToday: day === todayDate,
    })
  }

  const sessionRows = workouts.map((w) => {
    const { heaviest, volume } = sessionStats(setsByWorkout[w.id] ?? [])
    return { workout: w, heaviest, volume }
  })
  const largestVolume = sessionRows.reduce((max, r) => Math.max(max, r.volume), 0)

  return (
    <div className={styles.screen} data-testid="history-screen">
      <PageHeader title="History" subtitle={`${MONTH_FULL[month]} ${year}`} />

      <div className={styles.calendar}>
        <div className={styles.weekdays}>
          {WEEKDAY_INITIALS.map((label, i) => (
            <span key={i} className={styles.weekday}>{label}</span>
          ))}
        </div>
        <div className={styles.grid}>
          {cells.map((cell, i) =>
            cell === null ? (
              <div key={`blank-${i}`} className={styles.cell} aria-hidden="true" />
            ) : (
              <div
                key={cell.day}
                className={cell.isToday ? `${styles.cell} ${styles.today}` : styles.cell}
              >
                <span className={styles.dayNumber}>{cell.day}</span>
                {cell.hasWorkout && (
                  <span
                    className={styles.dot}
                    style={{ background: loadTierVar(loadTier(cell.heaviest)) }}
                  />
                )}
              </div>
            ),
          )}
        </div>
      </div>

      <div className={styles.sessions}>
        {sessionRows.length === 0 ? (
          <EmptyState message="No sessions yet. Your first workout shows up here." />
        ) : (
          sessionRows.map(({ workout: w, heaviest, volume }) => {
            const tier = loadTier(heaviest)
            const intensity = largestVolume > 0 ? volume / largestVolume : 1
            const d = new Date(w.startedAt)
            const meta = `${WEEKDAY_SHORT[d.getDay()]} ${d.getDate()} ${MONTH_SHORT[d.getMonth()]}`
            return (
              <Row
                key={w.id}
                spine={{ tier, intensity }}
                title={w.name}
                meta={meta}
                right={<WeightDisplay kg={heaviest} size="inline" />}
              />
            )
          })
        )}
      </div>
    </div>
  )
}
