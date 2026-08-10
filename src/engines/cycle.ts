import type { Routine } from '../types'

const MS_PER_DAY = 86_400_000

/**
 * Parses a 'YYYY-MM-DD' local-date string as a UTC midnight instant.
 *
 * Both `cycleStartDate` and `today` are local calendar dates (no time-of-day,
 * no timezone). Building local `Date` objects and subtracting them would
 * make the span sensitive to DST transitions: across Germany's spring/autumn
 * transitions, two local midnights are 23 or 25 hours apart, so a
 * local-time subtraction divided by 24h yields a fractional day count and,
 * once floored, shifts the whole cycle by a day. Anchoring both dates at UTC
 * midnight makes every span an exact whole multiple of `MS_PER_DAY`, because
 * no DST applies in UTC.
 */
function utcMidnight(dateStr: string): number {
  const parts = dateStr.split('-').map(Number)
  const y = parts[0] ?? 0
  const m = parts[1] ?? 1
  const d = parts[2] ?? 1
  return Date.UTC(y, m - 1, d)
}

/**
 * What does the rotating cycle say to train today?
 *
 * Ports `WorkoutPlan.template(for:cycleStartDate:calendar:)`
 * (legacy-ios/WorkoutPlan.swift:6-16), with two deliberate deviations:
 *
 * 1. An empty (post-filter) list returns `null`, not a hardcoded default
 *    plan — we have no default programme to fall back to, and inventing one
 *    would be invented content.
 * 2. The cycle is indexed over routines filtered to those actually in the
 *    rotation, ordered by `cycleDay` ascending — not by raw array position.
 *    This is this function's job so callers never have to re-implement the
 *    filter: it excludes any routine with `deleted: true` and any with
 *    `cycleDay === null` (standalone routines, outside the rotation).
 *    Consequently, soft-deleting a cycle routine shrinks the cycle to the
 *    remaining count (e.g. deleting one of 6 leaves a 5-day cycle) — this is
 *    intentional: the cycle rotates over the routines that currently exist,
 *    not a fixed slot count.
 *
 * Never throws, never returns `undefined`.
 */
export function todaysRoutine(
  routines: Routine[],
  cycleStartDate: string,
  today: string,
): Routine | null {
  // A type predicate rather than a plain callback, so `cycleDay` is genuinely
  // `number` in the comparator below instead of needing an `as number` cast
  // that TypeScript takes on trust. The runtime behaviour is identical; what
  // changes is that the filter and the sort can no longer drift apart
  // unnoticed.
  const cycleRoutines = routines
    .filter((r): r is Routine & { cycleDay: number } => !r.deleted && r.cycleDay !== null)
    .sort((a, b) => a.cycleDay - b.cycleDay)

  const count = cycleRoutines.length
  if (count === 0) return null

  const start = utcMidnight(cycleStartDate)
  const now = utcMidnight(today)
  const daysElapsed = Math.round((now - start) / MS_PER_DAY)

  // Double-modulo guard, kept exactly as the Swift original: JavaScript's `%`
  // returns a negative result for negative operands too, so a cycleStartDate
  // in the future (today before start) must still resolve to a valid index.
  const cycleIndex = ((daysElapsed % count) + count) % count

  return cycleRoutines[cycleIndex] ?? null
}
