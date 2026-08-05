import type { LoadTier } from '../engines/load'
import { loadTierVar } from '../engines/load'
import styles from './LoadSpine.module.css'

interface Props {
  tier: LoadTier
  intensity?: number
}

/**
 * The contract §5 signature: a 3px full-height rule down the left edge of
 * every session/exercise/set row. Colour is the row's load tier; opacity
 * scales with volume relative to the heaviest row visible.
 *
 * intensity is clamped to 0.25..1 so a light row is still visible, and
 * defaults to 1 (fully visible) when missing or non-finite rather than 0.
 */
export function LoadSpine({ tier, intensity }: Props) {
  const raw = intensity === undefined || !Number.isFinite(intensity) ? 1 : intensity
  const opacity = Math.min(1, Math.max(0.25, raw))

  return (
    <span
      className={styles.spine}
      style={{ background: loadTierVar(tier), opacity }}
      aria-hidden="true"
    />
  )
}
