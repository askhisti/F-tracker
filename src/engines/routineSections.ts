/**
 * Pure helpers for grouping a routine's ordered exercise list by `section`
 * (spec §2.2: "grouping consecutive entries by section, with the ungrouped
 * run first"). Kept independent of `RoutineEditScreen` so the grouping
 * invariant has direct unit coverage rather than being buried inside a
 * component and only ever checked through an e2e flow.
 *
 * The invariant: no entry may ever render under a heading whose `section`
 * it does not have, and a named section must never print its heading more
 * than once. That invariant covers the ungrouped run too, not just named
 * sections — an entry with a blank `section` that isn't part of the single
 * run at the very head of the list would render with no heading of its
 * own (blank sections never get heading text) and so would visually read
 * as belonging to whatever named section precedes it, even though it does
 * not have that section. Spec §2.2 says the same thing positionally: "the
 * ungrouped run first".
 *
 * So there are two rules, both enforced together:
 *   1. Every section value's entries — blank included — form exactly one
 *      contiguous run.
 *   2. The blank run, if any exists, is the first run.
 *
 * Three edits can otherwise break this — reordering via move-up/move-down,
 * typing a section name into an entry that lands it between two other
 * same-named entries it isn't actually grouped with, and (found while
 * fixing the second of those) adding a new exercise, which always starts
 * blank and would otherwise land at the tail after any existing named
 * sections. All three are closed the same way, applied at the point of
 * each edit rather than patched up only in rendering:
 *
 *   - `isContiguousBySection` refuses a prospective reorder that would
 *     violate either rule.
 *   - `regroupBySection` repairs a direct `section` edit (or a new
 *     exercise being appended) by stably moving same-key entries back
 *     together, and hoisting the blank run to the front if it isn't
 *     already there.
 */

/**
 * `section` is `string | null` (not just `string`) so this module works
 * directly against both representations in play: `RoutineExercise.section`
 * (the stored shape, blank is `null`) and `RoutineEditScreen`'s draft shape
 * (blank is `''`, an ordinary form value). A plain `string` already
 * satisfies this structurally, so callers using either never need to map.
 */
export interface Sectioned {
  section: string | null
}

const key = (section: string | null): string => (section ?? '').trim()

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
 * True when every `section` value's entries — blank included — form a
 * single contiguous run, AND the blank run (if one exists) is the first
 * run in the list. A list failing either half can never render its
 * groups honestly: a repeated named section would need to print its
 * heading more than once, and a blank entry stranded after some named
 * section would render with no heading of its own and so read as
 * belonging to that section despite not carrying it.
 */
export function isContiguousBySection<T extends Sectioned>(list: readonly T[]): boolean {
  const seen = new Set<string>()
  let prevKey: string | null = null
  for (const item of list) {
    const k = key(item.section)
    if (k !== prevKey && seen.has(k)) return false
    seen.add(k)
    prevKey = k
  }

  const hasBlank = list.some((item) => key(item.section) === '')
  if (hasBlank && key(list[0]!.section) !== '') return false

  return true
}

/**
 * Stably regroups entries so every `section` value's members become
 * contiguous, with the blank ("ungrouped") bucket always placed first —
 * per spec §2.2 — regardless of where it first appeared in the input.
 * Every other distinct section (in first-occurrence order) becomes one
 * block after it, members keeping their original relative order within
 * their block.
 *
 * Applied after any edit that can introduce a blank or duplicate a named
 * key in the wrong place: a `section` field edit (typing an existing
 * section's exact name into an entry elsewhere would otherwise interleave
 * it into that section's run without moving it there) and adding a new
 * exercise (which always starts blank, and would otherwise land after any
 * existing named sections at the tail of the array).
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

  const blankIndex = order.indexOf('')
  if (blankIndex > 0) {
    order.splice(blankIndex, 1)
    order.unshift('')
  }

  return order.flatMap((k) => buckets.get(k)!)
}

/**
 * For each entry, the heading text to render immediately before it, or
 * `null` for no heading. A heading is text only on the entry where its
 * section's run begins; a blank section never gets heading text at all
 * (an ungrouped run reads as "first and separate", not a named group).
 *
 * Assumes `isContiguousBySection(list)` holds — under that precondition
 * every entry that renders with no heading is guaranteed to share its
 * section with whatever heading (or lack of one, for the blank run)
 * precedes it, so it can never be mistaken for belonging to a section it
 * does not have.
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
