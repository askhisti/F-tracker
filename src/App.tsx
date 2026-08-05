import { useState } from 'react'
import { AppShell } from './components/AppShell'
import { HomeScreen } from './screens/HomeScreen'
import { WorkoutScreen } from './screens/WorkoutScreen'

export default function App() {
  const [screen, setScreen] = useState<'home' | 'workout'>('home')
  return (
    <AppShell>
      {screen === 'home'
        ? <HomeScreen onOpenWorkout={() => setScreen('workout')} />
        : <WorkoutScreen onFinished={() => setScreen('home')} />}
    </AppShell>
  )
}
