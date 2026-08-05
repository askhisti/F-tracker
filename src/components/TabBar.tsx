import type { ComponentType } from 'react'
import {
  HistoryIcon, ProgressIcon, RoutinesIcon, SettingsIcon, TodayIcon,
} from './icons'
import styles from './TabBar.module.css'

export type Tab = 'today' | 'routines' | 'history' | 'progress' | 'settings'

interface TabDef {
  id: Tab
  label: string
  Icon: ComponentType
}

const TABS: TabDef[] = [
  { id: 'today', label: 'Today', Icon: TodayIcon },
  { id: 'routines', label: 'Routines', Icon: RoutinesIcon },
  { id: 'history', label: 'History', Icon: HistoryIcon },
  { id: 'progress', label: 'Progress', Icon: ProgressIcon },
  { id: 'settings', label: 'Settings', Icon: SettingsIcon },
]

interface Props {
  active: Tab
  onChange: (tab: Tab) => void
}

/**
 * Pinned to the bottom of the app column via `position: sticky`, so each
 * screen scrolls independently above it rather than the bar scrolling away.
 * Monochrome only — colour in this app means load, and a coloured tab would
 * compete with the load tints. A single 2px rule slides between tabs
 * (translateX by its own width, one fifth of the bar) rather than each tab
 * drawing its own indicator.
 */
export function TabBar({ active, onChange }: Props) {
  const index = TABS.findIndex((t) => t.id === active)

  return (
    <nav className={styles.bar} aria-label="Primary">
      <span
        className={styles.indicator}
        style={{ transform: `translateX(${index * 100}%)` }}
      />
      {TABS.map(({ id, label, Icon }) => (
        <button
          key={id}
          type="button"
          className={styles.tab}
          data-testid={`tab-${id}`}
          aria-current={id === active ? 'page' : undefined}
          onClick={() => onChange(id)}
        >
          <Icon />
          <span className={styles.label}>{label}</span>
        </button>
      ))}
    </nav>
  )
}
