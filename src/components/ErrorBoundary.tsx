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
 * Placed around `AppShell`'s screen-content `children` (see `AppShell.tsx`),
 * not around one screen: more than one screen already uses `useLiveQuery`
 * (Today, Routines) and a future one will too. One boundary at the shell
 * covers every current and future screen — including the full-screen
 * workout/routine-edit views — with a single insertion point that can't be
 * forgotten when a new screen is added.
 *
 * Deliberately does NOT enclose `AppShell`'s `nav` slot (the tab bar).
 * `App.tsx`'s default tab is `'today'`, so if Today's render throws, a
 * boundary that swallowed navigation too would leave the user stuck on the
 * one broken screen — a reload lands them right back on it — with no way
 * to reach Settings' "Delete all data", the one thing that might actually
 * help. Keeping `nav` outside means tapping another tab is a real recovery
 * path — but only WITH `AppShell`'s `resetKey`: this class does not clear
 * `state.error` just because a new `children` prop arrives (React error
 * boundaries never do, on their own), so without a remount on tab change
 * this component would keep showing the same cached fallback below no
 * matter what the user tapped. See `AppShell.tsx`'s `resetKey` comment for
 * that half of the mechanism.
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
        <div className={styles.wrap} data-testid="error-boundary-fallback">
          <p className={styles.message}>Something went wrong loading this screen.</p>
          <p className={styles.hint}>Reloading the page usually fixes it. Your data is safe.</p>
        </div>
      )
    }
    return this.props.children
  }
}
