import 'fake-indexeddb/auto'
import { describe, it, expect, beforeEach } from 'vitest'
import { FitnessDB } from '../src/db/schema'
import { setDb, getSettings, getSettingsSnapshot, patchSettings } from '../src/db/repo'
import { SETTINGS_ID } from '../src/types'
import type { AppSettings } from '../src/types'

let db: FitnessDB
let dbCounter = 0

beforeEach(async () => {
  db = new FitnessDB(`test-settings-values-${dbCounter++}`)
  setDb(db)
  await db.open()
})

/**
 * Writes a raw settings row the way it would have existed before
 * `barWeightKg`/`availablePlates`/`defaultRestSeconds` existed — simulating
 * a row this app itself wrote months ago, under the old `AppSettings` shape.
 */
async function putLegacyRow(): Promise<void> {
  await db.settings.put({
    id: SETTINGS_ID, seededAt: null, cycleStartDate: null,
    updatedAt: Date.now(), deleted: false,
  } as AppSettings)
}

describe('settings: bar weight, plates, default rest', () => {
  it('defaults the new fields for a settings row written before they existed', async () => {
    await putLegacyRow()
    const s = await getSettings()
    expect(s.barWeightKg).toBe(20)
    expect(s.availablePlates).toEqual([25, 20, 15, 10, 5, 2.5, 1.25])
    expect(s.defaultRestSeconds).toBe(120)
  })

  it('getSettingsSnapshot also defaults a pre-existing row without the new fields', async () => {
    await putLegacyRow()
    const s = await getSettingsSnapshot()
    expect(s?.barWeightKg).toBe(20)
    expect(s?.availablePlates).toEqual([25, 20, 15, 10, 5, 2.5, 1.25])
    expect(s?.defaultRestSeconds).toBe(120)
  })

  it('round-trips edited values', async () => {
    await patchSettings({ barWeightKg: 15, availablePlates: [20, 10, 5], defaultRestSeconds: 90 })
    const s = await getSettings()
    expect(s.barWeightKg).toBe(15)
    expect(s.availablePlates).toEqual([20, 10, 5])
    expect(s.defaultRestSeconds).toBe(90)
  })

  it('rejects a negative or zero bar weight rather than storing it', async () => {
    await expect(patchSettings({ barWeightKg: 0 })).rejects.toThrow()
    await expect(patchSettings({ barWeightKg: -5 })).rejects.toThrow()
    const s = await getSettings()
    expect(s.barWeightKg).toBe(20) // unchanged — the bad write never landed
  })

  it('rejects a zero or negative default rest rather than storing it', async () => {
    await expect(patchSettings({ defaultRestSeconds: 0 })).rejects.toThrow()
    await expect(patchSettings({ defaultRestSeconds: -30 })).rejects.toThrow()
    const s = await getSettings()
    expect(s.defaultRestSeconds).toBe(120) // unchanged
  })

  it('rejects an empty plates list, and a list containing a non-positive entry', async () => {
    await expect(patchSettings({ availablePlates: [] })).rejects.toThrow()
    await expect(patchSettings({ availablePlates: [20, 0, 5] })).rejects.toThrow()
    await expect(patchSettings({ availablePlates: [20, -5] })).rejects.toThrow()
    const s = await getSettings()
    expect(s.availablePlates).toEqual([25, 20, 15, 10, 5, 2.5, 1.25]) // unchanged
  })
})
