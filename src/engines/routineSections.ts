/**
 * Pure helpers for grouping a routine's ordered exercise list by `section`
 * (spec §2.2: "grouping consecutive entries by section, with the ungrouped
 * run first"). Kept independent of `RoutineEditScreen` so the grouping
 * invariant has direct unit coverage rather than being buried inside a
 * component and only ever checked through an e2e flow.
 *
 * The invariant: no entry may ever render under a heading whose `section`
 * it does not have, and a named section must never print its heading more
 * than once. Two edits can otherwise break it — reordering via move-up/
 * move-down, and typing a section name into an entry that lands it between
 * two other same-named entries it isn't actually grouped with — so both are
 * closed by the same rule, applied at the point of each edit rather than
 * patched up only in rendering:
 *
 *   - `isContiguousBySection` refuses a prospective reorder that would
 *     split a named section's members into two runs.
 *   - `regroupBySection` repairs a direct `section` edit by stably moving
 *     same-named entries back together.
 *
 * An ungrouped entry (`section` blank) is deliberately exempt from the
 * contiguity check: spec §2.2 treats the ungrouped run as "not a group",
 * so there is no heading text it could ever duplicate.
 */

export interface Sectioned {
  section: string
}

const key = (section: string): string => section.trim()

/** Swaps two positions without mutating the input — used to preview a
 *  prospective move before deciding whether to allow it. */
export function swapAt<T>(list: readonly T[], a: number, b: number): T[] {
  const next = [...list]
  const tmp = next[a]!
  next[a] = next[b]!
  next[b] = tmp
  return next
}

/**
 * True when every non-blank `section` value's entries form a single
 * contiguous run. A list failing this can never render its groups
 * honestly: the named section would need to print its heading more than
 * once, and whatever sits between the two prints would visually read as
 * belonging to it despite not carrying that section.
 */
export function isContiguousBySection<T extends Sectioned>(list: readonly T[]): boolean {
  const seen = new Set<string>()
  let prevKey = ''
  for (const item of list) {
    const k = key(item.section)
    if (k !== '' && k !== prevKey && seen.has(k)) return false
    if (k !== '') seen.add(k)
    prevKey = k
  }
  return true
}

/**
 * Stably regroups entries so every `section` value's members become
 * contiguous: each distinct section (in first-occurrence order) becomes
 * one block, members keeping their original relative order within it.
 * Blank sections form their own block the same way.
 *
 * Applied right after a `section` field edit — typing an existing
 * section's exact name into an entry elsewhere in the list would
 * otherwise interleave it into that section's run without moving it
 * there, breaking the contiguity invariant from the read side.
 */
export function regroupBySection<T extends Sectioned>(list: readonly T[]): T[] {
  const order: string[] = []
  const buckets = new Map<string, T[]>()
  for (const item of list) {
    const k = key(item.section)
    if (!buckets.has(k)) {
      buckets.set(k, [])
      order.push(k)
    }
    buckets.get(k)!.push(item)
  }
  return order.flatMap((k) => buckets.get(k)!)
}

/**
 * For each entry, the heading text to render immediately before it, or
 * `null` for no heading. A heading is text only on the entry where its
 * section's run begins; a blank section never gets heading text at all
 * (an ungrouped run reads as "first and separate", not a named group).
 *
 * Assumes `isContiguousBySection(list)` holds — under that precondition a
 * named section's heading can only ever be emitted once.
 */
export function sectionHeadings<T extends Sectioned>(list: readonly T[]): (string | null)[] {
  const out: (string | null)[] = []
  let prevKey = ''
  for (const item of list) {
    const k = key(item.section)
    out.push(k !== '' && k !== prevKey ? k : null)
    prevKey = k
  }
  return out
}
