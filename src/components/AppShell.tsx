import type { ReactNode } from 'react'
import { ErrorBoundary } from './ErrorBoundary'
import styles from './AppShell.module.css'

/**
 * The app is a single centred column, max 480px. On a wide screen the surround
 * is --bg-sunken so the column reads as a deliberate panel rather than a phone
 * app stretched across a monitor.
 *
 * `children` is wrapped in an `ErrorBoundary` here rather than around each
 * individual screen: `AppShell` is the one place every screen (including the
 * full-screen workout/routine-edit views) already passes through, so this is
 * the single insertion point that can't be forgotten when a new screen is
 * added — see `ErrorBoundary`'s own doc comment for what this closes.
 */
export function AppShell({ children }: { children: ReactNode }) {
  return (
    <div className={styles.surround}>
      <div className={styles.column}>
        <ErrorBoundary>{children}</ErrorBoundary>
      </div>
    </div>
  )
}
