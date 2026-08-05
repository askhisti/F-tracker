import type { ReactNode } from 'react'
import styles from './Card.module.css'

interface Props {
  children: ReactNode
  muted?: boolean
}

/**
 * Material depth via surface and hairline, not drop shadows. `--bg-raised`
 * by default; `muted` sinks to `--bg-sunken` for de-emphasised content.
 */
export function Card({ children, muted = false }: Props) {
  return (
    <div className={`${styles.card} ${muted ? styles.muted : ''}`}>
      {children}
    </div>
  )
}
