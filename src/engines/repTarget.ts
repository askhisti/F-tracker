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
    const unit = SEC_RE.test(trimmed) ? 'seconds' : 'reps'

    if (perSide && unit !== 'seconds') {
      // Same rule as the single-integer branch below: a per-side *count*
      // range ("6-8 each leg") is ambiguous — 6-8 total or 6-8 per leg? —
      // so refuse to guess. A per-side *duration* range is unambiguous and
      // keeps its numbers (handled by falling through to the `unit ===
      // 'seconds'` case, which never reaches this branch).
      return { text, low: null, high: null, unit, perSide }
    }

    return {
      text,
      low: Number(rangeMatch[1]),
      high: Number(rangeMatch[2]),
      unit,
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
