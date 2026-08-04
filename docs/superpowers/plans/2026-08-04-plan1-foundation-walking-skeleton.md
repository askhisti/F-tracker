# Plan 1 — Foundation & Walking Skeleton

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A running web app where you can start a workout, add an exercise, log a set — reps×weight or a timed hold — finish the workout, and see it in a session list, with data surviving a page reload.

**Architecture:** Local-first single-page app. Dexie (IndexedDB) is the source of truth; there is no server in this plan. All business rules are pure functions in `src/engines/`, unit-tested in isolation. The UI reads through a thin repository layer so storage can never leak into components. The 118-exercise catalog is extracted from the legacy Swift source into a static JSON file that ships in the bundle.

**Tech Stack:** Vite 7, React 19, TypeScript 5, Dexie 4 + dexie-react-hooks, Vitest 3, Playwright 1.5x, plain CSS with custom properties (no UI library, no Tailwind).

**Spec:** [`../specs/2026-08-04-web-app-migration-design.md`](../specs/2026-08-04-web-app-migration-design.md)

## Global Constraints

- Weights are **always stored in kilograms**. Display conversion only. (spec §12.2)
- Every synced table carries exactly three system columns: `id` (UUID v4 string), `updatedAt` (epoch milliseconds, integer), `deleted` (boolean). (spec §4)
- Deletes are **soft** — set `deleted = true`, never remove a row. (spec §4)
- No UI component library and no CSS framework. Styling is CSS custom properties plus CSS Modules. (spec §3.2)
- No exercise illustrations, no videos, no SF Symbols. Do not port them, do not reference them. (spec N3)
- Dark theme is the design default; light theme must also work. (spec §C)
- Estimated 1RM uses Epley: `weight × (1 + reps / 30)`. (spec §5.2)
- Estimated 1RM is **undefined** for time-based exercises — return `null`, never a number. (spec §5.2)
- Duration must never be summed into kilogram volume. (spec §5.2)
- All tests must run on Windows via `npm test`. No step may require a Mac or a POSIX-only tool.
- Never commit `.env` or any Apps Script URL/secret. `.gitignore` already covers this.
- Target: modern evergreen browsers plus iOS Safari 16.4+. No IE, no polyfill layer.

## Audit gates

Per the user's PM-with-audit-gates preference: **Tasks 3, 5, and 8 end with an audit gate.** At each gate a fresh reviewer agent verifies the deliverable against the stated acceptance criteria, and its findings are checked against the actual code before being accepted. Task 3's gate is mandatory and non-negotiable — it is hand-authored data, where a silent error is invisible until it corrupts an analytic months later.

---

## File structure

| Path | Responsibility |
|---|---|
| `legacy-ios/` | The entire old Swift project, moved, untouched, never imported from at runtime |
| `package.json`, `vite.config.ts`, `tsconfig.json` | Build and test configuration |
| `index.html` | Single entry point |
| `src/main.tsx` | React root mount |
| `src/App.tsx` | Route/screen switch — three screens in this plan |
| `src/styles/tokens.css` | Design tokens as CSS custom properties, light + dark |
| `src/styles/base.css` | Reset, font stack, tabular numerals |
| `src/data/exercises.json` | Generated catalog — 118 entries. Never hand-edited. |
| `src/data/timeWeightOverrides.ts` | Hand-authored list of timed exercises that also carry load |
| `scripts/extract-exercises.mjs` | One-shot generator: Swift source → `exercises.json` |
| `src/types.ts` | Shared domain types — `Exercise`, `Workout`, `SetLog`, `Tracks` |
| `src/db/schema.ts` | Dexie database declaration and table typing |
| `src/db/repo.ts` | CRUD with system-column handling; the only module that touches Dexie |
| `src/engines/setShape.ts` | Which fields a set requires, given an exercise's `tracks` |
| `src/engines/volume.ts` | Volume and estimated-1RM calculations |
| `src/hooks/useActiveWorkout.ts` | Start / resume / append-set / finish |
| `src/screens/HomeScreen.tsx` | Start or resume a workout; list past sessions |
| `src/screens/WorkoutScreen.tsx` | The logging surface |
| `src/components/ExercisePicker.tsx` | Searchable exercise list |
| `src/components/SetRow.tsx` | One set; adapts its inputs to `tracks` |
| `tests/*.test.ts` | Vitest unit tests, colocated by module name |
| `e2e/*.spec.ts` | Playwright flows |

---

## Task 1: Project scaffold with a green test run

**Files:**
- Create: `package.json`, `vite.config.ts`, `tsconfig.json`, `index.html`, `src/main.tsx`, `src/App.tsx`, `playwright.config.ts`
- Create: `tests/sanity.test.ts`
- Move: `Fitness tracker/` → `legacy-ios/Fitness tracker/`, plus `*.swift`, `Fitness tracker.xcodeproj/`, `Fitness trackerTests/`, `Fitness trackerUITests/` → `legacy-ios/`

**Interfaces:**
- Consumes: nothing.
- Produces: a working `npm test`, `npm run dev`, `npm run build`, `npm run test:e2e`. All later tasks depend on these four scripts existing with these exact names.

- [ ] **Step 1: Move the legacy Swift project out of the way**

Use `git mv` so history is preserved. Paths contain spaces — quote every one.

```bash
mkdir -p legacy-ios
git mv "Fitness tracker" "legacy-ios/Fitness tracker"
git mv "Fitness tracker.xcodeproj" "legacy-ios/Fitness tracker.xcodeproj"
git mv "Fitness trackerTests" "legacy-ios/Fitness trackerTests"
git mv "Fitness trackerUITests" "legacy-ios/Fitness trackerUITests"
git mv AppServices.swift Design.swift MainApp.swift WorkoutModels.swift WorkoutPlan.swift legacy-ios/
git mv "Fitness App.xlsx" legacy-ios/
```

Verify nothing Swift remains at root:

```bash
ls *.swift 2>/dev/null && echo "FAIL: swift files still at root" || echo "OK"
```

Expected: `OK`

- [ ] **Step 2: Create `package.json`**

```json
{
  "name": "fitness-tracker",
  "private": true,
  "version": "0.1.0",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "tsc --noEmit && vite build",
    "preview": "vite preview",
    "test": "vitest run",
    "test:watch": "vitest",
    "test:e2e": "playwright test",
    "extract-exercises": "vite-node scripts/extract-exercises.mjs"
  },
  "dependencies": {
    "dexie": "^4.0.11",
    "dexie-react-hooks": "^1.1.7",
    "react": "^19.0.0",
    "react-dom": "^19.0.0"
  },
  "devDependencies": {
    "@playwright/test": "^1.50.0",
    "@types/react": "^19.0.0",
    "@types/react-dom": "^19.0.0",
    "@vitejs/plugin-react": "^4.3.4",
    "fake-indexeddb": "^6.0.0",
    "typescript": "^5.7.0",
    "vite": "^7.0.0",
    "vite-node": "^3.0.0",
    "vitest": "^3.0.0"
  }
}
```

- [ ] **Step 3: Create the config files**

`tsconfig.json`:

```json
{
  "compilerOptions": {
    "target": "ES2022",
    "lib": ["ES2022", "DOM", "DOM.Iterable"],
    "module": "ESNext",
    "moduleResolution": "bundler",
    "jsx": "react-jsx",
    "strict": true,
    "noUncheckedIndexedAccess": true,
    "noUnusedLocals": true,
    "noEmit": true,
    "resolveJsonModule": true,
    "skipLibCheck": true,
    "types": ["vitest/globals"]
  },
  "include": ["src", "tests", "e2e"]
}
```

`vite.config.ts`:

```ts
// Import from 'vitest/config', NOT 'vite' — Vite's own defineConfig has no
// `test` key in its type, so the `vite` import fails to compile.
import { defineConfig } from 'vitest/config'
import react from '@vitejs/plugin-react'

export default defineConfig({
  plugins: [react()],
  test: {
    globals: true,
    environment: 'node',
    include: ['tests/**/*.test.ts'],
  },
})
```

`playwright.config.ts`:

```ts
import { defineConfig } from '@playwright/test'

export default defineConfig({
  testDir: './e2e',
  use: { baseURL: 'http://localhost:5173' },
  webServer: {
    command: 'npm run dev',
    url: 'http://localhost:5173',
    reuseExistingServer: true,
  },
})
```

`index.html`:

```html
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover" />
    <title>Fitness Tracker</title>
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/main.tsx"></script>
  </body>
</html>
```

- [ ] **Step 4: Create the minimal React entry**

`src/App.tsx`:

```tsx
export default function App() {
  return <h1>Fitness Tracker</h1>
}
```

`src/main.tsx`:

```tsx
import { createRoot } from 'react-dom/client'
import App from './App'

createRoot(document.getElementById('root')!).render(<App />)
```

- [ ] **Step 5: Write a sanity test that proves the runner works**

`tests/sanity.test.ts`:

```ts
import { describe, it, expect } from 'vitest'

describe('test runner', () => {
  it('runs and can assert', () => {
    expect(1 + 1).toBe(2)
  })
})
```

- [ ] **Step 6: Install and run everything**

```bash
npm install
npm test
npm run build
```

Expected: `npm test` reports 1 passing test. `npm run build` completes with no TypeScript errors and writes `dist/`.

If `npm install` warns about peer versions, resolve by matching the versions above rather than using `--force`.

- [ ] **Step 7: Commit**

```bash
git add -A
git commit -m "chore: scaffold Vite/React/TS app, move Swift project to legacy-ios/"
```

---

## Task 2: Design tokens and base styles

**Files:**
- Create: `src/styles/tokens.css`, `src/styles/base.css`
- Modify: `src/main.tsx` (import the stylesheets)

**Interfaces:**
- Consumes: Task 1's app shell.
- Produces: the CSS custom properties below. Every later component styles itself **exclusively** from these names — no raw hex values, no raw pixel spacing.

Token contract that later tasks rely on:

```
--bg, --bg-raised, --bg-sunken
--text, --text-dim, --text-faint
--accent, --accent-text
--success, --danger
--border
--space-1 … --space-6      (4, 8, 12, 16, 24, 32 px)
--radius-s, --radius-m, --radius-l
--font-ui, --font-numeric
--text-xs … --text-3xl
--spring                   (transition timing function)
```

- [ ] **Step 1: Create `src/styles/tokens.css`**

Dark is the default; light is applied when the OS prefers it. Both must be complete.

```css
:root {
  --space-1: 4px;  --space-2: 8px;  --space-3: 12px;
  --space-4: 16px; --space-5: 24px; --space-6: 32px;

  --radius-s: 8px; --radius-m: 12px; --radius-l: 18px;

  --font-ui: -apple-system, BlinkMacSystemFont, "Segoe UI", Inter, system-ui, sans-serif;
  --font-numeric: var(--font-ui);

  --text-xs: 0.75rem;  --text-s: 0.875rem; --text-m: 1rem;
  --text-l: 1.25rem;   --text-xl: 1.75rem; --text-2xl: 2.25rem;
  --text-3xl: 3rem;

  --spring: cubic-bezier(0.34, 1.4, 0.64, 1);

  /* dark — the default */
  --bg: #0a0a0c;
  --bg-raised: #16161a;
  --bg-sunken: #050506;
  --text: #f5f5f7;
  --text-dim: #9a9aa2;
  --text-faint: #5c5c66;
  --accent: #ff453a;
  --accent-text: #ffffff;
  --success: #30d158;
  --danger: #ff453a;
  --border: #26262c;
}

@media (prefers-color-scheme: light) {
  :root {
    --bg: #ffffff;
    --bg-raised: #f5f5f7;
    --bg-sunken: #ebebef;
    --text: #0a0a0c;
    --text-dim: #6b6b73;
    --text-faint: #a1a1aa;
    --accent: #d70015;
    --accent-text: #ffffff;
    --success: #248a3d;
    --danger: #d70015;
    --border: #d8d8de;
  }
}
```

- [ ] **Step 2: Create `src/styles/base.css`**

`font-variant-numeric: tabular-nums` is load-bearing — without it, weight and rep digits shift width as they change, which reads as jitter during logging.

```css
*, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }

html, body, #root { height: 100%; }

body {
  background: var(--bg);
  color: var(--text);
  font-family: var(--font-ui);
  font-size: var(--text-m);
  line-height: 1.4;
  -webkit-font-smoothing: antialiased;
  font-variant-numeric: tabular-nums;
  overscroll-behavior-y: none;
}

button { font: inherit; color: inherit; background: none; border: none; cursor: pointer; }
input  { font: inherit; color: inherit; font-variant-numeric: tabular-nums; }

@media (prefers-reduced-motion: reduce) {
  *, *::before, *::after { animation-duration: 0.01ms !important; transition-duration: 0.01ms !important; }
}
```

- [ ] **Step 3: Import them in `src/main.tsx`**

```tsx
import './styles/tokens.css'
import './styles/base.css'
import { createRoot } from 'react-dom/client'
import App from './App'

createRoot(document.getElementById('root')!).render(<App />)
```

- [ ] **Step 4: Verify the build still passes**

Run: `npm run build`
Expected: completes with no errors.

- [ ] **Step 5: Commit**

```bash
git add -A
git commit -m "feat: add design tokens and base styles"
```

---

## Task 3: Extract the exercise catalog  ⚠️ AUDIT GATE

**Files:**
- Create: `scripts/extract-exercises.mjs`, `src/data/timeWeightOverrides.ts`, `src/data/exercises.json` (generated), `src/types.ts`
- Create: `tests/exercises.test.ts`
- Read: `legacy-ios/WorkoutModels.swift`

**Interfaces:**
- Consumes: Task 1's project layout.
- Produces:
  - `src/types.ts` exporting `type Tracks = 'repsWeight' | 'repsOnly' | 'time' | 'timeWeight'`, `type MuscleGroup = 'chest' | 'back' | 'legs' | 'shoulders' | 'arms' | 'core' | 'fullBody'`, and `interface Exercise { id: string; name: string; muscleGroup: MuscleGroup; primaryMuscles: string[]; secondaryMuscles: string[]; tracks: Tracks }`
  - `src/data/exercises.json` — an array of 118 `Exercise` objects.

**Why this task has a mandatory audit gate:** `tracks` is partly hand-authored. A wrong value means an exercise asks for the wrong inputs forever, and a wrong `timeWeight` classification silently corrupts volume analytics. This is exactly the class of error that static review catches and runtime never surfaces.

**Verified facts about the source** (already confirmed — do not re-derive):
- `ExerciseDatabase.all` begins at `legacy-ios/WorkoutModels.swift:291`; entries span lines 292–422.
- Exactly **118** entries, **118 distinct names**, zero duplicates.
- `ExerciseMuscleMap.map` begins at line 69 and holds **149** entries; **all 118 catalog names are covered**.
- `ExerciseType` has three cases only: `.weight` (62 entries), `.bodyweight` (29), `.time` (27).
- `systemImage` is SF-Symbols-only. Discard it.

- [ ] **Step 1: Create `src/types.ts`**

```ts
export type Tracks = 'repsWeight' | 'repsOnly' | 'time' | 'timeWeight'

export type MuscleGroup =
  | 'chest' | 'back' | 'legs' | 'shoulders' | 'arms' | 'core' | 'fullBody'

export const MUSCLE_GROUPS: readonly MuscleGroup[] =
  ['chest', 'back', 'legs', 'shoulders', 'arms', 'core', 'fullBody'] as const

export interface Exercise {
  id: string
  name: string
  muscleGroup: MuscleGroup
  primaryMuscles: string[]
  secondaryMuscles: string[]
  tracks: Tracks
}
```

- [ ] **Step 2: Author the `timeWeight` override list**

All 27 `.time` exercises default to `tracks: 'time'`. The ones below also carry external load and must be `timeWeight`. This list is the hand-authored judgement the audit gate reviews.

`src/data/timeWeightOverrides.ts`:

```ts
/**
 * Exercises typed `.time` in the legacy Swift source that also carry external
 * load, so a set must capture BOTH duration and weight.
 *
 * Everything else typed `.time` records duration only.
 * Reviewed against the full 27-item `.time` list — see the audit gate on Task 3.
 */
export const TIME_WEIGHT_OVERRIDES: readonly string[] = [
  "Farmer's Walk",
  'Suitcase Carry',
  'Bottoms-Up Kettlebell Walk',
  'Overhead Hold',
  'Batwing Hold',
  'Lateral Raise Hold',
  'Triceps Extension Hold',
  'Isometric Leg Extension',
  'Cable Pallof Press',
] as const
```

- [ ] **Step 3: Write the extraction script**

`scripts/extract-exercises.mjs`:

```js
import { readFileSync, writeFileSync } from 'node:fs'
import { TIME_WEIGHT_OVERRIDES } from '../src/data/timeWeightOverrides.ts'

const SRC = 'legacy-ios/WorkoutModels.swift'
const OUT = 'src/data/exercises.json'

const swift = readFileSync(SRC, 'utf8')

// 1. Catalog entries: name, muscleGroup, type
const defRe =
  /ExerciseDefinition\(name:\s*"([^"]+)",\s*muscleGroup:\s*\.(\w+),\s*type:\s*\.(\w+)/g
const defs = [...swift.matchAll(defRe)].map(([, name, muscleGroup, type]) => ({
  name, muscleGroup, type,
}))

// 2. Muscle activation, keyed by exercise name
const actRe =
  /"([^"]+)":\s*MuscleActivation\(primary:\s*\[([^\]]*)\],\s*secondary:\s*\[([^\]]*)\]\)/g
const muscles = new Map()
for (const [, name, primary, secondary] of swift.matchAll(actRe)) {
  const split = (s) =>
    s.split(',').map((m) => m.trim().replace(/^\./, '')).filter(Boolean)
  muscles.set(name, { primary: split(primary), secondary: split(secondary) })
}

const slug = (name) =>
  name.toLowerCase()
      .replace(/'/g, '')
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/^-|-$/g, '')

const overrides = new Set(TIME_WEIGHT_OVERRIDES)

const tracksFor = ({ name, type }) => {
  if (type === 'weight') return 'repsWeight'
  if (type === 'bodyweight') return 'repsOnly'
  if (type === 'time') return overrides.has(name) ? 'timeWeight' : 'time'
  throw new Error(`Unknown ExerciseType "${type}" for "${name}"`)
}

const exercises = defs.map((d) => {
  const m = muscles.get(d.name)
  if (!m) throw new Error(`No MuscleActivation entry for "${d.name}"`)
  return {
    id: slug(d.name),
    name: d.name,
    muscleGroup: d.muscleGroup,
    primaryMuscles: m.primary,
    secondaryMuscles: m.secondary,
    tracks: tracksFor(d),
  }
})

// Fail loudly rather than emitting a bad catalog
if (exercises.length !== 118) {
  throw new Error(`Expected 118 exercises, extracted ${exercises.length}`)
}
const ids = new Set(exercises.map((e) => e.id))
if (ids.size !== 118) throw new Error(`Slug collision: ${118 - ids.size} duplicate id(s)`)

for (const name of overrides) {
  if (!exercises.some((e) => e.name === name)) {
    throw new Error(`Override "${name}" matches no catalog exercise — typo?`)
  }
}

writeFileSync(OUT, JSON.stringify(exercises, null, 2) + '\n')
console.log(`Wrote ${exercises.length} exercises to ${OUT}`)
```

Note: the script imports a `.ts` file. Node 24 cannot do that natively, so run it through Vite's loader — see Step 4.

- [ ] **Step 4: Run the extraction**

Because of the `.ts` import, run via `vite-node`:

```bash
npx vite-node scripts/extract-exercises.mjs
```

If `vite-node` is unavailable, install it as a dev dependency (`npm i -D vite-node`) and update the `extract-exercises` npm script to `vite-node scripts/extract-exercises.mjs`.

Expected: `Wrote 118 exercises to src/data/exercises.json`

If it throws `No MuscleActivation entry for "<name>"`, the regex missed a multi-line entry — widen the pattern, do not delete the exercise.

- [ ] **Step 5: Write the catalog tests**

`tests/exercises.test.ts`:

```ts
import { describe, it, expect } from 'vitest'
import exercises from '../src/data/exercises.json'
import { MUSCLE_GROUPS, type Exercise, type Tracks } from '../src/types'
import { TIME_WEIGHT_OVERRIDES } from '../src/data/timeWeightOverrides'

const all = exercises as Exercise[]
const TRACKS: Tracks[] = ['repsWeight', 'repsOnly', 'time', 'timeWeight']

describe('exercise catalog', () => {
  it('has exactly 118 entries', () => {
    expect(all).toHaveLength(118)
  })

  it('has 118 distinct ids', () => {
    expect(new Set(all.map((e) => e.id)).size).toBe(118)
  })

  it('has 118 distinct names', () => {
    expect(new Set(all.map((e) => e.name)).size).toBe(118)
  })

  it('gives every exercise a valid muscle group', () => {
    const bad = all.filter((e) => !MUSCLE_GROUPS.includes(e.muscleGroup))
    expect(bad.map((e) => e.name)).toEqual([])
  })

  it('gives every exercise at least one primary muscle', () => {
    const bad = all.filter((e) => e.primaryMuscles.length === 0)
    expect(bad.map((e) => e.name)).toEqual([])
  })

  it('gives every exercise a valid tracks value', () => {
    const bad = all.filter((e) => !TRACKS.includes(e.tracks))
    expect(bad.map((e) => e.name)).toEqual([])
  })

  it('produces url-safe ids', () => {
    const bad = all.filter((e) => !/^[a-z0-9]+(-[a-z0-9]+)*$/.test(e.id))
    expect(bad.map((e) => e.id)).toEqual([])
  })

  it('classifies 27 exercises as time-based', () => {
    const timed = all.filter((e) => e.tracks === 'time' || e.tracks === 'timeWeight')
    expect(timed).toHaveLength(27)
  })

  it('applies every timeWeight override, and only to timed exercises', () => {
    const applied = all.filter((e) => e.tracks === 'timeWeight').map((e) => e.name).sort()
    expect(applied).toEqual([...TIME_WEIGHT_OVERRIDES].sort())
  })

  it('never marks a repsWeight exercise as timed', () => {
    const bench = all.find((e) => e.name === 'Barbell Bench Press')
    expect(bench?.tracks).toBe('repsWeight')
  })

  it('marks an unloaded hold as time, not repsOnly', () => {
    const plank = all.find((e) => e.name === 'Forearm Plank')
    expect(plank?.tracks).toBe('time')
  })

  it('marks a loaded carry as timeWeight', () => {
    const walk = all.find((e) => e.name === "Farmer's Walk")
    expect(walk?.tracks).toBe('timeWeight')
  })

  it('marks a bodyweight press as repsOnly', () => {
    const pushup = all.find((e) => e.name === 'Diamond Push-Up')
    expect(pushup?.tracks).toBe('repsOnly')
  })
})
```

- [ ] **Step 6: Run the tests**

Run: `npm test -- exercises`
Expected: all 13 tests pass. If "classifies 27 exercises as time-based" fails, the `.time` count in the Swift source differs from the verified 27 — stop and investigate rather than adjusting the expected number.

All exercise names and slugs referenced in this plan are **verified against the real Swift source** — do not substitute guesses:

| Name in source | Slug the script produces |
|---|---|
| `Barbell Bench Press` | `barbell-bench-press` |
| `Barbell High-Bar Squat` | `barbell-high-bar-squat` |
| `Forearm Plank` | `forearm-plank` |
| `Farmer's Walk` | `farmers-walk` |
| `Diamond Push-Up` | `diamond-push-up` |

Note there is **no plain "Push-Up"** in the catalog — only variants (Archer, Decline, Diamond, Handstand, …). `Barbell High-Bar Squat` carries a hyphen, which the slug rule collapses correctly.

- [ ] **Step 7: Commit**

```bash
git add -A
git commit -m "feat: extract 118-exercise catalog from legacy Swift source"
```

- [ ] **Step 8: ⚠️ AUDIT GATE — dispatch a reviewer**

Dispatch a fresh reviewer agent with these boundaries:

> Read `src/data/exercises.json`, `src/data/timeWeightOverrides.ts`, and `legacy-ios/WorkoutModels.swift`.
> Read-only — do not edit any file.
> Verify **only** these, and report each as CORRECT or WRONG with evidence:
> 1. Every one of the 27 exercises typed `.time` in the Swift source appears in the JSON with `tracks` of either `time` or `timeWeight`. List all 27 with their assigned value.
> 2. For each of those 27, is the `time` vs `timeWeight` split physically correct? An exercise carrying external load (barbell, dumbbell, kettlebell, cable, machine, weighted vest) must be `timeWeight`; a purely bodyweight hold must be `time`. Name every one you believe is misclassified and say why.
> 3. Every `primaryMuscles` array in the JSON matches the `primary:` array for that exercise name in `ExerciseMuscleMap.map`. Report any mismatch.
> 4. No exercise has an empty `primaryMuscles` array.
> 5. The 62 `.weight` entries all became `repsWeight` and the 29 `.bodyweight` entries all became `repsOnly`.
> Do not comment on style, naming, architecture, or anything outside these five points.

**Then verify the reviewer's claims yourself before accepting any of them** — read the disputed rows in both files directly. A reviewer's classification opinion on a borderline exercise is an opinion, not a defect; only accept changes you can justify from the exercise's actual mechanics.

---

## Task 4: Dexie schema and repository layer

**Files:**
- Create: `src/db/schema.ts`, `src/db/repo.ts`
- Create: `tests/repo.test.ts`
- Modify: `src/types.ts` (add `Workout`, `SetLog`)

**Interfaces:**
- Consumes: `src/types.ts` from Task 3.
- Produces:
  - `db` — the Dexie instance, with tables `workouts` and `sets`.
  - `newId(): string`
  - `createWorkout(name: string): Promise<Workout>`
  - `getActiveWorkout(): Promise<Workout | undefined>`
  - `finishWorkout(id: string): Promise<void>`
  - `addSet(input: NewSet): Promise<SetLog>`
  - `updateSet(id: string, patch: Partial<SetLog>): Promise<void>`
  - `softDelete(table: 'workouts' | 'sets', id: string): Promise<void>`
  - `listCompletedWorkouts(): Promise<Workout[]>`
  - `listSets(workoutId: string): Promise<SetLog[]>`

- [ ] **Step 1: Add the remaining domain types to `src/types.ts`**

Append:

```ts
export interface SystemColumns {
  id: string
  updatedAt: number
  deleted: boolean
}

export type WorkoutStatus = 'active' | 'completed' | 'abandoned'

export interface Workout extends SystemColumns {
  name: string
  startedAt: number
  endedAt: number | null
  status: WorkoutStatus
  notes: string
}

export type SetKind = 'warmup' | 'working' | 'dropset' | 'failure'

export interface SetLog extends SystemColumns {
  workoutId: string
  exerciseId: string
  exerciseOrder: number
  setIndex: number
  kind: SetKind
  weight: number | null
  reps: number | null
  durationSeconds: number | null
  completed: boolean
  completedAt: number | null
  notes: string
}

export type NewSet = Omit<SetLog, keyof SystemColumns | 'completedAt'> &
  Partial<Pick<SetLog, 'completedAt'>>
```

- [ ] **Step 2: Write the Dexie schema**

`src/db/schema.ts`:

```ts
import Dexie, { type EntityTable } from 'dexie'
import type { SetLog, Workout } from '../types'

export class FitnessDB extends Dexie {
  workouts!: EntityTable<Workout, 'id'>
  sets!: EntityTable<SetLog, 'id'>

  constructor(name = 'fitness') {
    super(name)
    this.version(1).stores({
      workouts: 'id, status, startedAt, updatedAt, deleted',
      sets: 'id, workoutId, exerciseId, updatedAt, deleted, [workoutId+exerciseOrder]',
    })
  }
}

export const db = new FitnessDB()
```

- [ ] **Step 3: Write the failing repository tests**

`tests/repo.test.ts`:

```ts
import 'fake-indexeddb/auto'
import { describe, it, expect, beforeEach } from 'vitest'
import { FitnessDB } from '../src/db/schema'
import {
  setDb, createWorkout, getActiveWorkout, finishWorkout,
  addSet, updateSet, softDelete, listCompletedWorkouts, listSets,
} from '../src/db/repo'

let dbCounter = 0

beforeEach(async () => {
  const fresh = new FitnessDB(`test-${dbCounter++}`)
  setDb(fresh)
  await fresh.open()
})

const workingSet = (workoutId: string) => ({
  workoutId,
  exerciseId: 'barbell-bench-press',
  exerciseOrder: 0,
  setIndex: 0,
  kind: 'working' as const,
  weight: 80,
  reps: 8,
  durationSeconds: null,
  completed: true,
  notes: '',
})

describe('repo', () => {
  it('creates a workout with system columns populated', async () => {
    const w = await createWorkout('Push Day')
    expect(w.id).toMatch(/^[0-9a-f-]{36}$/)
    expect(w.updatedAt).toBeGreaterThan(0)
    expect(w.deleted).toBe(false)
    expect(w.status).toBe('active')
    expect(w.endedAt).toBeNull()
  })

  it('finds the active workout', async () => {
    const w = await createWorkout('Push Day')
    expect((await getActiveWorkout())?.id).toBe(w.id)
  })

  it('returns undefined when no workout is active', async () => {
    expect(await getActiveWorkout()).toBeUndefined()
  })

  it('finishing a workout clears it from active and sets endedAt', async () => {
    const w = await createWorkout('Push Day')
    await finishWorkout(w.id)
    expect(await getActiveWorkout()).toBeUndefined()
    const done = await listCompletedWorkouts()
    expect(done).toHaveLength(1)
    expect(done[0]!.endedAt).toBeGreaterThan(0)
    expect(done[0]!.status).toBe('completed')
  })

  it('stores and lists sets for a workout', async () => {
    const w = await createWorkout('Push Day')
    await addSet(workingSet(w.id))
    const sets = await listSets(w.id)
    expect(sets).toHaveLength(1)
    expect(sets[0]!.weight).toBe(80)
    expect(sets[0]!.reps).toBe(8)
  })

  it('stores a time-based set with no reps or weight', async () => {
    const w = await createWorkout('Core')
    await addSet({
      ...workingSet(w.id),
      exerciseId: 'forearm-plank',
      weight: null, reps: null, durationSeconds: 60,
    })
    const sets = await listSets(w.id)
    expect(sets[0]!.durationSeconds).toBe(60)
    expect(sets[0]!.reps).toBeNull()
    expect(sets[0]!.weight).toBeNull()
  })

  it('bumps updatedAt on update', async () => {
    const w = await createWorkout('Push Day')
    const s = await addSet(workingSet(w.id))
    const before = s.updatedAt
    await new Promise((r) => setTimeout(r, 2))
    await updateSet(s.id, { reps: 10 })
    const after = (await listSets(w.id))[0]!
    expect(after.reps).toBe(10)
    expect(after.updatedAt).toBeGreaterThan(before)
  })

  it('soft-deletes rather than removing', async () => {
    const w = await createWorkout('Push Day')
    const s = await addSet(workingSet(w.id))
    await softDelete('sets', s.id)
    expect(await listSets(w.id)).toHaveLength(0)
    const raw = await (await import('../src/db/repo')).rawGet('sets', s.id)
    expect(raw?.deleted).toBe(true)
  })

  it('excludes soft-deleted workouts from the completed list', async () => {
    const w = await createWorkout('Push Day')
    await finishWorkout(w.id)
    await softDelete('workouts', w.id)
    expect(await listCompletedWorkouts()).toHaveLength(0)
  })
})
```

- [ ] **Step 4: Run the tests to verify they fail**

Run: `npm test -- repo`
Expected: FAIL — `Cannot find module '../src/db/repo'`

- [ ] **Step 5: Implement the repository**

`src/db/repo.ts`. `setDb` exists purely so tests can swap in a fresh database per test; production code never calls it.

```ts
import { FitnessDB, db as defaultDb } from './schema'
import type { NewSet, SetLog, Workout } from '../types'

let db: FitnessDB = defaultDb
export function setDb(next: FitnessDB) { db = next }

export const newId = () => crypto.randomUUID()

const stamp = () => ({ updatedAt: Date.now(), deleted: false })

export async function createWorkout(name: string): Promise<Workout> {
  const w: Workout = {
    id: newId(),
    name,
    startedAt: Date.now(),
    endedAt: null,
    status: 'active',
    notes: '',
    ...stamp(),
  }
  await db.workouts.add(w)
  return w
}

export async function getActiveWorkout(): Promise<Workout | undefined> {
  const rows = await db.workouts.where('status').equals('active').toArray()
  return rows.find((w) => !w.deleted)
}

export async function finishWorkout(id: string): Promise<void> {
  await db.workouts.update(id, {
    status: 'completed',
    endedAt: Date.now(),
    updatedAt: Date.now(),
  })
}

export async function addSet(input: NewSet): Promise<SetLog> {
  const s: SetLog = {
    ...input,
    completedAt: input.completed ? Date.now() : null,
    id: newId(),
    ...stamp(),
  }
  await db.sets.add(s)
  return s
}

export async function updateSet(id: string, patch: Partial<SetLog>): Promise<void> {
  await db.sets.update(id, { ...patch, updatedAt: Date.now() })
}

/**
 * Switch rather than `db[table].update(...)` — indexing a union of two
 * differently-typed EntityTables does not narrow, and TypeScript rejects the
 * dynamic form under `strict`.
 */
export async function softDelete(
  table: 'workouts' | 'sets',
  id: string,
): Promise<void> {
  const patch = { deleted: true, updatedAt: Date.now() }
  if (table === 'workouts') await db.workouts.update(id, patch)
  else await db.sets.update(id, patch)
}

export async function listCompletedWorkouts(): Promise<Workout[]> {
  const rows = await db.workouts.where('status').equals('completed').toArray()
  return rows.filter((w) => !w.deleted).sort((a, b) => b.startedAt - a.startedAt)
}

export async function listSets(workoutId: string): Promise<SetLog[]> {
  const rows = await db.sets.where('workoutId').equals(workoutId).toArray()
  return rows
    .filter((s) => !s.deleted)
    .sort((a, b) => a.exerciseOrder - b.exerciseOrder || a.setIndex - b.setIndex)
}

/** Test/debug escape hatch — returns soft-deleted rows too. */
export async function rawGet(table: 'workouts' | 'sets', id: string) {
  return table === 'workouts' ? db.workouts.get(id) : db.sets.get(id)
}
```

- [ ] **Step 6: Run the tests to verify they pass**

Run: `npm test -- repo`
Expected: all 9 tests pass.

- [ ] **Step 7: Commit**

```bash
git add -A
git commit -m "feat: add Dexie schema and repository layer with soft deletes"
```

---

## Task 5: Set-shape and volume engines  ⚠️ AUDIT GATE

**Files:**
- Create: `src/engines/setShape.ts`, `src/engines/volume.ts`
- Create: `tests/setShape.test.ts`, `tests/volume.test.ts`

**Interfaces:**
- Consumes: `Tracks`, `SetLog`, `Exercise` from `src/types.ts`.
- Produces:
  - `requiredFields(tracks: Tracks): { weight: 'required' | 'optional' | 'hidden'; reps: ...; duration: ... }`
  - `isSetComplete(set: SetLog, tracks: Tracks): boolean`
  - `estimated1RM(set: SetLog, tracks: Tracks): number | null`
  - `setVolumeKg(set: SetLog, tracks: Tracks): number`
  - `sessionDurationSeconds(sets: SetLog[], tracksFor: (id: string) => Tracks): number`

- [ ] **Step 1: Write the failing set-shape tests**

`tests/setShape.test.ts`:

```ts
import { describe, it, expect } from 'vitest'
import { requiredFields, isSetComplete } from '../src/engines/setShape'
import type { SetLog } from '../src/types'

const base: SetLog = {
  id: 'x', updatedAt: 1, deleted: false,
  workoutId: 'w', exerciseId: 'e', exerciseOrder: 0, setIndex: 0,
  kind: 'working', weight: null, reps: null, durationSeconds: null,
  completed: false, completedAt: null, notes: '',
}

describe('requiredFields', () => {
  it('repsWeight needs both weight and reps', () => {
    expect(requiredFields('repsWeight')).toEqual({
      weight: 'required', reps: 'required', duration: 'hidden',
    })
  })

  it('repsOnly needs reps and allows optional weight', () => {
    expect(requiredFields('repsOnly')).toEqual({
      weight: 'optional', reps: 'required', duration: 'hidden',
    })
  })

  it('time needs duration only', () => {
    expect(requiredFields('time')).toEqual({
      weight: 'hidden', reps: 'hidden', duration: 'required',
    })
  })

  it('timeWeight needs duration and weight', () => {
    expect(requiredFields('timeWeight')).toEqual({
      weight: 'required', reps: 'hidden', duration: 'required',
    })
  })
})

describe('isSetComplete', () => {
  it('accepts a filled repsWeight set', () => {
    expect(isSetComplete({ ...base, weight: 80, reps: 8 }, 'repsWeight')).toBe(true)
  })

  it('rejects a repsWeight set missing weight', () => {
    expect(isSetComplete({ ...base, reps: 8 }, 'repsWeight')).toBe(false)
  })

  it('accepts a bodyweight set with reps and no weight', () => {
    expect(isSetComplete({ ...base, reps: 12, weight: null }, 'repsOnly')).toBe(true)
  })

  it('accepts a bodyweight set with added load', () => {
    expect(isSetComplete({ ...base, reps: 5, weight: 20 }, 'repsOnly')).toBe(true)
  })

  it('rejects a repsOnly set with no reps', () => {
    expect(isSetComplete({ ...base, weight: 20 }, 'repsOnly')).toBe(false)
  })

  it('accepts a plank with duration only', () => {
    expect(isSetComplete({ ...base, durationSeconds: 60 }, 'time')).toBe(true)
  })

  it('rejects a plank with zero duration', () => {
    expect(isSetComplete({ ...base, durationSeconds: 0 }, 'time')).toBe(false)
  })

  it("rejects a farmer's walk missing weight", () => {
    expect(isSetComplete({ ...base, durationSeconds: 45 }, 'timeWeight')).toBe(false)
  })

  it("accepts a farmer's walk with both", () => {
    expect(isSetComplete({ ...base, durationSeconds: 45, weight: 32 }, 'timeWeight')).toBe(true)
  })
})
```

The key asymmetry: for `repsOnly`, weight is **optional** — a set of push-ups with `reps: 12` and no weight is complete, but a set with weight and no reps is not. Weighted pull-ups use the same shape with weight filled in.

- [ ] **Step 2: Run to verify failure**

Run: `npm test -- setShape`
Expected: FAIL — module not found.

- [ ] **Step 3: Implement `src/engines/setShape.ts`**

```ts
import type { SetLog, Tracks } from '../types'

export type FieldRule = 'required' | 'optional' | 'hidden'

export interface FieldRules {
  weight: FieldRule
  reps: FieldRule
  duration: FieldRule
}

const RULES: Record<Tracks, FieldRules> = {
  repsWeight: { weight: 'required', reps: 'required', duration: 'hidden' },
  repsOnly:   { weight: 'optional', reps: 'required', duration: 'hidden' },
  time:       { weight: 'hidden',   reps: 'hidden',   duration: 'required' },
  timeWeight: { weight: 'required', reps: 'hidden',   duration: 'required' },
}

export function requiredFields(tracks: Tracks): FieldRules {
  return RULES[tracks]
}

const present = (v: number | null): boolean => v !== null && v > 0

export function isSetComplete(set: SetLog, tracks: Tracks): boolean {
  const r = RULES[tracks]
  if (r.weight === 'required' && !present(set.weight)) return false
  if (r.reps === 'required' && !present(set.reps)) return false
  if (r.duration === 'required' && !present(set.durationSeconds)) return false
  return true
}
```

- [ ] **Step 4: Run to verify pass**

Run: `npm test -- setShape`
Expected: all 13 tests pass (4 `requiredFields`, 9 `isSetComplete`).

- [ ] **Step 5: Write the failing volume tests**

`tests/volume.test.ts`:

```ts
import { describe, it, expect } from 'vitest'
import { estimated1RM, setVolumeKg, sessionDurationSeconds } from '../src/engines/volume'
import type { SetLog, Tracks } from '../src/types'

const s = (p: Partial<SetLog>): SetLog => ({
  id: 'x', updatedAt: 1, deleted: false,
  workoutId: 'w', exerciseId: 'e', exerciseOrder: 0, setIndex: 0,
  kind: 'working', weight: null, reps: null, durationSeconds: null,
  completed: true, completedAt: 1, notes: '', ...p,
})

describe('estimated1RM (Epley)', () => {
  it('computes 100kg x 10 as 133.33', () => {
    expect(estimated1RM(s({ weight: 100, reps: 10 }), 'repsWeight')).toBeCloseTo(133.333, 3)
  })

  it('returns the weight itself for a single', () => {
    expect(estimated1RM(s({ weight: 100, reps: 1 }), 'repsWeight')).toBeCloseTo(103.333, 3)
  })

  it('returns null for a time-based set', () => {
    expect(estimated1RM(s({ durationSeconds: 60 }), 'time')).toBeNull()
  })

  it('returns null for a weighted carry — duration is not a rep', () => {
    expect(estimated1RM(s({ durationSeconds: 45, weight: 32 }), 'timeWeight')).toBeNull()
  })

  it('returns null for an unloaded bodyweight set', () => {
    expect(estimated1RM(s({ reps: 12 }), 'repsOnly')).toBeNull()
  })

  it('computes for a loaded bodyweight set', () => {
    expect(estimated1RM(s({ reps: 5, weight: 20 }), 'repsOnly')).toBeCloseTo(23.333, 3)
  })

  it('returns null for an incomplete set', () => {
    expect(estimated1RM(s({ weight: 100, reps: 10, completed: false }), 'repsWeight')).toBeNull()
  })

  it('excludes warm-ups', () => {
    expect(estimated1RM(s({ weight: 100, reps: 10, kind: 'warmup' }), 'repsWeight')).toBeNull()
  })
})

describe('setVolumeKg', () => {
  it('is weight times reps', () => {
    expect(setVolumeKg(s({ weight: 80, reps: 8 }), 'repsWeight')).toBe(640)
  })

  it('is zero for a time-based set — duration is never kilograms', () => {
    expect(setVolumeKg(s({ durationSeconds: 60 }), 'time')).toBe(0)
  })

  it('is zero for a weighted carry', () => {
    expect(setVolumeKg(s({ durationSeconds: 45, weight: 32 }), 'timeWeight')).toBe(0)
  })

  it('is zero for an unloaded bodyweight set', () => {
    expect(setVolumeKg(s({ reps: 12 }), 'repsOnly')).toBe(0)
  })

  it('counts added load on a bodyweight set', () => {
    expect(setVolumeKg(s({ reps: 5, weight: 20 }), 'repsOnly')).toBe(100)
  })

  it('excludes warm-ups', () => {
    expect(setVolumeKg(s({ weight: 80, reps: 8, kind: 'warmup' }), 'repsWeight')).toBe(0)
  })

  it('excludes incomplete sets', () => {
    expect(setVolumeKg(s({ weight: 80, reps: 8, completed: false }), 'repsWeight')).toBe(0)
  })
})

describe('sessionDurationSeconds', () => {
  it('sums only time-based sets', () => {
    const tracksFor = (id: string): Tracks => (id === 'plank' ? 'time' : 'repsWeight')
    const sets = [
      s({ exerciseId: 'plank', durationSeconds: 60 }),
      s({ exerciseId: 'plank', durationSeconds: 45 }),
      s({ exerciseId: 'bench', weight: 80, reps: 8 }),
    ]
    expect(sessionDurationSeconds(sets, tracksFor)).toBe(105)
  })
})
```

- [ ] **Step 6: Run to verify failure**

Run: `npm test -- volume`
Expected: FAIL — module not found.

- [ ] **Step 7: Implement `src/engines/volume.ts`**

```ts
import type { SetLog, Tracks } from '../types'

const counts = (set: SetLog): boolean =>
  set.completed && !set.deleted && set.kind !== 'warmup'

const isTimed = (tracks: Tracks): boolean =>
  tracks === 'time' || tracks === 'timeWeight'

/**
 * Epley estimated one-rep max. Returns null wherever the concept does not
 * apply: timed exercises (a 45s carry has no rep count), unloaded bodyweight
 * sets, warm-ups, and incomplete sets.
 */
export function estimated1RM(set: SetLog, tracks: Tracks): number | null {
  if (!counts(set)) return null
  if (isTimed(tracks)) return null
  if (set.weight === null || set.weight <= 0) return null
  if (set.reps === null || set.reps <= 0) return null
  return set.weight * (1 + set.reps / 30)
}

/** Kilogram volume. Timed work contributes zero — it is measured in seconds. */
export function setVolumeKg(set: SetLog, tracks: Tracks): number {
  if (!counts(set)) return 0
  if (isTimed(tracks)) return 0
  if (set.weight === null || set.reps === null) return 0
  return set.weight * set.reps
}

/** Total timed work in a session, in seconds. Never mixed with kilograms. */
export function sessionDurationSeconds(
  sets: SetLog[],
  tracksFor: (exerciseId: string) => Tracks,
): number {
  return sets.reduce((total, set) => {
    if (!counts(set)) return total
    if (!isTimed(tracksFor(set.exerciseId))) return total
    return total + (set.durationSeconds ?? 0)
  }, 0)
}
```

- [ ] **Step 8: Run the full suite**

Run: `npm test`
Expected: every test passes — sanity, exercises, repo, setShape, volume.

- [ ] **Step 9: Commit**

```bash
git add -A
git commit -m "feat: add set-shape and volume engines with time-based handling"
```

- [ ] **Step 10: ⚠️ AUDIT GATE — dispatch a reviewer**

Dispatch a fresh reviewer agent with these boundaries:

> Read `src/engines/setShape.ts`, `src/engines/volume.ts`, `tests/setShape.test.ts`, `tests/volume.test.ts`.
> Read-only — do not edit any file.
> Report only defects, each as a concrete failing input → wrong output:
> 1. Is the Epley implementation exactly `weight × (1 + reps / 30)`?
> 2. Can `estimated1RM` ever return a non-null number for a `time` or `timeWeight` exercise? Give the input if so.
> 3. Can `setVolumeKg` ever return a non-zero value derived from `durationSeconds`? Give the input if so.
> 4. Are there input combinations the tests do not cover where either function returns a wrong or misleading value — negative weight, zero reps, `NaN`, a `dropset` or `failure` set kind?
> 5. Do `requiredFields` and `isSetComplete` agree with each other for all four `Tracks` values, or is there a combination where `isSetComplete` returns true while a `required` field is absent?
> Do not comment on naming, formatting, or architecture.

**Verify every reported defect against the code yourself before acting on it.** Note that `dropset` and `failure` sets counting toward volume is intentional, not a bug — only `warmup` is excluded.

---

## Task 6: Active-workout state hook

**Files:**
- Create: `src/hooks/useActiveWorkout.ts`, `src/lib/exercises.ts`
- Create: `tests/activeWorkout.test.ts`

**Interfaces:**
- Consumes: everything from Tasks 3–5.
- Produces:
  - `src/lib/exercises.ts` exporting `ALL_EXERCISES: Exercise[]`, `exerciseById(id: string): Exercise | undefined`, `tracksFor(id: string): Tracks`, `searchExercises(query: string): Exercise[]`
  - `useActiveWorkout()` returning `{ workout, sets, start, addExerciseSet, completeSet, finish, isLoading }`

- [ ] **Step 1: Create the exercise lookup module**

`src/lib/exercises.ts`:

```ts
import raw from '../data/exercises.json'
import type { Exercise, Tracks } from '../types'

export const ALL_EXERCISES = raw as Exercise[]

const byId = new Map(ALL_EXERCISES.map((e) => [e.id, e]))

export const exerciseById = (id: string): Exercise | undefined => byId.get(id)

export function tracksFor(id: string): Tracks {
  const e = byId.get(id)
  if (!e) throw new Error(`Unknown exercise id: ${id}`)
  return e.tracks
}

/** Subsequence match so "bnch" finds "Barbell Bench Press". */
export function searchExercises(query: string): Exercise[] {
  const q = query.trim().toLowerCase()
  if (!q) return ALL_EXERCISES
  const matches = (name: string) => {
    const n = name.toLowerCase()
    let i = 0
    for (const ch of n) if (ch === q[i]) i++
    return i === q.length
  }
  return ALL_EXERCISES.filter(
    (e) => e.name.toLowerCase().includes(q) || matches(e.name),
  )
}
```

- [ ] **Step 2: Write the failing tests**

`tests/activeWorkout.test.ts`:

```ts
import 'fake-indexeddb/auto'
import { describe, it, expect, beforeEach } from 'vitest'
import { FitnessDB } from '../src/db/schema'
import { setDb, createWorkout, addSet, listSets, getActiveWorkout, finishWorkout } from '../src/db/repo'
import { searchExercises, tracksFor, exerciseById } from '../src/lib/exercises'

let n = 0
beforeEach(async () => {
  const fresh = new FitnessDB(`aw-${n++}`)
  setDb(fresh)
  await fresh.open()
})

describe('searchExercises', () => {
  it('finds by substring', () => {
    const r = searchExercises('bench')
    expect(r.some((e) => e.name === 'Barbell Bench Press')).toBe(true)
  })

  it('finds by subsequence abbreviation', () => {
    const r = searchExercises('bnch')
    expect(r.some((e) => e.name === 'Barbell Bench Press')).toBe(true)
  })

  it('returns everything for an empty query', () => {
    expect(searchExercises('')).toHaveLength(118)
  })

  it('returns nothing for gibberish', () => {
    expect(searchExercises('zzzqqq')).toHaveLength(0)
  })
})

describe('tracksFor', () => {
  it('resolves a barbell lift', () => {
    expect(tracksFor('barbell-bench-press')).toBe('repsWeight')
  })

  it('resolves a plank', () => {
    expect(tracksFor('forearm-plank')).toBe('time')
  })

  it('throws on an unknown id rather than guessing', () => {
    expect(() => tracksFor('nope')).toThrow(/Unknown exercise id/)
  })
})

describe('workout lifecycle', () => {
  it('logs a mixed session and keeps each set shape intact', async () => {
    const w = await createWorkout('Mixed')
    await addSet({
      workoutId: w.id, exerciseId: 'barbell-bench-press', exerciseOrder: 0,
      setIndex: 0, kind: 'working', weight: 80, reps: 8,
      durationSeconds: null, completed: true, notes: '',
    })
    await addSet({
      workoutId: w.id, exerciseId: 'forearm-plank', exerciseOrder: 1,
      setIndex: 0, kind: 'working', weight: null, reps: null,
      durationSeconds: 60, completed: true, notes: '',
    })
    const sets = await listSets(w.id)
    expect(sets).toHaveLength(2)
    expect(sets[0]!.exerciseId).toBe('barbell-bench-press')
    expect(sets[1]!.durationSeconds).toBe(60)
    expect(exerciseById(sets[1]!.exerciseId)?.tracks).toBe('time')
  })

  it('only one workout is active at a time', async () => {
    const a = await createWorkout('A')
    await finishWorkout(a.id)
    const b = await createWorkout('B')
    expect((await getActiveWorkout())?.id).toBe(b.id)
  })
})
```

- [ ] **Step 3: Run to verify failure**

Run: `npm test -- activeWorkout`
Expected: FAIL — `Cannot find module '../src/lib/exercises'` (or passing only after Step 1 — in that case the lifecycle tests should still run green, since they exercise Task 4 code).

- [ ] **Step 4: Implement the hook**

`src/hooks/useActiveWorkout.ts`:

```ts
import { useCallback, useEffect, useState } from 'react'
import {
  addSet, createWorkout, finishWorkout, getActiveWorkout, listSets, updateSet,
} from '../db/repo'
import type { NewSet, SetLog, Workout } from '../types'

export function useActiveWorkout() {
  const [workout, setWorkout] = useState<Workout | null>(null)
  const [sets, setSets] = useState<SetLog[]>([])
  const [isLoading, setLoading] = useState(true)

  const refresh = useCallback(async () => {
    const w = (await getActiveWorkout()) ?? null
    setWorkout(w)
    setSets(w ? await listSets(w.id) : [])
    setLoading(false)
  }, [])

  useEffect(() => { void refresh() }, [refresh])

  const start = useCallback(async (name: string) => {
    await createWorkout(name)
    await refresh()
  }, [refresh])

  const addExerciseSet = useCallback(async (input: NewSet) => {
    await addSet(input)
    await refresh()
  }, [refresh])

  const completeSet = useCallback(async (id: string, patch: Partial<SetLog>) => {
    await updateSet(id, { ...patch, completed: true, completedAt: Date.now() })
    await refresh()
  }, [refresh])

  const finish = useCallback(async () => {
    if (!workout) return
    await finishWorkout(workout.id)
    await refresh()
  }, [workout, refresh])

  return { workout, sets, start, addExerciseSet, completeSet, finish, isLoading }
}
```

- [ ] **Step 5: Run to verify pass**

Run: `npm test -- activeWorkout`
Expected: all 9 tests pass.

- [ ] **Step 6: Commit**

```bash
git add -A
git commit -m "feat: add exercise lookup and active-workout state hook"
```

---

## Task 7: The logging UI

**Files:**
- Create: `src/components/SetRow.tsx`, `src/components/SetRow.module.css`, `src/components/ExercisePicker.tsx`, `src/components/ExercisePicker.module.css`, `src/screens/WorkoutScreen.tsx`, `src/screens/WorkoutScreen.module.css`, `src/screens/HomeScreen.tsx`, `src/screens/HomeScreen.module.css`
- Modify: `src/App.tsx`

**Interfaces:**
- Consumes: `useActiveWorkout`, `searchExercises`, `requiredFields`, `tracksFor`, `exerciseById`, `listCompletedWorkouts`.
- Produces: the `data-testid` attributes Task 8's Playwright test depends on — `start-workout`, `add-exercise`, `exercise-search`, `exercise-option-<id>`, `set-row`, `set-weight`, `set-reps`, `set-duration`, `complete-set`, `finish-workout`, `session-list`, `session-item`.

Every `data-testid` above is a contract. Renaming one breaks Task 8.

- [ ] **Step 1: Build `SetRow`**

The component reads `requiredFields(tracks)` and renders only the inputs that exercise needs — this is what makes the 27 timed exercises loggable.

`src/components/SetRow.tsx`:

```tsx
import { requiredFields } from '../engines/setShape'
import type { Tracks } from '../types'
import styles from './SetRow.module.css'

interface Props {
  index: number
  tracks: Tracks
  weight: number | null
  reps: number | null
  durationSeconds: number | null
  completed: boolean
  onChange: (patch: { weight?: number | null; reps?: number | null; durationSeconds?: number | null }) => void
  onComplete: () => void
}

export function SetRow(p: Props) {
  const rules = requiredFields(p.tracks)
  const num = (v: string) => (v === '' ? null : Number(v))

  return (
    <div className={`${styles.row} ${p.completed ? styles.done : ''}`} data-testid="set-row">
      <span className={styles.index}>{p.index + 1}</span>

      {rules.weight !== 'hidden' && (
        <label className={styles.field}>
          <span>kg</span>
          <input
            data-testid="set-weight" type="number" inputMode="decimal" step="0.5"
            value={p.weight ?? ''} onChange={(e) => p.onChange({ weight: num(e.target.value) })}
          />
        </label>
      )}

      {rules.reps !== 'hidden' && (
        <label className={styles.field}>
          <span>reps</span>
          <input
            data-testid="set-reps" type="number" inputMode="numeric" step="1"
            value={p.reps ?? ''} onChange={(e) => p.onChange({ reps: num(e.target.value) })}
          />
        </label>
      )}

      {rules.duration !== 'hidden' && (
        <label className={styles.field}>
          <span>sec</span>
          <input
            data-testid="set-duration" type="number" inputMode="numeric" step="1"
            value={p.durationSeconds ?? ''}
            onChange={(e) => p.onChange({ durationSeconds: num(e.target.value) })}
          />
        </label>
      )}

      <button
        data-testid="complete-set" className={styles.check}
        onClick={p.onComplete} disabled={p.completed}
        aria-label={`Complete set ${p.index + 1}`}
      >
        ✓
      </button>
    </div>
  )
}
```

`src/components/SetRow.module.css`:

```css
.row {
  display: flex; align-items: flex-end; gap: var(--space-3);
  padding: var(--space-3); background: var(--bg-raised);
  border: 1px solid var(--border); border-radius: var(--radius-m);
  transition: background 200ms var(--spring), border-color 200ms var(--spring);
}
.done { border-color: var(--success); background: color-mix(in srgb, var(--success) 8%, var(--bg-raised)); }
.index { color: var(--text-faint); font-size: var(--text-s); min-width: 1.5ch; }
.field { display: flex; flex-direction: column; gap: var(--space-1); flex: 1; }
.field span { color: var(--text-dim); font-size: var(--text-xs); text-transform: uppercase; letter-spacing: 0.04em; }
.field input {
  width: 100%; padding: var(--space-2); font-size: var(--text-l);
  background: var(--bg-sunken); border: 1px solid var(--border);
  border-radius: var(--radius-s); text-align: center;
}
.check {
  width: 44px; height: 44px; border-radius: var(--radius-s);
  background: var(--bg-sunken); border: 1px solid var(--border);
  color: var(--text-dim); font-size: var(--text-l);
}
.check:disabled { background: var(--success); color: var(--accent-text); border-color: var(--success); }
```

- [ ] **Step 2: Build `ExercisePicker`**

`src/components/ExercisePicker.tsx`:

```tsx
import { useState } from 'react'
import { searchExercises } from '../lib/exercises'
import styles from './ExercisePicker.module.css'

export function ExercisePicker({ onPick, onCancel }: {
  onPick: (id: string) => void
  onCancel: () => void
}) {
  const [q, setQ] = useState('')
  const results = searchExercises(q).slice(0, 60)

  return (
    <div className={styles.sheet}>
      <div className={styles.head}>
        <input
          data-testid="exercise-search" autoFocus placeholder="Search exercises"
          value={q} onChange={(e) => setQ(e.target.value)} className={styles.search}
        />
        <button onClick={onCancel} className={styles.cancel}>Cancel</button>
      </div>
      <ul className={styles.list}>
        {results.map((e) => (
          <li key={e.id}>
            <button
              data-testid={`exercise-option-${e.id}`} className={styles.option}
              onClick={() => onPick(e.id)}
            >
              <span>{e.name}</span>
              <span className={styles.group}>{e.muscleGroup}</span>
            </button>
          </li>
        ))}
      </ul>
    </div>
  )
}
```

`src/components/ExercisePicker.module.css`:

```css
.sheet { position: fixed; inset: 0; background: var(--bg); display: flex; flex-direction: column; z-index: 10; }
.head { display: flex; gap: var(--space-3); padding: var(--space-4); border-bottom: 1px solid var(--border); }
.search { flex: 1; padding: var(--space-3); background: var(--bg-raised); border: 1px solid var(--border); border-radius: var(--radius-s); }
.cancel { color: var(--accent); }
.list { list-style: none; overflow-y: auto; flex: 1; }
.option { display: flex; justify-content: space-between; align-items: center; width: 100%; padding: var(--space-4); text-align: left; border-bottom: 1px solid var(--border); }
.group { color: var(--text-faint); font-size: var(--text-xs); text-transform: uppercase; letter-spacing: 0.04em; }
```

- [ ] **Step 3: Build `WorkoutScreen`**

`src/screens/WorkoutScreen.tsx`:

```tsx
import { useState } from 'react'
import { ExercisePicker } from '../components/ExercisePicker'
import { SetRow } from '../components/SetRow'
import { useActiveWorkout } from '../hooks/useActiveWorkout'
import { exerciseById, tracksFor } from '../lib/exercises'
import type { SetLog } from '../types'
import { updateSet } from '../db/repo'
import styles from './WorkoutScreen.module.css'

export function WorkoutScreen({ onFinished }: { onFinished: () => void }) {
  const { workout, sets, addExerciseSet, completeSet, finish } = useActiveWorkout()
  const [picking, setPicking] = useState(false)

  if (!workout) return null

  const orders = [...new Set(sets.map((s) => s.exerciseOrder))].sort((a, b) => a - b)
  const nextOrder = orders.length ? Math.max(...orders) + 1 : 0

  const pick = async (exerciseId: string) => {
    setPicking(false)
    await addExerciseSet({
      workoutId: workout.id, exerciseId, exerciseOrder: nextOrder, setIndex: 0,
      kind: 'working', weight: null, reps: null, durationSeconds: null,
      completed: false, notes: '',
    })
  }

  const addAnotherSet = async (s: SetLog) => {
    const siblings = sets.filter((x) => x.exerciseOrder === s.exerciseOrder)
    await addExerciseSet({
      workoutId: workout.id, exerciseId: s.exerciseId,
      exerciseOrder: s.exerciseOrder, setIndex: siblings.length,
      kind: 'working', weight: s.weight, reps: s.reps,
      durationSeconds: s.durationSeconds, completed: false, notes: '',
    })
  }

  return (
    <div className={styles.screen}>
      <header className={styles.header}>
        <h1>{workout.name}</h1>
        <button data-testid="finish-workout" className={styles.finish}
          onClick={async () => { await finish(); onFinished() }}>
          Finish
        </button>
      </header>

      <div className={styles.body}>
        {orders.map((order) => {
          const group = sets.filter((s) => s.exerciseOrder === order)
          const first = group[0]!
          const ex = exerciseById(first.exerciseId)
          return (
            <section key={order} className={styles.block}>
              <h2 className={styles.exName}>{ex?.name ?? first.exerciseId}</h2>
              {group.map((s, i) => (
                <SetRow
                  key={s.id} index={i} tracks={tracksFor(s.exerciseId)}
                  weight={s.weight} reps={s.reps} durationSeconds={s.durationSeconds}
                  completed={s.completed}
                  onChange={(patch) => void updateSet(s.id, patch)}
                  onComplete={() => void completeSet(s.id, {})}
                />
              ))}
              <button className={styles.addSet} onClick={() => void addAnotherSet(first)}>
                + Add set
              </button>
            </section>
          )
        })}

        <button data-testid="add-exercise" className={styles.addExercise}
          onClick={() => setPicking(true)}>
          + Add exercise
        </button>
      </div>

      {picking && <ExercisePicker onPick={pick} onCancel={() => setPicking(false)} />}
    </div>
  )
}
```

`src/screens/WorkoutScreen.module.css`:

```css
.screen { display: flex; flex-direction: column; min-height: 100%; }
.header {
  position: sticky; top: 0; display: flex; justify-content: space-between; align-items: center;
  padding: var(--space-4); background: var(--bg); border-bottom: 1px solid var(--border);
  padding-top: max(var(--space-4), env(safe-area-inset-top));
}
.header h1 { font-size: var(--text-l); }
.finish { color: var(--accent); font-weight: 600; }
.body { display: flex; flex-direction: column; gap: var(--space-5); padding: var(--space-4); }
.block { display: flex; flex-direction: column; gap: var(--space-2); }
.exName { font-size: var(--text-m); color: var(--text); margin-bottom: var(--space-1); }
.addSet { align-self: flex-start; color: var(--text-dim); font-size: var(--text-s); padding: var(--space-2) 0; }
.addExercise {
  padding: var(--space-4); border: 1px dashed var(--border);
  border-radius: var(--radius-m); color: var(--accent);
}
```

- [ ] **Step 4: Build `HomeScreen`**

`src/screens/HomeScreen.tsx`:

```tsx
import { useEffect, useState } from 'react'
import { listCompletedWorkouts } from '../db/repo'
import { useActiveWorkout } from '../hooks/useActiveWorkout'
import type { Workout } from '../types'
import styles from './HomeScreen.module.css'

export function HomeScreen({ onOpenWorkout }: { onOpenWorkout: () => void }) {
  const { workout, start, isLoading } = useActiveWorkout()
  const [past, setPast] = useState<Workout[]>([])

  useEffect(() => { void listCompletedWorkouts().then(setPast) }, [workout])

  if (isLoading) return null

  return (
    <div className={styles.screen}>
      <h1 className={styles.title}>Fitness</h1>

      {workout ? (
        <button data-testid="start-workout" className={styles.primary} onClick={onOpenWorkout}>
          Resume {workout.name}
        </button>
      ) : (
        <button
          data-testid="start-workout" className={styles.primary}
          onClick={async () => { await start('Workout'); onOpenWorkout() }}
        >
          Start workout
        </button>
      )}

      <h2 className={styles.subtitle}>History</h2>
      <ul data-testid="session-list" className={styles.list}>
        {past.map((w) => (
          <li key={w.id} data-testid="session-item" className={styles.item}>
            <span>{w.name}</span>
            <span className={styles.date}>
              {new Date(w.startedAt).toLocaleDateString()}
            </span>
          </li>
        ))}
      </ul>
      {past.length === 0 && <p className={styles.empty}>No sessions yet.</p>}
    </div>
  )
}
```

`src/screens/HomeScreen.module.css`:

```css
.screen { display: flex; flex-direction: column; gap: var(--space-4); padding: var(--space-5); padding-top: max(var(--space-5), env(safe-area-inset-top)); }
.title { font-size: var(--text-2xl); letter-spacing: -0.02em; }
.subtitle { font-size: var(--text-s); color: var(--text-dim); text-transform: uppercase; letter-spacing: 0.06em; margin-top: var(--space-4); }
.primary { padding: var(--space-4); background: var(--accent); color: var(--accent-text); border-radius: var(--radius-m); font-size: var(--text-m); font-weight: 600; }
.list { list-style: none; display: flex; flex-direction: column; gap: var(--space-2); }
.item { display: flex; justify-content: space-between; padding: var(--space-4); background: var(--bg-raised); border: 1px solid var(--border); border-radius: var(--radius-m); }
.date { color: var(--text-dim); font-size: var(--text-s); }
.empty { color: var(--text-faint); font-size: var(--text-s); }
```

- [ ] **Step 5: Wire up `App.tsx`**

```tsx
import { useState } from 'react'
import { HomeScreen } from './screens/HomeScreen'
import { WorkoutScreen } from './screens/WorkoutScreen'

export default function App() {
  const [screen, setScreen] = useState<'home' | 'workout'>('home')
  return screen === 'home'
    ? <HomeScreen onOpenWorkout={() => setScreen('workout')} />
    : <WorkoutScreen onFinished={() => setScreen('home')} />
}
```

- [ ] **Step 6: Verify manually in the browser**

Run: `npm run dev`, open http://localhost:5173

Check by hand:
1. "Start workout" → workout screen appears
2. "+ Add exercise" → search "bench" → pick Barbell Bench Press → a set row with **kg and reps** inputs appears
3. "+ Add exercise" → search "plank" → pick Forearm Plank → a set row with **only a sec input** appears
4. Enter values, tap ✓ → row turns green
5. "Finish" → back home, session appears under History
6. Reload the page → the session is still there

Step 3 is the one that proves the time-based fix works. If a plank shows kg/reps inputs, stop and fix before continuing.

- [ ] **Step 7: Verify the build and full suite**

```bash
npm run build
npm test
```

Expected: build clean, all tests pass.

- [ ] **Step 8: Commit**

```bash
git add -A
git commit -m "feat: add logging UI with track-aware set rows"
```

---

## Task 8: End-to-end proof  ⚠️ AUDIT GATE

**Files:**
- Create: `e2e/logging-loop.spec.ts`

**Interfaces:**
- Consumes: every `data-testid` listed in Task 7.
- Produces: the regression net every later plan builds on.

- [ ] **Step 1: Install the Playwright browser**

```bash
npx playwright install chromium
```

- [ ] **Step 2: Write the end-to-end test**

`e2e/logging-loop.spec.ts`:

```ts
import { test, expect } from '@playwright/test'

test.beforeEach(async ({ page }) => {
  await page.goto('/')
  await page.evaluate(() => indexedDB.deleteDatabase('fitness'))
  await page.reload()
})

test('logs a barbell lift and a timed hold, then persists across reload', async ({ page }) => {
  await page.getByTestId('start-workout').click()

  // A reps x weight exercise
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()

  const bench = page.getByTestId('set-row').first()
  await expect(bench.getByTestId('set-weight')).toBeVisible()
  await expect(bench.getByTestId('set-reps')).toBeVisible()
  await expect(bench.getByTestId('set-duration')).toHaveCount(0)

  await bench.getByTestId('set-weight').fill('80')
  await bench.getByTestId('set-reps').fill('8')
  await bench.getByTestId('complete-set').click()
  await expect(bench.getByTestId('complete-set')).toBeDisabled()

  // A time-based exercise — the case the original schema could not log
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('plank')
  await page.getByTestId('exercise-option-forearm-plank').click()

  const plank = page.getByTestId('set-row').last()
  await expect(plank.getByTestId('set-duration')).toBeVisible()
  await expect(plank.getByTestId('set-weight')).toHaveCount(0)
  await expect(plank.getByTestId('set-reps')).toHaveCount(0)

  await plank.getByTestId('set-duration').fill('60')
  await plank.getByTestId('complete-set').click()

  await page.getByTestId('finish-workout').click()
  await expect(page.getByTestId('session-item')).toHaveCount(1)

  // Persistence
  await page.reload()
  await expect(page.getByTestId('session-item')).toHaveCount(1)
})

test('resumes an interrupted workout after a reload', async ({ page }) => {
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('squat')
  await page.getByTestId('exercise-option-barbell-high-bar-squat').click()

  await page.reload()
  await expect(page.getByTestId('start-workout')).toContainText('Resume')
})

test('finds an exercise by abbreviation', async ({ page }) => {
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('bnch')
  await expect(page.getByTestId('exercise-option-barbell-bench-press')).toBeVisible()
})
```

- [ ] **Step 3: Run the end-to-end suite**

Run: `npm run test:e2e`
Expected: 3 tests pass.

If `exercise-option-barbell-high-bar-squat` is not found, check the actual slug in `src/data/exercises.json` and use the real one — do not change the slugify rule to suit the test.

- [ ] **Step 4: Run everything one final time**

```bash
npm test
npm run test:e2e
npm run build
```

Expected: all green.

- [ ] **Step 5: Commit**

```bash
git add -A
git commit -m "test: add end-to-end logging loop coverage"
```

- [ ] **Step 6: ⚠️ AUDIT GATE — dispatch a reviewer**

Dispatch a fresh reviewer agent with these boundaries:

> Read the whole of `src/`, `tests/`, and `e2e/`.
> Read-only — do not edit any file.
> Report only defects, each with a concrete reproduction:
> 1. Any place a component reads or writes IndexedDB directly instead of going through `src/db/repo.ts`.
> 2. Any place a raw colour, hex value, or pixel spacing appears in CSS instead of a token from `src/styles/tokens.css`.
> 3. Any hard delete — a `.delete()` call on a Dexie table — which would violate the soft-delete constraint.
> 4. Any code path where a set could be written with a field combination `isSetComplete` would reject, i.e. saved in an invalid shape.
> 5. Any place `updatedAt` is written without being refreshed to the current time.
> 6. Any assertion in the test suite that would still pass if the implementation were replaced with a hardcoded constant.
> Do not comment on naming, file organisation, or anything outside these six points.

**Verify every reported defect yourself before acting on it.** Point 6 in particular tends to produce false positives — check whether the test actually has other cases that pin the behaviour down.

---

## Definition of done

- [ ] `npm test` — all unit tests pass
- [ ] `npm run test:e2e` — all 3 flows pass
- [ ] `npm run build` — no TypeScript errors
- [ ] `src/data/exercises.json` contains exactly 118 exercises, 27 of them time-based
- [ ] A plank logs with a duration field and no weight/reps field
- [ ] A bench press logs with weight and reps and no duration field
- [ ] A finished workout survives a page reload
- [ ] All three audit gates passed, with each finding personally verified before acceptance
- [ ] Legacy Swift project sits in `legacy-ios/` with git history preserved

## Deliberately not in this plan

Carried into Plan 2 and beyond: last-session pre-fill, rest timer, PR detection, progression nudge, plate maths, warm-up generation, supersets, RPE, routines, calendar history, progress charts, Google Sheets sync, PWA install, deployment. Do not build them here — the point of Plan 1 is a proven foundation, not a preview.
