import type { ReactNode } from 'react'
import styles from './AppShell.module.css'

/**
 * The app is a single centred column, max 480px. On a wide screen the surround
 * is --bg-sunken so the column reads as a deliberate panel rather than a phone
 * app stretched across a monitor.
 */
export function AppShell({ children }: { children: ReactNode }) {
  return (
    <div className={styles.surround}>
      <div className={styles.column}>{children}</div>
    </div>
  )
}
