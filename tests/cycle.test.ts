import { describe, it, expect } from 'vitest'
import { todaysRoutine } from '../src/engines/cycle'
import type { Routine } from '../src/types'

/**
 * Builds a minimal Routine fixture. `cycle.ts` only reads cycleDay, deleted
 * and id (via the returned object), so the rest of the fields are filler.
 */
function makeRoutine(overrides: Partial<Routine> & { id: string; cycleDay: number | null }): Routine {
  return {
    name: overrides.id,
    subtitle: null,
    kind: 'training',
    estimatedMinutes: null,
    sortOrder: 0,
    updatedAt: 0,
    deleted: false,
    ...overrides,
  }
}

// Six cycle routines, cycleDay 1..6, in scrambled sortOrder / array order to
// prove the function sorts by cycleDay rather than trusting array position.
const SIX_DAY_CYCLE: Routine[] = [
  makeRoutine({ id: 'day4', cycleDay: 4 }),
  makeRoutine({ id: 'day1', cycleDay: 1 }),
  makeRoutine({ id: 'day6', cycleDay: 6 }),
  makeRoutine({ id: 'day2', cycleDay: 2 }),
  makeRoutine({ id: 'day5', cycleDay: 5 }),
  makeRoutine({ id: 'day3', cycleDay: 3 }),
]

const START = '2026-01-01'

// Guards the DST-crossing cases below (E3). vite.config.ts pins
// process.env.TZ to 'Europe/Berlin' precisely so those tests observe real
// DST transitions on any machine or CI runner — but a pin is only as good
// as its enforcement. Without this assertion, a runner that somehow escapes
// the pin (e.g. a test host that ignores TZ, or a future refactor that
// drops the pin) would silently make `new Date(y, m-1, d)` and
// `Date.UTC(y, m-1, d)` byte-identical: the DST tests would keep passing,
// but for the wrong reason — they'd have stopped discriminating naive
// local-time code from the correct UTC-anchored implementation, with zero
// warning that they'd gone vacuous. Fail loudly instead.
it('the test runner is pinned to Europe/Berlin, or the DST-crossing tests below are meaningless', () => {
  expect(Intl.DateTimeFormat().resolvedOptions().timeZone).toBe('Europe/Berlin')
})

describe('todaysRoutine', () => {
  it('day 0 gives cycleDay 1', () => {
    const r = todaysRoutine(SIX_DAY_CYCLE, START, '2026-01-01')
    expect(r?.cycleDay).toBe(1)
  })

  it('day 6 wraps to cycleDay 1', () => {
    const r = todaysRoutine(SIX_DAY_CYCLE, START, '2026-01-07')
    expect(r?.cycleDay).toBe(1)
  })

  it('a date before the start resolves without throwing or returning undefined', () => {
    const r = todaysRoutine(SIX_DAY_CYCLE, START, '2025-12-31')
    expect(r).not.toBeUndefined()
    expect(r).not.toBeNull()
  })

  it('an empty routine list returns null rather than crashing', () => {
    expect(todaysRoutine([], START, '2026-01-01')).toBeNull()
  })

  it('routines with cycleDay: null are excluded from the rotation', () => {
    const withStandalone: Routine[] = [
      ...SIX_DAY_CYCLE,
      makeRoutine({ id: 'standalone1', cycleDay: null }),
      makeRoutine({ id: 'standalone2', cycleDay: null }),
    ]
    // Walk every day of a lap; a standalone routine must never surface.
    for (let day = 0; day < 6; day++) {
      const date = `2026-01-0${day + 1}`
      const r = todaysRoutine(withStandalone, START, date)
      expect(r?.cycleDay).not.toBeNull()
      expect(['standalone1', 'standalone2']).not.toContain(r?.id)
    }
  })

  // --- E4 additional required tests ---

  describe('DST-crossing spans (E3)', () => {
    // Germany's 2026 spring-forward transition is 29 March. A local-time
    // subtraction of two local midnights spans only 23 hours that night, so
    // dividing by 24h either floors to 1 day (instead of 2) or, depending on
    // rounding, otherwise miscounts — shifting the whole cycle by a day.
    // Anchoring both dates at UTC midnight (Date.UTC) keeps every span an
    // exact whole multiple of 86_400_000 ms regardless of DST.
    it('2026-03-28 to 2026-03-30 is exactly 2 days of cycle movement (spring forward)', () => {
      const before = todaysRoutine(SIX_DAY_CYCLE, '2026-03-28', '2026-03-28')
      const after = todaysRoutine(SIX_DAY_CYCLE, '2026-03-28', '2026-03-30')
      expect(before?.cycleDay).toBe(1)
      expect(after?.cycleDay).toBe(3) // 2 days elapsed -> cycleDay 3
    })

    // Autumn transition: 25 October 2026 (fall back, clocks gain an hour).
    it('2026-10-24 to 2026-10-26 is exactly 2 days of cycle movement (fall back)', () => {
      const before = todaysRoutine(SIX_DAY_CYCLE, '2026-10-24', '2026-10-24')
      const after = todaysRoutine(SIX_DAY_CYCLE, '2026-10-24', '2026-10-26')
      expect(before?.cycleDay).toBe(1)
      expect(after?.cycleDay).toBe(3)
    })
  })

  it('every day of a full cycle maps correctly, including a second lap', () => {
    const expected = [1, 2, 3, 4, 5, 6]
    for (let day = 0; day <= 5; day++) {
      const date = new Date(Date.UTC(2026, 0, 1 + day)).toISOString().slice(0, 10)
      const r = todaysRoutine(SIX_DAY_CYCLE, START, date)
      expect(r?.cycleDay).toBe(expected[day])
    }
    // day 6 wraps back to cycleDay 1 (already covered above, re-asserted here for the full-lap narrative)
    expect(todaysRoutine(SIX_DAY_CYCLE, START, '2026-01-07')?.cycleDay).toBe(1)
    // day 12 and day 13 prove the wrap beyond a single lap
    expect(todaysRoutine(SIX_DAY_CYCLE, START, '2026-01-13')?.cycleDay).toBe(1) // day 12
    expect(todaysRoutine(SIX_DAY_CYCLE, START, '2026-01-14')?.cycleDay).toBe(2) // day 13
  })

  it('a date before the start resolves via the negative-modulo guard', () => {
    // 1 day before start
    expect(todaysRoutine(SIX_DAY_CYCLE, START, '2025-12-31')?.cycleDay).toBe(6)
    // 7 days before start (one full cycle earlier than the -1 case, so still day 6)
    expect(todaysRoutine(SIX_DAY_CYCLE, START, '2025-12-25')?.cycleDay).toBe(6)
  })

  it('cycleDay: null routines are excluded even amongst the 6 cycle routines', () => {
    const withStandalone: Routine[] = [
      ...SIX_DAY_CYCLE,
      makeRoutine({ id: 'standalone1', cycleDay: null }),
      makeRoutine({ id: 'standalone2', cycleDay: null }),
    ]
    // Still a 6-day cycle: day 6 (index 6) wraps back to cycleDay 1, same as
    // the un-augmented list.
    expect(todaysRoutine(withStandalone, START, '2026-01-07')?.cycleDay).toBe(1)
  })

  it('soft-deleted routines are excluded, shrinking the cycle', () => {
    // Deleting cycleDay:3 leaves a 5-day cycle over the remaining five
    // (cycleDay 1,2,4,5,6, in that ascending order). This is intentional:
    // the cycle rotates over the routines that currently exist, not a fixed
    // slot count — a deleted routine leaves no gap.
    const withDeletion: Routine[] = SIX_DAY_CYCLE.map((r) =>
      r.cycleDay === 3 ? { ...r, deleted: true } : r,
    )
    const order = [1, 2, 4, 5, 6]
    for (let day = 0; day < 5; day++) {
      const date = new Date(Date.UTC(2026, 0, 1 + day)).toISOString().slice(0, 10)
      const r = todaysRoutine(withDeletion, START, date)
      expect(r?.cycleDay).toBe(order[day])
      expect(r?.id).not.toBe('day3')
    }
    // day 5 (index 5) wraps back to cycleDay 1 over the 5-routine cycle.
    expect(todaysRoutine(withDeletion, START, '2026-01-06')?.cycleDay).toBe(1)
  })

  it('only standalone routines (all cycleDay: null) returns null', () => {
    const allStandalone: Routine[] = [
      makeRoutine({ id: 's1', cycleDay: null }),
      makeRoutine({ id: 's2', cycleDay: null }),
    ]
    expect(todaysRoutine(allStandalone, START, '2026-01-01')).toBeNull()
  })
})
