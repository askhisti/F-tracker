# Plan 1b — App Shell & Design Pass

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** All six screens exist, are navigable via a tab bar, and look like one deliberately designed app — with the desktop layout bug fixed.

**Architecture:** Foundation first (tokens → load engine → shared components → tab bar), then five screens built in parallel against that fixed contract, then the existing workout screen restyled, then an integration audit. The foundation tasks are sequential because everything downstream depends on them; the screens are independent and parallelisable.

**Tech Stack:** Unchanged — Vite 7, React 19, TypeScript 5, Dexie 4, CSS custom properties + CSS Modules, Vitest, Playwright. No new dependencies. No UI library, no icon library, no webfont.

**Design contract (binding):** [`../specs/2026-08-05-design-contract.md`](../specs/2026-08-05-design-contract.md)
**Preceded by:** [`../PLAN1-COMPLETE.md`](../PLAN1-COMPLETE.md)

## Global Constraints

- **The design contract is binding.** No component may introduce a colour, spacing value, radius, duration or font size outside `src/styles/tokens.css`.
- **Colour means load, and nothing else.** No coloured buttons, no coloured tabs, no coloured chart series. The only exceptions are the `--load-*` tints and the semantic aliases that reuse them.
- **No fake data, ever.** Where a feature is not built, the screen shows the contract's honest empty-state copy. Do not invent workouts, charts, streaks, or numbers to make a screen look populated. A screen that lies about what works is worse than an empty one.
- **These are shells with real design.** Real data where it already exists (workouts, sets, sessions); honest empty states everywhere else. Do not build Plan 2/3 features.
- **All 12 existing `data-testid` values must survive**: `start-workout`, `add-exercise`, `exercise-search`, `exercise-option-<id>`, `set-row`, `set-weight`, `set-reps`, `set-duration`, `complete-set`, `finish-workout`, `session-list`, `session-item`. The 5 e2e tests depend on them. Renaming one breaks the suite.
- Weights always stored in kilograms. Soft deletes only. Storage confined to `src/db/`.
- All tests run on Windows via `npm test` / `npm run test:e2e`. Current baseline: **85 unit, 5 e2e, build clean.** Never let these regress.
- Target modern evergreen browsers plus iOS Safari 16.4+. `color-mix()` is allowed (Safari 16.2+). No `:has()` reliance for layout-critical rules.
- Every touch target ≥ 44 px. Visible keyboard focus on every interactive element. `prefers-reduced-motion` respected.
- No `page.waitForTimeout` in any test. Playwright reads must use auto-waiting assertions — `.count()`, `.inputValue()`, `.isEnabled()` do NOT auto-wait and produce false results.

## Audit gates

**Tasks 3, 4 and 11 end with an audit gate.** Task 3 (shared components) and Task 4 (tab bar) are gated because every screen inherits from them — a defect there multiplies by six. Task 11 is the integration audit across all six screens.

---

## File structure

| Path | Responsibility |
|---|---|
| `src/styles/tokens.css` | **Rewritten** to the contract. Single source of truth for every visual value. |
| `src/styles/base.css` | Adds `color-scheme`, focus-visible defaults |
| `src/components/AppShell.tsx` + `.module.css` | The centred max-width column and its surround |
| `src/engines/load.ts` | `loadTier(weightKg, barKg)` — which plate colour a load reads as |
| `src/components/WeightDisplay.tsx` + `.module.css` | The number/unit motif, load-tinted |
| `src/components/LoadSpine.tsx` + `.module.css` | The signature hairline |
| `src/components/Card.tsx` + `.module.css` | Raised surface container |
| `src/components/Row.tsx` + `.module.css` | List row with optional spine |
| `src/components/PageHeader.tsx` + `.module.css` | Screen title treatment |
| `src/components/EmptyState.tsx` + `.module.css` | Honest empty states |
| `src/components/Button.tsx` + `.module.css` | Primary (chalk) and quiet (hairline) variants |
| `src/components/TabBar.tsx` + `.module.css` | Bottom navigation, 5 tabs |
| `src/components/icons.tsx` | 5 hand-drawn inline SVG glyphs |
| `src/screens/TodayScreen.tsx` + `.module.css` | Replaces `HomeScreen` |
| `src/screens/RoutinesScreen.tsx` + `.module.css` | New |
| `src/screens/HistoryScreen.tsx` + `.module.css` | New |
| `src/screens/ProgressScreen.tsx` + `.module.css` | New |
| `src/screens/SettingsScreen.tsx` + `.module.css` | New |
| `src/screens/WorkoutScreen.tsx` + `.module.css` | Restyled to contract |
| `src/App.tsx` | Tab routing + full-screen workout override |
| `tests/load.test.ts` | `loadTier` unit tests |
| `e2e/navigation.spec.ts` | Tab navigation flows |

---

## Task 1: Tokens, colour-scheme, and the app column

**Files:**
- Rewrite: `src/styles/tokens.css`
- Modify: `src/styles/base.css`
- Create: `src/components/AppShell.tsx`, `src/components/AppShell.module.css`
- Modify: `src/App.tsx` (wrap in `AppShell`)

**Interfaces:**
- Consumes: nothing.
- Produces: every token named in the contract §3, and `<AppShell>{children}</AppShell>`.

- [ ] **Step 1: Rewrite `src/styles/tokens.css`**

```css
:root {
  color-scheme: dark light;

  /* structure */
  --space-1: 4px;  --space-2: 8px;  --space-3: 12px;
  --space-4: 16px; --space-5: 24px; --space-6: 32px;
  --radius-s: 8px; --radius-m: 12px; --radius-l: 18px;
  --radius-pill: 999px;
  --col-max: 480px;

  --font-ui: -apple-system, BlinkMacSystemFont, "Segoe UI", Inter, system-ui, sans-serif;
  --font-numeric: var(--font-ui);

  --text-xs: 0.6875rem; --text-s: 0.8125rem; --text-m: 0.9375rem;
  --text-l: 1.125rem;   --text-xl: 1.5rem;   --text-2xl: 2rem;
  --text-3xl: 2.75rem;  --text-hero: 3.5rem;

  --dur-fast: 200ms; --dur-slow: 320ms;
  --spring: cubic-bezier(0.34, 1.4, 0.64, 1);

  /* surfaces — cool iron, never neutral black */
  --bg: #0E1014;
  --bg-raised: #16191F;
  --bg-sunken: #090A0D;
  --border: #22262E;
  --border-strong: #333944;

  /* type — chalk */
  --text: #F2F4F7;
  --text-dim: #98A0AC;
  --text-faint: #5C6472;

  /* load tiers — competition plate colours. THE ONLY COLOUR IN THE APP. */
  --load-25: #D42B3E;
  --load-20: #2C6FD1;
  --load-15: #E5B833;
  --load-10: #2FA95C;
  --load-5:  #E8EAEE;
  --load-none: #5C6472;

  /* semantic — aliases only, introduces no new colour */
  --pr: var(--load-25);
  --success: var(--load-10);
  --danger: var(--load-25);

  /* action — monochrome, because an action is not a weight */
  --action-bg: #F2F4F7;
  --action-text: #0E1014;
}

@media (prefers-color-scheme: light) {
  :root {
    --bg: #FFFFFF;
    --bg-raised: #F5F6F8;
    --bg-sunken: #ECEEF1;
    --border: #DCE0E6;
    --border-strong: #B8BFC9;

    --text: #0E1014;
    --text-dim: #5C6472;
    --text-faint: #98A0AC;

    --load-25: #B21F30;
    --load-20: #1F5CAF;
    --load-15: #B8901F;
    --load-10: #1E8446;
    --load-5:  #8A9099;
    --load-none: #98A0AC;

    --action-bg: #0E1014;
    --action-text: #F2F4F7;
  }
}
```

- [ ] **Step 2: Extend `src/styles/base.css`**

Keep everything already there. Add, after the `input` rule:

```css
:focus-visible {
  outline: 2px solid var(--border-strong);
  outline-offset: 2px;
  border-radius: var(--radius-s);
}

::selection { background: var(--border-strong); color: var(--text); }
```

Change `body`'s background to `var(--bg-sunken)` — the app column supplies `--bg` itself, so the surround reads darker on desktop.

- [ ] **Step 3: Create `src/components/AppShell.tsx`**

```tsx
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
```

```css
.surround {
  min-height: 100%;
  display: flex;
  justify-content: center;
  background: var(--bg-sunken);
}

.column {
  width: 100%;
  max-width: var(--col-max);
  min-height: 100%;
  background: var(--bg);
  display: flex;
  flex-direction: column;
  position: relative;
}

@media (min-width: 640px) {
  .column {
    border-left: 1px solid var(--border);
    border-right: 1px solid var(--border);
  }
}
```

- [ ] **Step 4: Wrap `App.tsx` in `AppShell`** — keep the existing two-screen ternary for now; Task 5 replaces the routing.

- [ ] **Step 5: Verify**

`npm run build` clean. `npm test` 85. `npm run test:e2e` 5. Then `npm run dev` and confirm in a browser at ~1900px wide that the app is a centred column with a darker surround, and at 375px that it fills the width with no horizontal scroll.

- [ ] **Step 6: Commit** — `feat: apply Iron & Chalk tokens and centred app column`

---

## Task 2: The load engine

**Files:** Create `src/engines/load.ts`, `tests/load.test.ts`

**Interfaces:**
- Produces: `type LoadTier = 'none' | 't5' | 't10' | 't15' | 't20' | 't25'`, `loadTier(weightKg: number | null, barKg?: number): LoadTier`, `loadTierVar(tier: LoadTier): string`

- [ ] **Step 1: Write the failing tests**

```ts
import { describe, it, expect } from 'vitest'
import { loadTier, loadTierVar } from '../src/engines/load'

describe('loadTier', () => {
  it('is none for null, zero and negative', () => {
    expect(loadTier(null)).toBe('none')
    expect(loadTier(0)).toBe('none')
    expect(loadTier(-50)).toBe('none')
  })

  it('is none for NaN and Infinity', () => {
    expect(loadTier(NaN)).toBe('none')
    expect(loadTier(Infinity)).toBe('none')
  })

  it('is none when the load does not clear the bar', () => {
    expect(loadTier(20)).toBe('none')   // empty 20kg bar
    expect(loadTier(15)).toBe('none')   // below bar weight
  })

  it('reads the heaviest plate needed per side', () => {
    expect(loadTier(30)).toBe('t5')     // (30-20)/2 = 5
    expect(loadTier(40)).toBe('t10')    // 10
    expect(loadTier(50)).toBe('t15')    // 15
    expect(loadTier(60)).toBe('t20')    // 20
    expect(loadTier(70)).toBe('t25')    // 25
    expect(loadTier(200)).toBe('t25')   // 90, still red
  })

  it('rounds down to the tier actually reached', () => {
    expect(loadTier(59)).toBe('t15')    // 19.5 per side -> 15 is the heaviest reached
    expect(loadTier(69)).toBe('t20')    // 24.5
  })

  it('is none just under the smallest plate', () => {
    expect(loadTier(29)).toBe('none')   // 4.5 per side
  })

  it('accepts a custom bar weight', () => {
    expect(loadTier(30, 10)).toBe('t10')  // (30-10)/2 = 10
    expect(loadTier(30, 0)).toBe('t15')   // dumbbell/machine: 15
  })

  it('maps every tier to a token, and only to load tokens', () => {
    const tiers = ['none', 't5', 't10', 't15', 't20', 't25'] as const
    for (const t of tiers) {
      expect(loadTierVar(t)).toMatch(/^var\(--load-(none|5|10|15|20|25)\)$/)
    }
  })
})
```

- [ ] **Step 2: Run to verify failure.** `npm test -- load` → module not found.

- [ ] **Step 3: Implement `src/engines/load.ts`**

```ts
export type LoadTier = 'none' | 't5' | 't10' | 't15' | 't20' | 't25'

const DEFAULT_BAR_KG = 20

/**
 * Which competition plate colour a load reads as: the heaviest plate needed on
 * one side of the bar. This is the app's entire colour system — see the design
 * contract. Returns 'none' for anything that does not clear one 5 kg plate per
 * side, including bodyweight and invalid input.
 */
export function loadTier(weightKg: number | null, barKg = DEFAULT_BAR_KG): LoadTier {
  if (weightKg === null || !Number.isFinite(weightKg) || weightKg <= 0) return 'none'
  const perSide = (weightKg - barKg) / 2
  if (perSide >= 25) return 't25'
  if (perSide >= 20) return 't20'
  if (perSide >= 15) return 't15'
  if (perSide >= 10) return 't10'
  if (perSide >= 5) return 't5'
  return 'none'
}

const VARS: Record<LoadTier, string> = {
  none: 'var(--load-none)',
  t5: 'var(--load-5)',
  t10: 'var(--load-10)',
  t15: 'var(--load-15)',
  t20: 'var(--load-20)',
  t25: 'var(--load-25)',
}

export function loadTierVar(tier: LoadTier): string {
  return VARS[tier]
}
```

- [ ] **Step 4: Verify** `npm test -- load` passes (8 tests), `npm test` is 93.
- [ ] **Step 5: Commit** — `feat: add load tier engine`

---

## Task 3: Shared components  ⚠️ AUDIT GATE

**Files:** Create `WeightDisplay`, `LoadSpine`, `Card`, `Row`, `PageHeader`, `EmptyState`, `Button` — each a `.tsx` plus a `.module.css` in `src/components/`.

**Interfaces produced** — the five parallel screen tasks import these by exactly these names and props. Do not deviate:

```tsx
<WeightDisplay kg={140} />                          // 140 kg, load-tinted, number/unit motif
<WeightDisplay kg={null} placeholder="—" />
<WeightDisplay kg={60} size="hero" />               // 'hero' | 'large' | 'inline'

<LoadSpine tier={loadTier(140)} intensity={0.8} />  // intensity 0..1 -> opacity

<Card>{children}</Card>
<Card muted>{children}</Card>

<Row spine={{ tier, intensity }} title="Push Day" meta="5 Aug" right={<WeightDisplay kg={140} size="inline" />} onClick={fn} />

<PageHeader title="Today" subtitle="Wednesday 5 August" />

<EmptyState message="No sessions yet. Your first workout shows up here." action={<Button>Start workout</Button>} />

<Button onClick={fn}>Start workout</Button>          // chalk primary
<Button variant="quiet" onClick={fn}>Cancel</Button>  // hairline
```

Requirements:
- `WeightDisplay` renders the contract §6 motif: big tight tabular numeral, small uppercase wide-tracked `kg`, coloured by `loadTierVar(loadTier(kg))`. `null` renders the placeholder in `--text-faint` with no unit.
- `LoadSpine` is a 3 px full-height rule; `intensity` clamps to 0.25–1 opacity so a light row is still visible.
- `Button` primary is `--action-bg` / `--action-text`, `--radius-pill`, min-height 44 px, **never coloured**.
- Every component styles itself exclusively from tokens. Zero raw hex, zero raw px except the 3 px spine and 44 px touch targets.

- [ ] **Step 1** Build all seven components and their CSS modules.
- [ ] **Step 2** `npm run build` clean, `npm test` still 93.
- [ ] **Step 3** Commit — `feat: add shared design-system components`
- [ ] **Step 4: ⚠️ AUDIT GATE.** Reviewer verifies: every colour/space/radius/duration comes from a token; no component introduces colour outside `--load-*`/`--action-*`/`--text*`/`--bg*`/`--border*`; `Button` is monochrome in both variants; `WeightDisplay` handles `null`/`0`/negative/`NaN` without rendering a bogus tint; all touch targets ≥44 px; focus is visible on `Button` and `Row`.

---

## Task 4: Tab bar and navigation  ⚠️ AUDIT GATE

**Files:** Create `src/components/TabBar.tsx` + `.module.css`, `src/components/icons.tsx`. Modify `src/App.tsx`.

**Interfaces produced:**
```tsx
type Tab = 'today' | 'routines' | 'history' | 'progress' | 'settings'
<TabBar active={tab} onChange={setTab} />
```
Icons: `TodayIcon`, `RoutinesIcon`, `HistoryIcon`, `ProgressIcon`, `SettingsIcon` — inline SVG, `viewBox="0 0 24 24"`, `stroke="currentColor"`, `stroke-width="1.5"`, `fill="none"`, no external library.

Requirements:
- Pinned to the bottom of the app column. `padding-bottom: max(var(--space-2), env(safe-area-inset-bottom))`.
- Active: `--text` plus a 2 px chalk rule above the icon. Inactive: `--text-faint`. The rule transitions on `--spring` / `--dur-fast`.
- **Never coloured.** Monochrome only.
- Each tab is a `<button>` with `aria-current="page"` when active, ≥44 px tall, and a visible focus ring.
- `data-testid="tab-<name>"` for each of the five.
- **The tab bar is hidden entirely when a workout is active** — `App.tsx` renders `WorkoutScreen` full-screen with no `TabBar`, so you cannot navigate away mid-set.

- [ ] **Step 1** Build icons and `TabBar`.
- [ ] **Step 2** Rewire `App.tsx`: five tabs, plus a full-screen workout override that suppresses the tab bar. Preserve `start-workout` behaviour so the existing e2e tests still pass.
- [ ] **Step 3** `npm run build` clean, `npm test` 93, `npm run test:e2e` 5 — **the existing e2e suite must still pass unchanged.** If it fails, a testid or a flow was broken; fix the app, not the test.
- [ ] **Step 4** Commit — `feat: add tab bar and five-tab navigation`
- [ ] **Step 5: ⚠️ AUDIT GATE.** Reviewer verifies: tab bar is monochrome; hidden during an active workout; every tab reachable by keyboard with visible focus and correct `aria-current`; safe-area handled; the 5 pre-existing e2e tests pass untouched.

---

## Tasks 5–9: The five screens (PARALLEL)

Each task below is independent and builds only against Tasks 1–4's contract. **No screen may modify a shared component, a token, or another screen** — if something is missing from the contract, report it rather than working around it locally.

Every screen: wrapped by `AppShell` via `App.tsx`, opens with `<PageHeader>`, scrolls independently above the tab bar, uses the contract's empty-state copy verbatim, and shows **no invented data**.

### Task 5: Today screen

Replaces `HomeScreen.tsx` (delete it). Must keep `data-testid="start-workout"`, `session-list`, `session-item`.

Content, all from real data:
- `PageHeader` title "Today", subtitle the real current date
- If a workout is active: a `Card` with `Button` reading `Resume <name>`
- Otherwise: a `Card` with `Button` reading "Start workout"
- "Recent" section: the last 5 completed workouts as `Row`s with a `LoadSpine` (tier from that session's heaviest set, intensity from its volume relative to the heaviest of the five) and a `WeightDisplay size="inline"` showing that session's heaviest weight
- If there are none: `EmptyState` "Nothing logged today."

Use `listCompletedWorkouts()` and `listSets(id)` from `src/db/repo.ts`. Compute the heaviest set with `setVolumeKg`/plain comparison; do **not** add a new repo function.

### Task 6: Routines screen

`data-testid="routines-screen"`. Routines do not exist in the data model yet.
- `PageHeader` title "Routines"
- `EmptyState` with exactly: "No routines yet. Build one and it'll be ready to start next time."
- A `Button variant="quiet"` reading "New routine" that is **disabled** with a `title`/`aria-label` explaining it arrives with routines. Do not wire it to anything and do not fake a form.

### Task 7: History screen

`data-testid="history-screen"`. Real data.
- `PageHeader` title "History"
- A month grid for the current month: 7 columns, day numbers in `--text-dim`, and days with a completed workout marked by a 6 px dot in that day's heaviest `loadTier` colour. Today's cell gets a `--border-strong` hairline ring. No colour other than load tints.
- Below it, the month's sessions as `Row`s with `LoadSpine` and `WeightDisplay size="inline"`, newest first
- If the month has no sessions: `EmptyState` "No sessions yet. Your first workout shows up here."
- Month navigation is out of scope — current month only. Do not add arrows that do nothing.

### Task 8: Progress screen

`data-testid="progress-screen"`. Real data only, and honest about how little there is.
- `PageHeader` title "Progress"
- Three `Card`s: "Sessions", "Total volume", "Heaviest lift" — each a `WeightDisplay size="large"` or a plain tabular number, computed from all completed workouts via `setVolumeKg` and `estimated1RM`
- With fewer than 3 completed sessions, replace the cards with `EmptyState` "Log a few sessions and your strength trend appears here."
- **No chart in this task.** A line chart with one data point is a lie. Charts land in Plan 3.

### Task 9: Settings screen

`data-testid="settings-screen"`. Real where it can be, honest where it cannot.
- `PageHeader` title "Settings"
- A read-only summary `Card`: units (kg), bar weight (20 kg), app version from `package.json` — these are the current hardcoded defaults, and the rows must be visibly non-interactive rather than looking like editable controls that do nothing
- A "Sync" `Card` reading "Not connected. Google Sheets sync arrives later." — no button
- A "Danger zone" `Card` with a `Button variant="quiet"` "Delete all data" that **is** wired: it soft-deletes every workout and set via `softDelete` from the repo, behind a confirm. This is the one real control, and it gives `softDelete` its first production caller.

---

## Task 10: Restyle the workout screen

**Files:** `src/screens/WorkoutScreen.tsx` + `.module.css`, `src/components/SetRow.tsx` + `.module.css`

Bring the existing, working logging surface onto the contract without changing behaviour.
- `SetRow` gains a `LoadSpine` on the left, tier from its own weight
- The weight input's value renders in its load tint when not focused
- Completed rows keep the `--success` treatment (which is now `--load-10`, introducing no new colour)
- Buttons become `Button` components; the "Finish" affordance stays chalk, never coloured
- **All behaviour is preserved**: the complete button stays gated by `isSetComplete`, inputs stay `disabled` when completed, `min="0"` stays, copy-forward keeps working
- All 6 set-related testids preserved

`npm test` 93 and `npm run test:e2e` 5 must both still pass with no test edits.

---

## Task 11: Integration audit and navigation tests  ⚠️ AUDIT GATE

**Files:** Create `e2e/navigation.spec.ts`

- [ ] **Step 1** Write navigation e2e tests using auto-waiting assertions only:
  - each of the five tabs opens its screen (assert on the screen's testid)
  - the tab bar is **not** visible while a workout is active, and returns after finishing
  - every screen renders with an empty database without crashing
  - at 375 px there is no horizontal scroll on any screen
- [ ] **Step 2** `npm test` 93, `npm run test:e2e` 9+, `npm run build` clean. Run the e2e suite twice; identical results.
- [ ] **Step 3** Manual browser check at 1900 px and 375 px, in both dark and light, on all six screens.
- [ ] **Step 4** Commit.
- [ ] **Step 5: ⚠️ AUDIT GATE.** Cross-screen review: do the six screens look like one app? Any screen introducing a colour, spacing or radius outside the tokens? Any invented data? Any two screens solving the same problem differently? Any testid collisions? Is the load-tint system applied consistently — same weight, same colour, everywhere?

---

## Definition of done

- [ ] Six screens exist and are reachable
- [ ] The app is a centred column on desktop, full-width on phone, no horizontal scroll at 320 px
- [ ] Dark and light both correct; scrollbars and number spinners follow the theme
- [ ] Colour appears only as a load tint — no coloured buttons, tabs, or chrome
- [ ] The load spine appears on every list row, meaning the same thing everywhere
- [ ] No screen shows data that isn't real
- [ ] `npm test` ≥ 93, `npm run test:e2e` ≥ 9, `npm run build` clean
- [ ] The 5 original e2e tests pass without modification
- [ ] All three audit gates passed with findings personally verified

## Deliberately not in this plan

Last-session pre-fill, rest timer, PR detection, progression nudge, plate calculator, warm-up generation, supersets, RPE, routine creation, month navigation in History, progress charts, Sheets sync, PWA install, deployment. Plans 2–4.
