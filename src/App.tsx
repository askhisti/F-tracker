import { useState } from 'react'
import { HomeScreen } from './screens/HomeScreen'
import { WorkoutScreen } from './screens/WorkoutScreen'

export default function App() {
  const [screen, setScreen] = useState<'home' | 'workout'>('home')
  return screen === 'home'
    ? <HomeScreen onOpenWorkout={() => setScreen('workout')} />
    : <WorkoutScreen onFinished={() => setScreen('home')} />
}
