import raw from '../data/exercises.json'
import type { Exercise, Tracks } from '../types'

export const ALL_EXERCISES = raw as Exercise[]

const byId = new Map(ALL_EXERCISES.map((e) => [e.id, e]))

export const exerciseById = (id: string): Exercise | undefined => byId.get(id)

export function tracksFor(id: string): Tracks {
  const e = byId.get(id)
  if (!e) throw new Error(`Unknown exercise id: ${id}`)
  return e.tracks
}

/** Subsequence match so "bnch" finds "Barbell Bench Press". */
export function searchExercises(query: string): Exercise[] {
  const q = query.trim().toLowerCase()
  if (!q) return [...ALL_EXERCISES]
  const matches = (name: string) => {
    const n = name.toLowerCase()
    let i = 0
    for (const ch of n) if (ch === q[i]) i++
    return i === q.length
  }
  return ALL_EXERCISES.filter(
    (e) => e.name.toLowerCase().includes(q) || matches(e.name),
  )
}
