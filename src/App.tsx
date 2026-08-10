import { useState } from 'react'
import styles from './App.module.css'
import { AppShell } from './components/AppShell'
import { TabBar, type Tab } from './components/TabBar'
import { TodayScreen } from './screens/TodayScreen'
import { RoutinesScreen } from './screens/RoutinesScreen'
import { RoutineEditScreen } from './screens/RoutineEditScreen'
import { HistoryScreen } from './screens/HistoryScreen'
import { ProgressScreen } from './screens/ProgressScreen'
import { SettingsScreen } from './screens/SettingsScreen'
import { WorkoutScreen } from './screens/WorkoutScreen'

/** Sentinel for "creating a brand-new routine" in `editingRoutineId` — not a
 *  real id `newId()` can ever produce, so it can't collide with one. */
const NEW_ROUTINE = 'new'

export default function App() {
  const [tab, setTab] = useState<Tab>('today')
  const [workoutActive, setWorkoutActive] = useState(false)
  // A single piece of state identifying the routine being edited, null when
  // not editing — the same shape as `workoutActive` below, and for the same
  // reason: rendered in place of the tab content, with the tab bar hidden,
  // so a half-finished edit can't be lost to a stray tab tap.
  const [editingRoutineId, setEditingRoutineId] = useState<string | null>(null)

  // A workout in progress takes the full screen and hides the tab bar
  // entirely — deliberate, so a set can't be navigated away from by accident.
  if (workoutActive) {
    return (
      <AppShell>
        <WorkoutScreen onFinished={() => setWorkoutActive(false)} />
      </AppShell>
    )
  }

  // Editing (or creating) a routine takes the full screen for the same
  // reason: it ends only via an explicit save/cancel, never a stray tab tap.
  if (editingRoutineId !== null) {
    return (
      <AppShell>
        <RoutineEditScreen
          routineId={editingRoutineId === NEW_ROUTINE ? null : editingRoutineId}
          onDone={() => setEditingRoutineId(null)}
        />
      </AppShell>
    )
  }

  return (
    <AppShell nav={<TabBar active={tab} onChange={setTab} />} resetKey={tab}>
      <div className={styles.content}>
        {tab === 'today' && <TodayScreen onOpenWorkout={() => setWorkoutActive(true)} />}
        {tab === 'routines' && (
          <RoutinesScreen
            onCreate={() => setEditingRoutineId(NEW_ROUTINE)}
            onEdit={(id) => setEditingRoutineId(id)}
          />
        )}
        {tab === 'history' && <HistoryScreen />}
        {tab === 'progress' && <ProgressScreen />}
        {tab === 'settings' && <SettingsScreen />}
      </div>
    </AppShell>
  )
}
