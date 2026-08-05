import { useState } from 'react'
import styles from './App.module.css'
import { AppShell } from './components/AppShell'
import { TabBar, type Tab } from './components/TabBar'
import { TodayScreen } from './screens/TodayScreen'
import { RoutinesScreen } from './screens/RoutinesScreen'
import { HistoryScreen } from './screens/HistoryScreen'
import { ProgressScreen } from './screens/ProgressScreen'
import { SettingsScreen } from './screens/SettingsScreen'
import { WorkoutScreen } from './screens/WorkoutScreen'

export default function App() {
  const [tab, setTab] = useState<Tab>('today')
  const [workoutActive, setWorkoutActive] = useState(false)

  // A workout in progress takes the full screen and hides the tab bar
  // entirely — deliberate, so a set can't be navigated away from by accident.
  if (workoutActive) {
    return (
      <AppShell>
        <WorkoutScreen onFinished={() => setWorkoutActive(false)} />
      </AppShell>
    )
  }

  return (
    <AppShell>
      <div className={styles.content}>
        {tab === 'today' && <TodayScreen onOpenWorkout={() => setWorkoutActive(true)} />}
        {tab === 'routines' && <RoutinesScreen />}
        {tab === 'history' && <HistoryScreen />}
        {tab === 'progress' && <ProgressScreen />}
        {tab === 'settings' && <SettingsScreen />}
      </div>
      <TabBar active={tab} onChange={setTab} />
    </AppShell>
  )
}
