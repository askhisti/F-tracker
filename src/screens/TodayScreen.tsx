import { useEffect, useState } from 'react'
import { Button } from '../components/Button'
import { Card } from '../components/Card'
import { EmptyState } from '../components/EmptyState'
import { PageHeader } from '../components/PageHeader'
import { Row } from '../components/Row'
import { WeightDisplay } from '../components/WeightDisplay'
import { listCompletedWorkouts, listSets } from '../db/repo'
import { loadTier } from '../engines/load'
import { setVolumeKg } from '../engines/volume'
import { useActiveWorkout } from '../hooks/useActiveWorkout'
import { exerciseById } from '../lib/exercises'
import type { SetLog, Workout } from '../types'
import styles from './TodayScreen.module.css'

const RECENT_COUNT = 5

interface RecentSession {
  workout: Workout
  heaviestWeight: number | null
  intensity: number | undefined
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
  const { workout, start, isLoading } = useActiveWorkout()
  const [recent, setRecent] = useState<RecentSession[] | null>(null)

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
    await start('Workout')
    onOpenWorkout()
  }

  return (
    <div className={styles.screen}>
      <PageHeader title="Today" subtitle={subtitle} />

      <div className={styles.body}>
        <Card>
          {workout ? (
            <Button testId="start-workout" onClick={onOpenWorkout}>
              Resume {workout.name}
            </Button>
          ) : (
            <Button testId="start-workout" onClick={() => void handleStart()}>
              Start workout
            </Button>
          )}
        </Card>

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
      </div>
    </div>
  )
}
