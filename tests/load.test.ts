import { describe, it, expect } from 'vitest'
import { loadTier, loadTierVar } from '../src/engines/load'

describe('loadTier', () => {
  it('is none for null, zero and negative', () => {
    expect(loadTier(null)).toBe('none')
    expect(loadTier(0)).toBe('none')
    expect(loadTier(-50)).toBe('none')
  })

  it('is none for NaN and Infinity', () => {
    expect(loadTier(NaN)).toBe('none')
    expect(loadTier(Infinity)).toBe('none')
  })

  it('is none when the load does not clear the bar', () => {
    expect(loadTier(20)).toBe('none')   // empty 20kg bar
    expect(loadTier(15)).toBe('none')   // below bar weight
  })

  it('reads the heaviest plate needed per side', () => {
    expect(loadTier(30)).toBe('t5')     // (30-20)/2 = 5
    expect(loadTier(40)).toBe('t10')    // 10
    expect(loadTier(50)).toBe('t15')    // 15
    expect(loadTier(60)).toBe('t20')    // 20
    expect(loadTier(70)).toBe('t25')    // 25
    expect(loadTier(200)).toBe('t25')   // 90, still red
  })

  it('rounds down to the tier actually reached', () => {
    expect(loadTier(59)).toBe('t15')    // 19.5 per side -> 15 is the heaviest reached
    expect(loadTier(69)).toBe('t20')    // 24.5
  })

  it('is none just under the smallest plate', () => {
    expect(loadTier(29)).toBe('none')   // 4.5 per side
  })

  it('accepts a custom bar weight', () => {
    expect(loadTier(30, 10)).toBe('t10')  // (30-10)/2 = 10
    expect(loadTier(30, 0)).toBe('t15')   // dumbbell/machine: 15
  })

  it('maps every tier to a token, and only to load tokens', () => {
    const tiers = ['none', 't5', 't10', 't15', 't20', 't25'] as const
    for (const t of tiers) {
      expect(loadTierVar(t)).toMatch(/^var\(--load-(none|5|10|15|20|25)\)$/)
    }
  })
})
