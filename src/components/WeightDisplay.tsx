import { loadTier, loadTierVar } from '../engines/load'
import styles from './WeightDisplay.module.css'

type Size = 'hero' | 'large' | 'inline'

interface Props {
  kg: number | null
  size?: Size
  placeholder?: string
}

function sizeClass(size: Size) {
  switch (size) {
    case 'hero': return styles.hero
    case 'large': return styles.large
    case 'inline': return styles.inline
  }
}

/**
 * The contract §6 motif: a big tight tabular numeral beside a small
 * uppercase wide-tracked unit, coloured by the load tier of the weight.
 *
 * null, 0, negative and non-finite values all render the placeholder —
 * never a tinted "0 kg" that reads as a real load.
 */
export function WeightDisplay({ kg, size = 'inline', placeholder = '—' }: Props) {
  const isRealLoad = kg !== null && Number.isFinite(kg) && kg > 0

  if (!isRealLoad) {
    return (
      <span className={`${styles.display} ${sizeClass(size)}`}>
        <span className={styles.numPlaceholder}>{placeholder}</span>
      </span>
    )
  }

  const tier = loadTier(kg)
  const color = loadTierVar(tier)

  return (
    <span className={`${styles.display} ${sizeClass(size)}`}>
      <span className={styles.num} style={{ color }}>{kg}</span>
      <span className={styles.unit}>kg</span>
    </span>
  )
}
