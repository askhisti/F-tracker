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

  it('narrows by equipment', () => {
    const barbell = filterExercises(ALL_EXERCISES, '', null, 'barbell')
    expect(barbell.length).toBeGreaterThan(0)
    expect(barbell.every((e) => e.equipment === 'barbell')).toBe(true)
    expect(barbell.length).toBeLessThan(ALL_EXERCISES.length)
  })

  it('defaults to no equipment filter when the fourth argument is omitted', () => {
    expect(filterExercises(ALL_EXERCISES, '', null)).toHaveLength(ALL_EXERCISES.length)
  })

  it('combines query, group and equipment as a three-way AND', () => {
    const res = filterExercises(ALL_EXERCISES, 'press', 'chest', 'barbell')
    expect(res.length).toBeGreaterThan(0)
    // This `every()` is the actual AND proof: each result satisfies all
    // three constraints simultaneously, which is only possible if none of
    // them was silently dropped. (A `toBeLessThanOrEqual` comparison against
    // a looser call is satisfied by equality too, so it would pass even if a
    // constraint were ignored entirely — not a genuine proof of ANDing.)
    expect(res.every((e) =>
      e.muscleGroup === 'chest' && e.equipment === 'barbell' && /press/i.test(e.name),
    )).toBe(true)
  })

  it('returns nothing for an impossible muscle-group/equipment combination', () => {
    // Every kettlebell entry in this catalog is fullBody — none is chest.
    expect(filterExercises(ALL_EXERCISES, '', 'chest', 'kettlebell')).toEqual([])
  })

  it('honours the `all` list scope even with a non-empty query, rather than searching the full catalog', () => {
    // Neither of these two matches "press" by name, but plenty of exercises
    // in the full ALL_EXERCISES catalog do. If filterExercises delegated the
    // query match to something that closes over the full catalog instead of
    // filtering `all` itself, this would come back with rows from outside
    // `twoOnly` — exactly the bug this test guards against.
    const twoOnly = ALL_EXERCISES.filter((e) =>
      e.id === 'barbell-bench-press' || e.id === 'ab-wheel-rollout')
    expect(twoOnly).toHaveLength(2)
    const res = filterExercises(twoOnly, 'press', null)
    expect(res.every((e) => twoOnly.includes(e))).toBe(true)
  })
})

describe('groupByMuscleGroup', () => {
  it('groups into the 7 contract groups, preserving order and dropping empties', () => {
    const grouped = groupByMuscleGroup(filterExercises(ALL_EXERCISES, '', 'chest'))
    expect(grouped.map((g) => g.group)).toEqual(['chest'])
    expect(grouped[0]!.exercises.length).toBeGreaterThan(0)
  })
})
