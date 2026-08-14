import { describe, it, expect, vi } from 'vitest'
import { ALL_EXERCISES } from '../src/lib/exercises'
import { EQUIPMENT_BY_ID } from '../src/data/equipment'
import { EQUIPMENT } from '../src/types'
import type { Equipment } from '../src/types'

describe('equipment', () => {
  it('assigns exactly one valid equipment value to every catalog exercise', () => {
    // `Exercise.equipment` is typed `Equipment`, so this `.includes` check is
    // unsatisfiable under `tsc` for any value that actually reaches this
    // array — it can't be what catches a real problem. What actually
    // guarantees every catalog id has a valid equipment value is the
    // import-time throw in src/lib/exercises.ts, covered separately below.
    const missing = ALL_EXERCISES.filter((e) => !EQUIPMENT.includes(e.equipment))
    expect(missing.map((e) => e.id)).toEqual([])
    expect(ALL_EXERCISES).toHaveLength(130)
  })

  it('throws at import time if any catalog id has no equipment entry', async () => {
    // The genuine guard is the throw in src/lib/exercises.ts when
    // EQUIPMENT_BY_ID has no entry for a catalog id — nothing above tests
    // that it actually fires, and a missing entry would otherwise crash the
    // whole app at import (before any assertion in this file could run), not
    // fail an assertion. Simulate a missing entry by mocking the equipment
    // module with one real id deleted, then re-importing exercises.ts fresh
    // and asserting the import itself rejects.
    const missingId = Object.keys(EQUIPMENT_BY_ID)[0]!
    const stubbed: Partial<Record<string, Equipment>> = { ...EQUIPMENT_BY_ID }
    delete stubbed[missingId]

    vi.resetModules()
    vi.doMock('../src/data/equipment', () => ({ EQUIPMENT_BY_ID: stubbed }))
    try {
      await expect(import('../src/lib/exercises')).rejects.toThrow(
        `EQUIPMENT_BY_ID: missing entry for exercise id "${missingId}"`,
      )
    } finally {
      vi.doUnmock('../src/data/equipment')
      vi.resetModules()
    }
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
