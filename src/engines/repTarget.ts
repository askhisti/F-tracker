import type { RepTarget } from '../types'

const EACH_RE = /\beach\b/i
const SEC_RE = /\bsec\b/i
const SIDE_WORD_RE = /\b(leg|side)\b/i

/**
 * Parses a free-text `targetReps` string (as authored in the legacy iOS
 * programme) into a structured `RepTarget`. `text` is always the input
 * unchanged; every other field is `null`/`false` whenever parsing is not
 * certain.
 *
 * Per-side counts are deliberately never resolved to a number: "10 each leg"
 * could mean 10 total or 20 total and the source does not say, so `low`/
 * `high` stay `null` rather than guessing. A per-side *duration* has no such
 * ambiguity — "30 sec each" is 30 seconds of work per side — so that case
 * keeps its number.
 */
export function parseRepTarget(text: string): RepTarget {
  const trimmed = text.trim()
  if (trimmed === '') return { text, low: null, high: null, unit: null, perSide: false }

  const perSide = EACH_RE.test(trimmed)

  const rangeMatch = /^(\d+)\s*-\s*(\d+)/.exec(trimmed)
  if (rangeMatch) {
    if (SEC_RE.test(trimmed)) {
      // A per-side *duration* range is unambiguous — "30-45 sec each" is
      // 30-45 seconds of work per side — so it keeps its numbers.
      return { text, low: Number(rangeMatch[1]), high: Number(rangeMatch[2]), unit: 'seconds', perSide }
    }

    if (perSide) {
      // Same rule as the single-integer branch below, and now with the same
      // *unit* handling too: a per-side count range ("6-8 each leg") is
      // ambiguous — 6-8 total or 6-8 per leg? — so refuse to guess the
      // number, and only claim the unit is 'reps' when the noun is actually a
      // body part. "6-8 steps each way" counts steps, not reps, exactly as
      // "8 steps each way" does; this branch used to say 'reps' for both
      // while the single-integer branch said null, which made the two
      // disagree about identical wording. `15 steps each way` is real
      // programme content and Task 6 ships free-text authoring, so the range
      // form is plausible input rather than a hypothetical.
      const rest = trimmed.slice(rangeMatch[0].length).trim().toLowerCase()
      const unit = SIDE_WORD_RE.test(rest) ? 'reps' : null
      return { text, low: null, high: null, unit, perSide }
    }

    return {
      text,
      low: Number(rangeMatch[1]),
      high: Number(rangeMatch[2]),
      unit: 'reps',
      perSide,
    }
  }

  const singleMatch = /^(\d+)\b/.exec(trimmed)
  if (!singleMatch) return { text, low: null, high: null, unit: null, perSide }

  const num = Number(singleMatch[1])
  const rest = trimmed.slice(singleMatch[0].length).trim().toLowerCase()

  if (SEC_RE.test(rest)) {
    return { text, low: num, high: num, unit: 'seconds', perSide }
  }

  if (perSide) {
    // Ambiguous per-side rep count: refuse to guess a number. Unit is
    // 'reps' when the noun is a body part (leg/side); for anything else
    // (e.g. "steps") we don't know the unit either, so it stays null too.
    const unit = SIDE_WORD_RE.test(rest) ? 'reps' : null
    return { text, low: null, high: null, unit, perSide: true }
  }

  // Plain count, optionally suffixed with a word (e.g. "total") that does
  // not change the number.
  return { text, low: num, high: num, unit: 'reps', perSide: false }
}
