export type LoadTier = 'none' | 't5' | 't10' | 't15' | 't20' | 't25'

const DEFAULT_BAR_KG = 20

/**
 * Which competition plate colour a load reads as: the heaviest plate needed on
 * one side of the bar. This is the app's entire colour system — see the design
 * contract. Returns 'none' for anything that does not clear one 5 kg plate per
 * side, including bodyweight and invalid input.
 */
export function loadTier(weightKg: number | null, barKg = DEFAULT_BAR_KG): LoadTier {
  if (weightKg === null || !Number.isFinite(weightKg) || weightKg <= 0) return 'none'
  const perSide = (weightKg - barKg) / 2
  if (perSide >= 25) return 't25'
  if (perSide >= 20) return 't20'
  if (perSide >= 15) return 't15'
  if (perSide >= 10) return 't10'
  if (perSide >= 5) return 't5'
  return 'none'
}

const VARS: Record<LoadTier, string> = {
  none: 'var(--load-none)',
  t5: 'var(--load-5)',
  t10: 'var(--load-10)',
  t15: 'var(--load-15)',
  t20: 'var(--load-20)',
  t25: 'var(--load-25)',
}

export function loadTierVar(tier: LoadTier): string {
  return VARS[tier]
}
