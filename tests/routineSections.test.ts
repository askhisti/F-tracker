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

  // Round 2 of the Task 6 review: blank is not exempt. A blank entry
  // stranded after a named run renders with no heading of its own (blank
  // never gets heading text) and so visually reads as belonging to
  // whatever heading precedes it — the same mis-attribution the original
  // finding described, just via a different section value.
  it('is false when a blank entry follows a named run — it would render under that section\'s heading', () => {
    const list = [{ section: 'A' }, { section: '' }]
    expect(isContiguousBySection(list)).toBe(false)
  })

  it('is false when the blank run exists but is not first, even if otherwise contiguous', () => {
    const list = [{ section: 'A' }, { section: 'A' }, { section: '' }, { section: '' }]
    expect(isContiguousBySection(list)).toBe(false)
  })

  it('is true when the blank run is first and every named run stays contiguous after it', () => {
    const list = [{ section: '' }, { section: 'A' }, { section: 'A' }, { section: 'B' }]
    expect(isContiguousBySection(list)).toBe(true)
  })

  it('reproduces review round 2\'s reorder route: walking a single-member section up past the blank run', () => {
    // Lower A with two of "Knee Prehab"'s three members cleared to blank
    // and already regrouped (as `updateExercise` would leave it): 6 blanks,
    // then the lone remaining "Knee Prehab" member (Eccentric Step-Down),
    // then "Core" — valid on its own. The old (blank-exempt) rule never
    // blocked this single member from walking upward one swap at a time,
    // ending with it first and the blanks stranded after it.
    const oneMemberSection = [
      lowerA[0]!, lowerA[1]!, lowerA[2]!, lowerA[3]!,
      { ...lowerA[5]!, section: '' }, // Terminal Knee Extension, cleared
      { ...lowerA[6]!, section: '' }, // Clamshells with Band, cleared
      lowerA[4]!, // Eccentric Step-Down — the sole remaining "Knee Prehab" member
      lowerA[7]!, lowerA[8]!, // Core, unaffected
    ]
    expect(isContiguousBySection(oneMemberSection)).toBe(true) // valid before any move

    const namedIndex = oneMemberSection.findIndex((e) => e.section === 'Knee Prehab')
    expect(oneMemberSection[namedIndex - 1]!.section).toBe('') // the blank it would swap with

    const afterOneSwapUp = swapAt(oneMemberSection, namedIndex, namedIndex - 1)
    expect(isContiguousBySection(afterOneSwapUp)).toBe(false) // blocked on the very first step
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
    // Round 2: the blank bucket is always hoisted to the front, not left
    // wherever it first occurred — spec §2.2's "ungrouped run first" is a
    // position rule, not just a naming one.
    expect(repaired.map((e) => e.section)).toEqual(['', '', 'A', 'A'])
  })

  // Round 2 of the Task 6 review: the duplicate-heading route was fixed,
  // but blank entries were still exempt from the contiguity rule, which
  // left the mis-attribution half of the original finding open — a blank
  // entry stranded after a named section renders with no heading of its
  // own and reads as belonging to that section.
  it('puts the blank bucket first even when a named section occurs first in the input', () => {
    // Exactly the review's route-1 reproduction: a fresh routine, two
    // blank exercises, "Warm-up" typed into the FIRST one's section.
    const list = [{ section: 'Warm-up' }, { section: '' }]
    const repaired = regroupBySection(list)
    expect(repaired.map((e) => e.section)).toEqual(['', 'Warm-up'])
    expect(isContiguousBySection(repaired)).toBe(true)
  })

  it('hoists a blank run stranded after a named section, restoring the invariant', () => {
    const list = [{ section: 'A' }, { section: 'A' }, { section: '' }, { section: '' }]
    expect(isContiguousBySection(list)).toBe(false) // confirms the input alone is invalid
    const repaired = regroupBySection(list)
    expect(repaired.map((e) => e.section)).toEqual(['', '', 'A', 'A'])
    expect(isContiguousBySection(repaired)).toBe(true)
  })
})

describe('the derived heading/section pairing (round 2): every non-heading entry shares its predecessor\'s section', () => {
  /**
   * Asserts the actual guarantee, not just that the raw `sectionHeadings`
   * array matches a hand-written expectation: walk the list once, and for
   * every entry either its heading text equals its own section (heading
   * printed), or its section equals the section of the run it's silently
   * continuing (no heading printed) — never a DIFFERENT section than
   * whatever heading (or blank run) precedes it.
   */
  function assertHonestPairing(list: readonly { section: string }[]) {
    const headings = sectionHeadings(list)
    let currentRunKey = ''
    list.forEach((item, i) => {
      const k = item.section.trim()
      if (headings[i] !== null) {
        expect(headings[i]).toBe(k)
        currentRunKey = k
      } else {
        expect(k).toBe(currentRunKey)
      }
    })
  }

  it('holds for the reference valid list', () => {
    assertHonestPairing(lowerA)
  })

  it('holds after repairing the section-field ("Warm-up") route', () => {
    assertHonestPairing(regroupBySection([{ section: 'Warm-up' }, { section: '' }]))
  })

  it('holds after repairing a blank run stranded at the tail', () => {
    assertHonestPairing(regroupBySection(
      [{ section: 'A' }, { section: 'A' }, { section: '' }, { section: '' }],
    ))
  })

  it('would have failed against the unrepaired route-1 input (proving the assertion is meaningful)', () => {
    expect(() => assertHonestPairing([{ section: 'Warm-up' }, { section: '' }])).toThrow()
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
