import { useState } from 'react'
import styles from './App.module.css'
import { AppShell } from './components/AppShell'
import { EmptyState } from './components/EmptyState'
import { PageHeader } from './components/PageHeader'
import { TabBar, type Tab } from './components/TabBar'
import { HomeScreen } from './screens/HomeScreen'
import { WorkoutScreen } from './screens/WorkoutScreen'

const PLACEHOLDER_TITLE: Record<Exclude<Tab, 'today'>, string> = {
  routines: 'Routines',
  history: 'History',
  progress: 'Progress',
  settings: 'Settings',
}

/**
 * A trivial stand-in for a screen that hasn't been built yet (Tasks 5-9 build
 * the real thing against this same contract). This is deliberately not the
 * design contract's final empty-state copy — that belongs to each screen —
 * just enough for every tab to be reachable today.
 */
function ComingSoon({ title }: { title: string }) {
  return (
    <>
      <PageHeader title={title} />
      <EmptyState message={`${title} is coming soon.`} />
    </>
  )
}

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
        {tab === 'today'
          ? <HomeScreen onOpenWorkout={() => setWorkoutActive(true)} />
          : <ComingSoon title={PLACEHOLDER_TITLE[tab]} />}
      </div>
      <TabBar active={tab} onChange={setTab} />
    </AppShell>
  )
}
