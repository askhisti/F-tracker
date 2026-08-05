import type { ReactNode } from 'react'
import type { LoadTier } from '../engines/load'
import { LoadSpine } from './LoadSpine'
import styles from './Row.module.css'

interface Props {
  spine?: { tier: LoadTier; intensity?: number }
  title: string
  meta?: string
  right?: ReactNode
  onClick?: () => void
}

/**
 * A session/exercise/set row. Renders as a <button> when onClick is
 * supplied, and a <div> otherwise — never a div with a click handler,
 * because that is unreachable by keyboard.
 *
 * `meta` (e.g. a date) uses --text-dim rather than --text-faint: the
 * latter falls below AA contrast and must not carry information.
 */
export function Row({ spine, title, meta, right, onClick }: Props) {
  const rowClassName = spine ? `${styles.row} ${styles.hasSpine}` : styles.row
  const content = (
    <>
      {spine && <LoadSpine tier={spine.tier} intensity={spine.intensity} />}
      <span className={styles.body}>
        <span className={styles.title}>{title}</span>
        {meta && <span className={styles.meta}>{meta}</span>}
      </span>
      {right && <span className={styles.right}>{right}</span>}
    </>
  )

  if (onClick) {
    return (
      <button type="button" className={rowClassName} onClick={onClick}>
        {content}
      </button>
    )
  }

  return <div className={rowClassName}>{content}</div>
}
