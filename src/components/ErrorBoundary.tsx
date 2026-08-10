import { Component, type ReactNode } from 'react'
import styles from './ErrorBoundary.module.css'

interface Props {
  children: ReactNode
}

interface State {
  error: Error | null
}

/**
 * Catches any render-time exception from anywhere beneath it and shows
 * honest copy instead of nothing.
 *
 * The concrete case this closes: `useLiveQuery` re-throws a querier
 * rejection during render (see `src/db/repo.ts`'s `getSettingsSnapshot`
 * doc comment for the `ReadOnlyError` this project actually hit). But the
 * same failure mode has other, still-live routes to the same outcome —
 * `DatabaseClosedError`, a `VersionError` after a future `this.version(n)`
 * bump, quota exhaustion, or storage denial in iOS Safari private
 * browsing — none of which this fix removes. Removing the one trigger
 * found so far is not the same as removing the failure mode, so the
 * boundary exists to catch the *class* of bug, not just this instance.
 *
 * Without a boundary, React unmounts the entire tree on any such
 * exception — the exact "blank white page, no indication why" outcome
 * `src/main.tsx`'s own seeding `.catch()` comment says was already fixed
 * once, reachable here by a different route entirely (any live-query
 * rejection during render, not just a seed rejection racing first paint).
 *
 * Placed around `AppShell`'s children (see `AppShell.tsx`), not around one
 * screen: more than one screen already uses `useLiveQuery` (Today,
 * Routines) and a future one will too. One boundary at the shell covers
 * every current and future screen — including the full-screen
 * workout/routine-edit views — with a single insertion point that can't be
 * forgotten when a new screen is added. The trade-off is that a crash also
 * takes the tab bar out of view along with the failing screen (the tab bar
 * is part of `AppShell`'s children in the main branch), rather than
 * leaving it live so the user could tap to another tab; the copy below
 * tells them to reload rather than implying a tab tap will help.
 */
export class ErrorBoundary extends Component<Props, State> {
  state: State = { error: null }

  static getDerivedStateFromError(error: Error): State {
    return { error }
  }

  componentDidCatch(error: Error, info: { componentStack?: string }) {
    console.error('Unhandled error rendering the app', error, info.componentStack)
  }

  render() {
    if (this.state.error) {
      return (
        <div className={styles.wrap}>
          <p className={styles.message}>Something went wrong loading this screen.</p>
          <p className={styles.hint}>Reloading the page usually fixes it. Your data is safe.</p>
        </div>
      )
    }
    return this.props.children
  }
}
