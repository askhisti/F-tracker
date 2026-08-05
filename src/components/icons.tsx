/**
 * Hand-drawn inline SVG glyphs for the tab bar. No icon library, no emoji,
 * no font glyphs — every icon is `viewBox="0 0 24 24"`, `stroke="currentColor"`,
 * `strokeWidth={1.5}`, `fill="none"`, so it picks up the tab's own colour
 * (`--text` active / `--text-faint` inactive) with zero colour of its own.
 * Geometric and simple on purpose — an instrument panel, not an illustration set.
 */

const common = {
  width: 24,
  height: 24,
  viewBox: '0 0 24 24',
  stroke: 'currentColor',
  strokeWidth: 1.5,
  fill: 'none',
  strokeLinecap: 'round' as const,
  strokeLinejoin: 'round' as const,
  'aria-hidden': true,
}

/** A sun — what to train today. */
export function TodayIcon() {
  return (
    <svg {...common}>
      <circle cx="12" cy="12" r="4" />
      <path d="M12 2.5v3 M12 18.5v3 M2.5 12h3 M18.5 12h3 M5.6 5.6l2.1 2.1 M16.3 16.3l2.1 2.1 M5.6 18.4l2.1-2.1 M16.3 7.7l2.1-2.1" />
    </svg>
  )
}

/** A clipboard holding a template — saved routines. */
export function RoutinesIcon() {
  return (
    <svg {...common}>
      <rect x="4.5" y="4" width="15" height="17" rx="2" />
      <rect x="9" y="2" width="6" height="3" rx="1" />
      <path d="M8 10.5h8 M8 14.5h8 M8 18.5h5" />
    </svg>
  )
}

/** A clock — the calendar and past sessions. */
export function HistoryIcon() {
  return (
    <svg {...common}>
      <circle cx="12" cy="12" r="9" />
      <path d="M12 7v5l4 2" />
    </svg>
  )
}

/** Ascending bars on a baseline — the strength trend. */
export function ProgressIcon() {
  return (
    <svg {...common}>
      <path d="M3 20h18" />
      <rect x="5" y="14" width="3" height="6" />
      <rect x="10.5" y="9" width="3" height="11" />
      <rect x="16" y="4.5" width="3" height="15.5" />
    </svg>
  )
}

/** Three sliders — units, plates, rest defaults, sync. */
export function SettingsIcon() {
  return (
    <svg {...common}>
      <line x1="3" y1="6" x2="21" y2="6" />
      <circle cx="9" cy="6" r="2" />
      <line x1="3" y1="12" x2="21" y2="12" />
      <circle cx="16" cy="12" r="2" />
      <line x1="3" y1="18" x2="21" y2="18" />
      <circle cx="9" cy="18" r="2" />
    </svg>
  )
}
