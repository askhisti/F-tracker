import type { ReactNode } from 'react'
import { ErrorBoundary } from './ErrorBoundary'
import styles from './AppShell.module.css'

/**
 * The app is a single centred column, max 480px. On a wide screen the surround
 * is --bg-sunken so the column reads as a deliberate panel rather than a phone
 * app stretched across a monitor.
 *
 * `children` (screen content) is wrapped in an `ErrorBoundary` here rather
 * than around each individual screen: `AppShell` is the one place every
 * screen (including the full-screen workout/routine-edit views) already
 * passes through, so this is the single insertion point that can't be
 * forgotten when a new screen is added — see `ErrorBoundary`'s own doc
 * comment for what this closes.
 *
 * `nav` is a SEPARATE slot, rendered as a sibling of the boundary rather
 * than inside it — deliberately the one piece of UI that survives a
 * screen's render throwing. `App.tsx`'s default tab is `'today'`, so if
 * Today's render throws (e.g. a corrupted exercise id reaching an
 * unguarded `tracksFor`, the exact class of bug `TodayScreen.tsx`'s
 * `computeSessionStats` comment already guards against elsewhere), a
 * boundary that also swallowed the tab bar would leave the user stuck on
 * the one screen that's broken, unable to reach Settings' "Delete all
 * data" — the only escape hatch — without leaving the app entirely. Do not
 * move `nav` inside the boundary "for consistency": that reintroduces
 * exactly this trap.
 *
 * `resetKey`, passed straight through as the `ErrorBoundary`'s React `key`,
 * exists because keeping `nav` visible and clickable is necessary but NOT
 * sufficient for "tapping another tab recovers": a React error boundary's
 * `state.error` does not clear just because its `children` prop changes —
 * once tripped, it keeps rendering the SAME cached fallback forever,
 * ignoring whatever new screen `App.tsx` now wants to show, unless the
 * boundary itself remounts. `App.tsx` passes the active `tab` as
 * `resetKey` so switching tabs remounts a fresh boundary (clearing
 * `state.error`) and gives the newly selected screen a genuine, unpoisoned
 * render attempt — proven by the e2e test that forces Today's render to
 * throw and then taps to Settings.
 */
export function AppShell({
  children, nav, resetKey,
}: {
  children: ReactNode
  nav?: ReactNode
  resetKey?: string | number
}) {
  return (
    <div className={styles.surround}>
      <div className={styles.column}>
        <ErrorBoundary key={resetKey}>{children}</ErrorBoundary>
        {nav}
      </div>
    </div>
  )
}
