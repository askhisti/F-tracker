import { describe, it, expect } from 'vitest'
import { ALL_EXERCISES } from '../src/lib/exercises'
import { EQUIPMENT_BY_ID } from '../src/data/equipment'
import { EQUIPMENT } from '../src/types'

describe('equipment', () => {
  it('assigns exactly one valid equipment value to every catalog exercise', () => {
    const missing = ALL_EXERCISES.filter((e) => !EQUIPMENT.includes(e.equipment))
    expect(missing.map((e) => e.id)).toEqual([])
    expect(ALL_EXERCISES).toHaveLength(130)
  })

  it('has no equipment entry for an id that is not in the catalog', () => {
    const ids = new Set(ALL_EXERCISES.map((e) => e.id))
    expect(Object.keys(EQUIPMENT_BY_ID).filter((id) => !ids.has(id))).toEqual([])
  })

  it('files the programme band movements as band, not bodyweight', () => {
    for (const id of ['terminal-knee-extension', 'clamshells-with-band', 'lateral-band-walk']) {
      expect(EQUIPMENT_BY_ID[id]).toBe('band')
    }
  })

  it('agrees with the name where the name states the implement', () => {
    for (const e of ALL_EXERCISES) {
      if (/^barbell\b/i.test(e.name)) expect(e.equipment).toBe('barbell')
      if (/^cable\b/i.test(e.name)) expect(e.equipment).toBe('cable')
      if (/^machine\b/i.test(e.name)) expect(e.equipment).toBe('machine')
      if (/^dumbbell\b/i.test(e.name)) expect(e.equipment).toBe('dumbbell')
    }
  })
})
