import { describe, it, expect } from 'vitest'
import { ALL_EXERCISES } from '../src/lib/exercises'
import { filterExercises, groupByMuscleGroup } from '../src/engines/pickerFilter'

describe('filterExercises', () => {
  it('returns everything when no query and no group filter', () => {
    expect(filterExercises(ALL_EXERCISES, '', null)).toHaveLength(ALL_EXERCISES.length)
  })

  it('narrows by muscle group', () => {
    const legs = filterExercises(ALL_EXERCISES, '', 'legs')
    expect(legs.length).toBeGreaterThan(0)
    expect(legs.every((e) => e.muscleGroup === 'legs')).toBe(true)
    expect(legs.length).toBeLessThan(ALL_EXERCISES.length)
  })

  it('combines query and group as AND, not OR', () => {
    const res = filterExercises(ALL_EXERCISES, 'squat', 'legs')
    expect(res.length).toBeGreaterThan(0)
    expect(res.every((e) => e.muscleGroup === 'legs' && /squat/i.test(e.name))).toBe(true)
    expect(filterExercises(ALL_EXERCISES, 'squat', 'chest')).toHaveLength(0)
  })

  it('keeps the subsequence match so "bnch" still finds the bench press', () => {
    expect(filterExercises(ALL_EXERCISES, 'bnch', null).map((e) => e.id))
      .toContain('barbell-bench-press')
  })
})

describe('groupByMuscleGroup', () => {
  it('groups into the 7 contract groups, preserving order and dropping empties', () => {
    const grouped = groupByMuscleGroup(filterExercises(ALL_EXERCISES, '', 'chest'))
    expect(grouped.map((g) => g.group)).toEqual(['chest'])
    expect(grouped[0]!.exercises.length).toBeGreaterThan(0)
  })
})
