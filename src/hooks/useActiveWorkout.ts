import { useCallback, useEffect, useRef, useState } from 'react'
import {
  addSet, createWorkout, finishWorkout, getActiveWorkout, listSets, startWorkoutFromRoutine, updateSet,
} from '../db/repo'
import type { NewSet, Routine, SetLog, Workout } from '../types'

export function useActiveWorkout() {
  const [workout, setWorkout] = useState<Workout | null>(null)
  const [sets, setSets] = useState<SetLog[]>([])
  const [isLoading, setLoading] = useState(true)
  const seq = useRef(0)

  const refresh = useCallback(async () => {
    const mine = ++seq.current
    const w = (await getActiveWorkout()) ?? null
    const s = w ? await listSets(w.id) : []
    // A newer refresh started while we were awaiting — discard this result
    // rather than overwriting fresher state with staler state.
    if (mine !== seq.current) return
    setWorkout(w)
    setSets(s)
    setLoading(false)
  }, [])

  useEffect(() => { void refresh() }, [refresh])

  const start = useCallback(async (name: string) => {
    await createWorkout(name)
    await refresh()
  }, [refresh])

  const startFromRoutine = useCallback(async (routine: Routine) => {
    await startWorkoutFromRoutine(routine)
    await refresh()
  }, [refresh])

  const addExerciseSet = useCallback(async (input: NewSet) => {
    await addSet(input)
    await refresh()
  }, [refresh])

  const completeSet = useCallback(async (id: string, patch: Partial<SetLog>) => {
    await updateSet(id, { ...patch, completed: true, completedAt: Date.now() })
    await refresh()
  }, [refresh])

  const finish = useCallback(async () => {
    if (!workout) return
    await finishWorkout(workout.id)
    await refresh()
  }, [workout, refresh])

  return { workout, sets, start, startFromRoutine, addExerciseSet, completeSet, finish, isLoading }
}
