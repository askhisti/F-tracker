import { useEffect, useState } from 'react'
import { PageHeader } from '../components/PageHeader'
import { Card } from '../components/Card'
import { EmptyState } from '../components/EmptyState'
import { WeightDisplay } from '../components/WeightDisplay'
import { listCompletedWorkouts, listSets } from '../db/repo'
import { setVolumeKg } from '../engines/volume'
import { exerciseById } from '../lib/exercises'
import type { SetLog, Workout } from '../types'
import styles from './ProgressScreen.module.css'

interface Stats {
  sessions: number
  totalVolumeKg: number
  heaviestKg: number | null
}

/**
 * Every figure here is derived from real stored sets — no chart, no
 * invented trend. §2 of the design contract: colour means load, and a load
 * tint only ever applies to a weight that could sit on a bar. "Heaviest
 * lift" is a real load, so it carries the tint via `WeightDisplay`. Total
 * volume is a sum across a whole session (or many) — never a bar-loadable
 * number — so it renders in plain `--text` like the session count, just
 * with the `kg` unit alongside it.
 */
export function ProgressScreen() {
  const [stats, setStats] = useState<Stats | null>(null)

  useEffect(() => {
    let cancelled = false

    async function load() {
      const workouts: Workout[] = await listCompletedWorkouts()
      const setsByWorkout: SetLog[][] = await Promise.all(
        workouts.map((w) => listSets(w.id)),
      )

      let totalVolumeKg = 0
      let heaviestKg: number | null = null

      for (const sets of setsByWorkout) {
        for (const set of sets) {
          // exerciseById first, always — tracksFor throws on an unknown id
          // and would blank the whole screen mid-reduce.
          const exercise = exerciseById(set.exerciseId)
          if (exercise) {
            totalVolumeKg += setVolumeKg(set, exercise.tracks)
          }

          const w = set.weight
          if (
            set.completed &&
            !set.deleted &&
            set.kind !== 'warmup' &&
            w !== null &&
            Number.isFinite(w) &&
            w > 0 &&
            (heaviestKg === null || w > heaviestKg)
          ) {
            heaviestKg = w
          }
        }
      }

      if (!cancelled) {
        setStats({ sessions: workouts.length, totalVolumeKg, heaviestKg })
      }
    }

    void load()

    return () => {
      cancelled = true
    }
  }, [])

  if (stats === null) return null

  if (stats.sessions < 3) {
    return (
      <div data-testid="progress-screen" className={styles.screen}>
        <PageHeader title="Progress" />
        <EmptyState message="Log a few sessions and your strength trend appears here." />
      </div>
    )
  }

  return (
    <div data-testid="progress-screen" className={styles.screen}>
      <PageHeader title="Progress" />
      <div className={styles.cards}>
        <Card>
          <div className={styles.cardBody}>
            <p className={styles.label}>Sessions</p>
            <p className={styles.sessionCount}>{stats.sessions}</p>
          </div>
        </Card>
        <Card>
          <div className={styles.cardBody}>
            <p className={styles.label}>Total volume</p>
            <p className={styles.volume}>
              <span className={styles.sessionCount}>{stats.totalVolumeKg}</span>
              <span className={styles.unit}>kg</span>
            </p>
          </div>
        </Card>
        <Card>
          <div className={styles.cardBody}>
            <p className={styles.label}>Heaviest lift</p>
            <WeightDisplay kg={stats.heaviestKg} size="large" />
          </div>
        </Card>
      </div>
    </div>
  )
}
