import 'fake-indexeddb/auto'
import { describe, it, expect, beforeEach } from 'vitest'
import { FitnessDB } from '../src/db/schema'
import { setDb as setRepoDb, getSettings, patchSettings, listRoutines } from '../src/db/repo'
import { setDb as setSeedDb, seedIfEmpty } from '../src/db/seed'
import { todaysRoutine } from '../src/engines/cycle'

let db: FitnessDB
let dbCounter = 0

beforeEach(async () => {
  db = new FitnessDB(`test-cycle-anchor-${dbCounter++}`)
  setRepoDb(db)
  setSeedDb(db)
  await db.open()
})

describe('re-anchoring the cycle', () => {
  it('re-anchoring the cycle changes which routine today resolves to', async () => {
    await seedIfEmpty()
    const routines = await listRoutines()
    await patchSettings({ cycleStartDate: '2026-01-01' })
    const s1 = await getSettings()
    const a = todaysRoutine(routines, s1.cycleStartDate!, '2026-01-03')
    expect(a?.cycleDay).toBe(3)
    await patchSettings({ cycleStartDate: '2026-01-03' })
    const s2 = await getSettings()
    const b = todaysRoutine(routines, s2.cycleStartDate!, '2026-01-03')
    expect(b?.cycleDay).toBe(1)
  })

  it('stores the anchor as a local YYYY-MM-DD string, never a Date or epoch ms', async () => {
    await patchSettings({ cycleStartDate: '2026-03-29' })
    const s = await getSettings()
    expect(s.cycleStartDate).toBe('2026-03-29')
    expect(typeof s.cycleStartDate).toBe('string')
  })
})
