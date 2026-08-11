import { readFileSync } from 'node:fs'
import { describe, it, expect } from 'vitest'
import { parseRepTarget } from '../src/engines/repTarget'
import type { RepTarget } from '../src/types'

interface Case {
  input: string
  low: number | null
  high: number | null
  unit: RepTarget['unit']
  perSide: boolean
}

// All 20 distinct `targetReps:` strings from legacy-ios/WorkoutPlan.swift
// (40 occurrences total), plus the two failure cases from the brief.
const cases: Case[] = [
  { input: '5', low: 5, high: 5, unit: 'reps', perSide: false },
  { input: '12', low: 12, high: 12, unit: 'reps', perSide: false },
  { input: '15', low: 15, high: 15, unit: 'reps', perSide: false },
  { input: '20', low: 20, high: 20, unit: 'reps', perSide: false },
  { input: '5-6', low: 5, high: 6, unit: 'reps', perSide: false },
  { input: '6-8', low: 6, high: 8, unit: 'reps', perSide: false },
  { input: '8-10', low: 8, high: 10, unit: 'reps', perSide: false },
  { input: '10-12', low: 10, high: 12, unit: 'reps', perSide: false },
  { input: '12-15', low: 12, high: 15, unit: 'reps', perSide: false },
  { input: '45 sec', low: 45, high: 45, unit: 'seconds', perSide: false },
  { input: '30 sec each', low: 30, high: 30, unit: 'seconds', perSide: true },
  { input: '20 total', low: 20, high: 20, unit: 'reps', perSide: false },
  { input: '10 each leg', low: null, high: null, unit: 'reps', perSide: true },
  { input: '12 each leg', low: null, high: null, unit: 'reps', perSide: true },
  { input: '15 each leg', low: null, high: null, unit: 'reps', perSide: true },
  { input: '20 each leg', low: null, high: null, unit: 'reps', perSide: true },
  { input: '10 each side', low: null, high: null, unit: 'reps', perSide: true },
  { input: '12 each side', low: null, high: null, unit: 'reps', perSide: true },
  { input: '20 each side', low: null, high: null, unit: 'reps', perSide: true },
  { input: '15 steps each way', low: null, high: null, unit: null, perSide: true },
]

describe('parseRepTarget', () => {
  for (const c of cases) {
    it(`parses "${c.input}"`, () => {
      const result = parseRepTarget(c.input)
      expect(result).toEqual<RepTarget>({
        text: c.input,
        low: c.low,
        high: c.high,
        unit: c.unit,
        perSide: c.perSide,
      })
    })
  }

  it('parses empty string with all fields null/false', () => {
    expect(parseRepTarget('')).toEqual<RepTarget>({
      text: '', low: null, high: null, unit: null, perSide: false,
    })
  })

  it('parses an unparseable string as all null / perSide false, preserving text', () => {
    const input = 'as many as possible'
    expect(parseRepTarget(input)).toEqual<RepTarget>({
      text: input, low: null, high: null, unit: null, perSide: false,
    })
  })

  it('preserves text verbatim including surrounding whitespace', () => {
    const input = '  12  '
    const result = parseRepTarget(input)
    expect(result.text).toBe(input)
    expect(result.low).toBe(12)
    expect(result.high).toBe(12)
  })
})

describe('F3: per-side ambiguity in the range branch', () => {
  // No string in the legacy programme combines a range with "each" — the
  // free-text rep-target field (Task 6) makes this reachable for the first
  // time. A per-side *count* range is exactly as ambiguous as a per-side
  // single count ("6-8 each leg": 6-8 total, or 6-8 per leg?), so it must
  // refuse to guess, same as the single-integer branch already does. A
  // per-side *duration* range has no such ambiguity and keeps its numbers.
  it('refuses to guess a per-side rep-count range: "6-8 each leg"', () => {
    expect(parseRepTarget('6-8 each leg')).toEqual<RepTarget>({
      text: '6-8 each leg', low: null, high: null, unit: 'reps', perSide: true,
    })
  })

  it('refuses to guess a per-side rep-count range: "10-12 each side"', () => {
    expect(parseRepTarget('10-12 each side')).toEqual<RepTarget>({
      text: '10-12 each side', low: null, high: null, unit: 'reps', perSide: true,
    })
  })

  it('keeps its numbers for an unambiguous per-side duration range', () => {
    expect(parseRepTarget('30-45 sec each')).toEqual<RepTarget>({
      text: '30-45 sec each', low: 30, high: 45, unit: 'seconds', perSide: true,
    })
  })

  // Task 8: the range branch used to hardcode `unit: 'reps'` for every
  // non-seconds per-side value, while the single-integer branch only claims
  // 'reps' when the noun is a body part. So "8 steps each way" gave
  // `unit: null` and "6-8 steps each way" gave `unit: 'reps'` — the two
  // branches disagreeing about identical wording. `15 steps each way` is real
  // programme content (Lower B's Lateral Band Walk), so the range form is
  // plausible free-text input, not a hypothetical.
  it('claims no unit for a per-side range whose noun is not a body part: "6-8 steps each way"', () => {
    expect(parseRepTarget('6-8 steps each way')).toEqual<RepTarget>({
      text: '6-8 steps each way', low: null, high: null, unit: null, perSide: true,
    })
  })

  it('agrees with the single-integer branch on the same wording', () => {
    const single = parseRepTarget('15 steps each way')
    const range = parseRepTarget('15-20 steps each way')
    expect(range.unit).toBe(single.unit)
    expect(range.perSide).toBe(single.perSide)
    expect(range.low).toBeNull()
    expect(range.high).toBeNull()
  })
})

describe('legacy-ios/WorkoutPlan.swift targetReps strings', () => {
  // Relative to the project root, which is vitest's working directory (see
  // vitest.config.ts / `npm test`) — avoids depending on `node:path` or
  // `__dirname`, neither of which have type declarations in this project
  // (no `@types/node`, and the brief forbids adding new dependencies).
  const source = readFileSync('legacy-ios/WorkoutPlan.swift', 'utf-8')
  const matches = Array.from(source.matchAll(/targetReps:\s*"([^"]*)"/g)).map((m) => m[1]!)

  it('finds exactly 40 targetReps occurrences and 20 distinct values', () => {
    expect(matches).toHaveLength(40)
    expect(new Set(matches).size).toBe(20)
  })

  it('parses every distinct targetReps string without throwing, preserving text', () => {
    const distinct = Array.from(new Set(matches))
    for (const text of distinct) {
      expect(() => parseRepTarget(text)).not.toThrow()
      const result = parseRepTarget(text)
      expect(result.text).toBe(text)
    }
  })
})
