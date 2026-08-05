import type { ReactNode } from 'react'
import styles from './EmptyState.module.css'

interface Props {
  message: string
  action?: ReactNode
}

/**
 * --text-dim, not --text-faint: the contract's §3 comment calling
 * --text-faint suitable for empty states is wrong (3.19:1, below AA).
 * The message is readable content and must clear 4.5:1.
 */
export function EmptyState({ message, action }: Props) {
  return (
    <div className={styles.container}>
      <p className={styles.message}>{message}</p>
      {action && <div className={styles.action}>{action}</div>}
    </div>
  )
}
