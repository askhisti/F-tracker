import { describe, it, expect } from 'vitest'
import {
  isContiguousBySection, regroupBySection, sectionHeadings, swapAt,
} from '../src/engines/routineSections'

// Lower A's real shape (legacy-ios/WorkoutPlan.swift L19-37): 4 ungrouped,
// then 3 "Knee Prehab", then 2 "Core" — used throughout as the reference
// valid, contiguous list.
const lowerA = [
  { name: 'Back Squat', section: '' },
  { name: 'Bulgarian Split Squat', section: '' },
  { name: 'Leg Press', section: '' },
  { name: 'Walking Lunge', section: '' },
  { name: 'Eccentric Step-Down', section: 'Knee Prehab' },
  { name: 'Terminal Knee Extension', section: 'Knee Prehab' },
  { name: 'Clamshells with Band', section: 'Knee Prehab' },
  { name: 'Dead Bug', section: 'Core' },
  { name: 'Plank', section: 'Core' },
]

describe('sectionHeadings', () => {
  it('prints a heading only on the first entry of each named run, and none for the ungrouped run', () => {
    const headings = sectionHeadings(lowerA)
    expect(headings).toEqual([
      null, null, null, null,
      'Knee Prehab', null, null,
      'Core', null,
    ])
  })

  it('prints no heading at all for an all-ungrouped list', () => {
    const list = [{ section: '' }, { section: '  ' }, { section: '' }]
    expect(sectionHeadings(list)).toEqual([null, null, null])
  })

  it('prints a heading again for a second, genuinely separate named run', () => {
    const list = [{ section: 'A' }, { section: '' }, { section: 'A' }]
    // Only meaningful once the list is contiguous-checked separately —
    // sectionHeadings itself just reports what it's given.
    expect(sectionHeadings(list)).toEqual(['A', null, 'A'])
  })
})

describe('isContiguousBySection — the invariant a reorder must never break', () => {
  it('is true for a validly grouped list', () => {
    expect(isContiguousBySection(lowerA)).toBe(true)
  })

  it('is true when every entry is ungrouped', () => {
    expect(isContiguousBySection([{ section: '' }, { section: '' }])).toBe(true)
  })

  it('reproduces the reported bug: moving the first "Knee Prehab" entry up by one splits the run', () => {
    // Exactly the Task 6 review's scenario: move-up on index 4 (Eccentric
    // Step-Down) swaps it with index 3 (Walking Lunge, ungrouped),
    // interleaving an ungrouped entry into the middle of "Knee Prehab".
    const afterMoveUp = swapAt(lowerA, 4, 3)
    expect(isContiguousBySection(afterMoveUp)).toBe(false)
  })

  it('allows reordering within the same section', () => {
    const swapped = swapAt(lowerA, 4, 5) // both "Knee Prehab"
    expect(isContiguousBySection(swapped)).toBe(true)
  })

  it('allows reordering within the ungrouped run', () => {
    const swapped = swapAt(lowerA, 0, 1) // both ungrouped
    expect(isContiguousBySection(swapped)).toBe(true)
  })

  it('is false when a named section is split by a different named section', () => {
    const list = [{ section: 'A' }, { section: 'B' }, { section: 'A' }]
    expect(isContiguousBySection(list)).toBe(false)
  })
})

describe('regroupBySection — repairing a direct section-field edit', () => {
  it('is a no-op on an already-contiguous list', () => {
    expect(regroupBySection(lowerA)).toEqual(lowerA)
  })

  it('closes the section-field route: renaming a middle entry to an existing distant section pulls it there', () => {
    // Renaming "Terminal Knee Extension" (index 5, "Knee Prehab") to "Core"
    // — the exact second route the review flagged, done via a field edit
    // rather than a reorder.
    const edited = lowerA.map((e, i) => (i === 5 ? { ...e, section: 'Core' } : e))
    expect(isContiguousBySection(edited)).toBe(false) // confirms the edit alone breaks it

    const repaired = regroupBySection(edited)
    expect(isContiguousBySection(repaired)).toBe(true)
    expect(sectionHeadings(repaired).filter((h) => h === 'Knee Prehab')).toHaveLength(1)
    expect(sectionHeadings(repaired).filter((h) => h === 'Core')).toHaveLength(1)
    // "Knee Prehab" keeps its remaining two members, in their original
    // relative order; the renamed entry joins "Core" ahead of its
    // pre-existing members.
    expect(repaired.map((e) => e.name)).toEqual([
      'Back Squat', 'Bulgarian Split Squat', 'Leg Press', 'Walking Lunge',
      'Eccentric Step-Down', 'Clamshells with Band',
      'Terminal Knee Extension', 'Dead Bug', 'Plank',
    ])
  })

  it('repairs the reported move-up scenario too, as a fallback to rejecting it outright', () => {
    const afterMoveUp = swapAt(lowerA, 4, 3)
    const repaired = regroupBySection(afterMoveUp)
    expect(isContiguousBySection(repaired)).toBe(true)
  })

  it('keeps blank-section entries in their own contiguous-by-construction block', () => {
    const list = [{ section: 'A' }, { section: '' }, { section: 'A' }, { section: '' }]
    const repaired = regroupBySection(list)
    expect(isContiguousBySection(repaired)).toBe(true)
    expect(repaired.map((e) => e.section)).toEqual(['A', 'A', '', ''])
  })
})

describe('swapAt', () => {
  it('swaps two positions without mutating the input', () => {
    const list = [{ n: 1 }, { n: 2 }, { n: 3 }]
    const swapped = swapAt(list, 0, 2)
    expect(swapped.map((x) => x.n)).toEqual([3, 2, 1])
    expect(list.map((x) => x.n)).toEqual([1, 2, 3])
  })
})
