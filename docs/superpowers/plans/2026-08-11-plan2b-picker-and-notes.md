# Plan 2b — Coaching notes in the workout, and the exercise picker

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The coaching notes and rep targets you authored show up while you are actually doing the set, and finding an exercise stops meaning scrolling a flat list that hides half the catalog.

**Architecture:** Task 1 records which routine a workout came from and reads the note and rep target back through that link — no data duplication. Task 2 rebuilds the picker with the filters that need no new data. Task 3 hand-authors `equipment` across the catalog behind an audit gate and adds the equipment filter. Task 4 lets you align the cycle to your real training week.

**Tech stack:** unchanged. No new dependencies.

**Preceded by:** [`../PLAN2A-COMPLETE.md`](../PLAN2A-COMPLETE.md) — read its three user rulings first; they override plan text in three places.
**Spec:** [`../specs/2026-08-06-routines-and-picker-design.md`](../specs/2026-08-06-routines-and-picker-design.md) §5 is the picker design.
**Design contract (binding):** [`../specs/2026-08-05-design-contract.md`](../specs/2026-08-05-design-contract.md)

## Global Constraints

- Baseline that must not regress: **249 unit tests, 65 e2e tests, build clean.** Every existing testid keeps working.
- Weights always in kilograms. Soft deletes only. **All storage code confined to `src/db/`.**
- **Colour means load and nothing else.** Filter chips, buttons and chrome are monochrome chalk on iron. A muscle group is not a load; equipment is not a load. **Do not colour-code either.**
- Editable numbers are chalk; displayed numbers are load-tinted. A load tint applies only to a weight that could physically sit on a bar — never an aggregate or a count.
- Every visual value from `src/styles/tokens.css`. **Zero raw hex.** Every touch target ≥ 44 px. Visible keyboard focus. `prefers-reduced-motion` respected. No horizontal scroll at 320 px.
- **No invented content.** No coaching note, rep target, or equipment value you cannot justify from the source or from the movement itself.
- **Never bypass the engines.** All volume through `setVolumeKg`; all tinting through `loadTier`/`loadTierVar`/`WeightDisplay`.
- **Display `repTarget.text` verbatim. Never show a parsed value** (spec §2.1 is explicit).
- Guard `tracksFor` — it throws on an unknown exercise id and blanks the screen. Resolve through `exerciseById` first.
- Playwright: use `expect(locator).toHaveCount()` / `toHaveValue()` / `toBeDisabled()` / `toHaveText()`. **Never** `.count()`, `.inputValue()`, `.isEnabled()`, `.isDisabled()`, `.textContent()`, and **never `waitForTimeout`**. Assert a settled count before `.nth()`/`.first()`/`.last()`.
- **Mutation-verify every new test**: break the thing it guards, confirm the test fails, revert. Use backup copies, not `git checkout <file>`, when the tree is dirty.

## Audit gates

**Task 3 only.** It hand-authors 118+ `equipment` values where an error is invisible until it silently hides an exercise from a filter.

## File structure

| File | Responsibility |
|---|---|
| `src/types.ts` | `Workout.routineId`, `Equipment`, `EQUIPMENT`, `Exercise.equipment` |
| `src/db/repo.ts` | `routineId` on create; `recentExerciseIds()`; `equipment` untouched by storage |
| `src/engines/pickerFilter.ts` (new) | Pure filtering/grouping for the picker — testable without a DOM |
| `src/components/ExercisePicker.tsx` + css | The rebuilt picker |
| `src/screens/WorkoutScreen.tsx` + css | Rep target and note per exercise block |
| `src/data/equipment.ts` (new) | Hand-authored `equipment` per exercise id, merged like `customCatalog` |
| `src/screens/SettingsScreen.tsx` + css | Cycle start date control |

---

## Task 1: Rep targets and coaching notes in the workout

**Files:**
- Modify: `src/types.ts` (add `routineId` to `Workout`)
- Modify: `src/db/repo.ts` (`createWorkout`, `startWorkoutFromRoutine`, new `routineTargetsFor`)
- Modify: `src/screens/WorkoutScreen.tsx`, `src/screens/WorkoutScreen.module.css`
- Test: `tests/workoutTargets.test.ts` (new), `e2e/workout-notes.spec.ts` (new)

**Interfaces:**
- Consumes: `Workout`, `RoutineExercise`, `listRoutineExercises` (Plan 2a, repairs order on read), `exerciseById`.
- Produces: `Workout.routineId: string | null | undefined`; `routineTargetsFor(routineId: string | null | undefined): Promise<Map<string, { repTargetText: string; note: string }>>`.

**Why a link and not a copy.** `SetLog` has no field for a note, and copying the text onto every set row duplicates authored content in a second place — which the plan-2a audit specifically warned about for sync. Recording `routineId` on the workout also closes the gap the final review flagged: *there is currently no link from a `Workout` back to the `Routine` it came from*, which Plan 4's sync needs regardless.

**No schema version bump.** Dexie only needs a version bump when **indexes** change. `routineId` is an unindexed field, so `version(3)` is unnecessary — declaring it optional and normalising with `?? null` at read sites is correct and avoids introducing this project's first upgrade function for no benefit. Existing workout rows simply have `undefined`.

- [ ] **Step 1: Write the failing test for the link**

Note the real signatures — `startWorkoutFromRoutine` takes a **`Routine` object**, not an id, and `RoutineExerciseInput` requires `id: string | null` plus a parsed `repTarget: RepTarget` (build it with `parseRepTarget`, never by hand):

```ts
// tests/workoutTargets.test.ts
it('records which routine a workout was started from', async () => {
  const routineId = await saveRoutine(
    null,
    { name: 'Lower A', subtitle: null, kind: 'training', estimatedMinutes: 55 },
    [{ id: null, exerciseId: 'barbell-high-bar-squat', targetSets: 2,
       repTarget: parseRepTarget('6-8'), section: null, note: 'Depth over load.' }],
  )
  const routine = (await listRoutines()).find((r) => r.id === routineId)!
  const w = await startWorkoutFromRoutine(routine)
  expect(w.routineId).toBe(routineId)

  const free = await createWorkout('Free lift')
  expect(free.routineId ?? null).toBeNull()
})
```

- [ ] **Step 2: Run it and confirm it fails**

Run: `npx vitest run tests/workoutTargets.test.ts`
Expected: FAIL — `w.routineId` is `undefined`, not the routine id.

- [ ] **Step 3: Add the field and set it**

In `src/types.ts`, inside `Workout`:

```ts
  /** The routine this workout was started from, if any. Unindexed, so no
   *  schema version bump: existing rows are `undefined`, read as null. */
  routineId?: string | null
```

In `src/db/repo.ts`, `createWorkout` writes `routineId: null`; `startWorkoutFromRoutine` writes `routineId: routine.id` **inside its existing transaction** — do not add a second write.

- [ ] **Step 4: Run it and confirm it passes**

Run: `npx vitest run tests/workoutTargets.test.ts`
Expected: PASS.

- [ ] **Step 5: Write the failing test for the lookup**

```ts
it('maps exercise id to its authored rep target and note, verbatim', async () => {
  const routineId = await saveRoutine(
    null,
    { name: 'Lower A', subtitle: null, kind: 'training', estimatedMinutes: null },
    [{ id: null, exerciseId: 'eccentric-step-down', targetSets: 3,
       repTarget: parseRepTarget('12 each leg'), section: 'Knee Prehab',
       note: 'Stand on step, lower slowly 4 seconds on right leg only. Key for descent.' }],
  )
  const targets = await routineTargetsFor(routineId)
  expect(targets.get('eccentric-step-down')).toEqual({
    repTargetText: '12 each leg',
    note: 'Stand on step, lower slowly 4 seconds on right leg only. Key for descent.',
  })
})

it('returns an empty map for a free-lift workout', async () => {
  await expect(routineTargetsFor(null)).resolves.toEqual(new Map())
  await expect(routineTargetsFor(undefined)).resolves.toEqual(new Map())
})
```

- [ ] **Step 6: Run it and confirm it fails**

Run: `npx vitest run tests/workoutTargets.test.ts`
Expected: FAIL — `routineTargetsFor` is not exported.

- [ ] **Step 7: Implement `routineTargetsFor` in `src/db/repo.ts`**

```ts
/**
 * The authored rep target text and coaching note for each exercise in a
 * routine, keyed by exercise id. `repTargetText` is the verbatim authored
 * string — spec §2.1 forbids ever showing a parsed value to the user.
 *
 * A routine can list the same exercise twice; the first occurrence wins,
 * which matches the order the workout's set rows were created in.
 */
export async function routineTargetsFor(
  routineId: string | null | undefined,
): Promise<Map<string, { repTargetText: string; note: string }>> {
  const out = new Map<string, { repTargetText: string; note: string }>()
  if (!routineId) return out
  for (const ex of await listRoutineExercises(routineId)) {
    if (out.has(ex.exerciseId)) continue
    out.set(ex.exerciseId, { repTargetText: ex.repTarget.text, note: ex.note })
  }
  return out
}
```

- [ ] **Step 8: Run it and confirm it passes**

Run: `npx vitest run tests/workoutTargets.test.ts`
Expected: PASS.

- [ ] **Step 9: Render them in `WorkoutScreen`**

Load once per workout via the existing `useLiveQuery` pattern — **`routineTargetsFor` is read-only, so it is safe inside a querier** (contrast `getSettings`, which opens an `'rw'` transaction and blanks the app; see `src/db/repo.ts`'s warning on it).

Under each exercise's `<h2>`, when a target exists for that exercise id:
- the rep target as `{repTargetText}` in `--text-dim`, testid `exercise-rep-target`
- the note in `--text-dim` at `--text-s`, testid `exercise-note`, rendered only when non-empty

Both are **chalk, never tinted** — they are prescriptions, not loads. Show nothing at all for a free-lift workout or an exercise the routine does not list; absence, not a placeholder.

- [ ] **Step 10: Write the e2e proof**

```ts
// e2e/workout-notes.spec.ts
test('a workout started from a routine shows the authored rep target and note verbatim', async ({ page }) => {
  await page.goto('/')
  await page.getByTestId('start-routine').click()
  await expect(page.getByTestId('exercise-note')).toHaveCount(9)
  await expect(page.getByTestId('exercise-rep-target').first()).toHaveText('6-8')
  await expect(page.getByTestId('exercise-note').first())
    .toHaveText('Heavy. Full depth. 3 min rest.')
})

test('a per-side rep target renders as authored, not as a parsed number', async ({ page }) => {
  await page.goto('/')
  await page.getByTestId('start-routine').click()
  const targets = page.getByTestId('exercise-rep-target')
  await expect(targets).toHaveCount(9)
  await expect(targets.nth(4)).toHaveText('12 each leg')
  await expect(targets.nth(4)).not.toHaveText('12')
})

test('a free-lift workout shows no rep targets or notes', async ({ page }) => {
  await page.goto('/')
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()
  await expect(page.getByTestId('set-row')).toHaveCount(1)
  await expect(page.getByTestId('exercise-rep-target')).toHaveCount(0)
  await expect(page.getByTestId('exercise-note')).toHaveCount(0)
})
```

**Read the real first-slot values out of `src/data/defaultProgramme.ts` before writing the literals** — Lower A's first exercise is `Back Squat`, whose catalog name is `Barbell High-Bar Squat` (a Plan 2a alias). Do not guess the note text.

- [ ] **Step 11: Run everything**

Run: `npm test`, `npm run test:e2e`, `npm run build` — all in the foreground.
Expected: all green, 65 pre-existing e2e still passing unmodified.

- [ ] **Step 12: Commit**

```bash
git add src/types.ts src/db/repo.ts src/screens/WorkoutScreen.tsx src/screens/WorkoutScreen.module.css tests/workoutTargets.test.ts e2e/workout-notes.spec.ts
git commit -m "feat: show authored rep targets and coaching notes during a workout"
```

---

## Task 2: Rebuild the picker — search, muscle groups, recents, no cap

**Files:**
- Create: `src/engines/pickerFilter.ts`
- Modify: `src/components/ExercisePicker.tsx`, `src/components/ExercisePicker.module.css`
- Modify: `src/db/repo.ts` (add `recentExerciseIds`)
- Test: `tests/pickerFilter.test.ts` (new), `tests/recentExercises.test.ts` (new), `e2e/picker.spec.ts` (new)

**Interfaces:**
- Consumes: `searchExercises`, `ALL_EXERCISES`, `MUSCLE_GROUPS`, `heaviestWeightByExercise()` (Plan 2a — **reuse it, do not write a fourth heaviest-weight implementation**).
- Produces: `filterExercises(...)`, `groupByMuscleGroup(...)`, `recentExerciseIds(limit: number): Promise<string[]>`.

**Deliberately not here:** the equipment filter (Task 3 authors the data it needs) and exercise detail (spec §5: *"deliberately out of scope for this pass"* — tapping a row picks the exercise, as now).

**The bug this fixes:** `src/components/ExercisePicker.tsx` does `searchExercises(q).slice(0, 60)` — with 130 exercises that **silently hides 70 of them with no indication**, and spec §5 calls the cap out explicitly. Virtualisation is not needed at this size.

- [ ] **Step 1: Write the failing filter tests**

```ts
// tests/pickerFilter.test.ts
it('returns everything when no query and no group filter', () => {
  expect(filterExercises(ALL_EXERCISES, '', null)).toHaveLength(ALL_EXERCISES.length)
})

it('narrows by muscle group', () => {
  const legs = filterExercises(ALL_EXERCISES, '', 'legs')
  expect(legs.length).toBeGreaterThan(0)
  expect(legs.every((e) => e.muscleGroup === 'legs')).toBe(true)
  expect(legs.length).toBeLessThan(ALL_EXERCISES.length)
})

it('combines query and group as AND, not OR', () => {
  const res = filterExercises(ALL_EXERCISES, 'squat', 'legs')
  expect(res.length).toBeGreaterThan(0)
  expect(res.every((e) => e.muscleGroup === 'legs' && /squat/i.test(e.name))).toBe(true)
  expect(filterExercises(ALL_EXERCISES, 'squat', 'chest')).toHaveLength(0)
})

it('keeps the subsequence match so "bnch" still finds the bench press', () => {
  expect(filterExercises(ALL_EXERCISES, 'bnch', null).map((e) => e.id))
    .toContain('barbell-bench-press')
})

it('groups into the 7 contract groups, preserving order and dropping empties', () => {
  const grouped = groupByMuscleGroup(filterExercises(ALL_EXERCISES, '', 'chest'))
  expect(grouped.map((g) => g.group)).toEqual(['chest'])
  expect(grouped[0]!.exercises.length).toBeGreaterThan(0)
})
```

- [ ] **Step 2: Run and confirm failure**

Run: `npx vitest run tests/pickerFilter.test.ts`
Expected: FAIL — module not found.

- [ ] **Step 3: Implement `src/engines/pickerFilter.ts`**

```ts
import type { Exercise, MuscleGroup } from '../types'
import { MUSCLE_GROUPS } from '../types'
import { searchExercises } from '../lib/exercises'

/** Search AND group, both optional. Pure: no DOM, no storage. */
export function filterExercises(
  all: readonly Exercise[], query: string, group: MuscleGroup | null,
): Exercise[] {
  const q = query.trim()
  const base = q === '' ? [...all] : searchExercises(q)
  return group === null ? base : base.filter((e) => e.muscleGroup === group)
}

export interface MuscleGroupSection { group: MuscleGroup; exercises: Exercise[] }

/** Grouped in MUSCLE_GROUPS order — a stable reading order, not result order.
 *  Empty groups are dropped so the list has no bare headings. */
export function groupByMuscleGroup(list: readonly Exercise[]): MuscleGroupSection[] {
  return MUSCLE_GROUPS
    .map((group) => ({ group, exercises: list.filter((e) => e.muscleGroup === group) }))
    .filter((s) => s.exercises.length > 0)
}
```

- [ ] **Step 4: Run and confirm pass**

Run: `npx vitest run tests/pickerFilter.test.ts`
Expected: PASS.

- [ ] **Step 5: Write the failing recents test**

`addCompleted`, `addIncomplete` and `addSoftDeleted` below are **local helpers you write in this file** — there is no shared fixture module. Follow the raw-row pattern already used in `tests/routineRepo.test.ts` (`dbRef.sets.add({...})` with explicit system columns), so a set's `completedAt` can be set to a fixed number rather than `Date.now()`. `Date.now()` in a test makes ordering assertions racy.

```ts
// tests/recentExercises.test.ts
it('returns distinct exercise ids, most recently completed first, capped', async () => {
  const w = await createWorkout('W')
  await addCompleted(w.id, 'barbell-bench-press', 100, 1000)
  await addCompleted(w.id, 'barbell-deadlift', 140, 2000)
  await addCompleted(w.id, 'barbell-bench-press', 105, 3000) // same exercise, later
  expect(await recentExerciseIds(8)).toEqual(['barbell-bench-press', 'barbell-deadlift'])
})

it('ignores incomplete and soft-deleted sets, and respects the cap', async () => {
  const w = await createWorkout('W')
  await addIncomplete(w.id, 'dips')
  await addSoftDeleted(w.id, 'pull-ups')
  expect(await recentExerciseIds(8)).toEqual([])
})

it('returns an empty list with no history, so the section can be hidden', async () => {
  expect(await recentExerciseIds(8)).toEqual([])
})
```

- [ ] **Step 6: Run and confirm failure**

Run: `npx vitest run tests/recentExercises.test.ts`
Expected: FAIL — `recentExerciseIds` is not exported.

- [ ] **Step 7: Implement `recentExerciseIds` in `src/db/repo.ts`**

```ts
/**
 * The most recently *completed* exercise ids, newest first, de-duplicated.
 * Warm-ups count here — this answers "what have you touched lately", not
 * "how heavy", so the warm-up exclusion that applies to weight maps
 * (heaviestWeightByExercise) is deliberately not applied.
 */
export async function recentExerciseIds(limit: number): Promise<string[]> {
  const rows = (await db.sets.toArray())
    .filter((s) => !s.deleted && s.completed && s.completedAt !== null)
    .sort((a, b) => (b.completedAt ?? 0) - (a.completedAt ?? 0))
  const out: string[] = []
  for (const s of rows) {
    if (!out.includes(s.exerciseId)) out.push(s.exerciseId)
    if (out.length === limit) break
  }
  return out
}
```

- [ ] **Step 8: Run and confirm pass**

Run: `npx vitest run tests/recentExercises.test.ts`
Expected: PASS.

- [ ] **Step 9: Rebuild `ExercisePicker`**

Above the list, two stacked controls:
1. The existing search input, unchanged (keep `exercise-search` and its `autoFocus`).
2. A horizontal row of **7 muscle-group chips**, testid `muscle-chip-<group>`, plus an "All" chip `muscle-chip-all`. **Monochrome** — a selected chip is chalk-on-iron inverted, exactly like `RoutineEditScreen`'s Kind segmented control. **Not colour-coded**: a muscle group is not a load. Each chip ≥ 44 px. If the row scrolls horizontally it must be `overflow-x: auto` **on the chip row only** — the page body must never scroll sideways at 320 px.

Then the list:
- **Recent** — up to 8 from `recentExerciseIds(8)`, heading `Recent`, **hidden entirely when empty** (no empty state). Testid `picker-recent`.
- **All** — `groupByMuscleGroup(filterExercises(...))`, one heading per group, **no cap**.

Each row keeps testid `exercise-option-<id>` and shows the name, the muscle group in `--text-faint`, and — where `heaviestWeightByExercise()` has an entry — the user's best set as a `WeightDisplay`. **That `WeightDisplay` is the one place a load tint belongs in this component** (spec §5).

If the container has `overflow: hidden`, focusable children need `outline-offset: -2px` — the global ring draws 2 px outside the border box and is otherwise clipped. `src/components/Row.module.css` documents this.

- [ ] **Step 10: Write the e2e proof**

```ts
// e2e/picker.spec.ts
test('shows the whole catalog with no 60-item cap', async ({ page }) => {
  await page.goto('/')
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await expect(page.getByTestId('muscle-chip-all')).toBeVisible()
  await expect(page.locator('[data-testid^="exercise-option-"]')).toHaveCount(130)
})

test('a muscle chip narrows the list and only that chip reads selected', async ({ page }) => {
  await page.goto('/')
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('muscle-chip-legs').click()
  const options = page.locator('[data-testid^="exercise-option-"]')
  await expect(options).not.toHaveCount(130)
  await expect(options.first()).toBeVisible()
  await expect(page.getByTestId('muscle-chip-legs')).toHaveAttribute('aria-pressed', 'true')
  await expect(page.getByTestId('muscle-chip-chest')).toHaveAttribute('aria-pressed', 'false')
})

test('Recent is hidden with no history and appears after a logged set', async ({ page }) => {
  await page.goto('/')
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await expect(page.getByTestId('picker-recent')).toHaveCount(0)
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()
  const row = page.getByTestId('set-row').first()
  await expect(page.getByTestId('set-row')).toHaveCount(1)
  await row.getByTestId('set-weight').fill('100')
  await row.getByTestId('set-reps').fill('5')
  await row.getByTestId('complete-set').click()
  await expect(row.getByTestId('complete-set')).toBeDisabled()
  await page.getByTestId('add-exercise').click()
  await expect(page.getByTestId('picker-recent')).toBeVisible()
  await expect(page.getByTestId('picker-recent')
    .locator('[data-testid="exercise-option-barbell-bench-press"]')).toHaveCount(1)
})

test('no horizontal page scroll at 320px with the chip row present', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 568 })
  await page.goto('/')
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await expect(page.getByTestId('muscle-chip-all')).toBeVisible()
  const overflows = await page.evaluate(() =>
    document.documentElement.scrollWidth > document.documentElement.clientWidth)
  expect(overflows).toBe(false)
})
```

The `130` literal is deliberate, not derived from `ALL_EXERCISES.length` — deriving it from the array under test cannot catch the catalog itself shrinking. Update it in Task 3 if the count changes.

- [ ] **Step 11: Run everything and mutation-verify**

Run `npm test`, `npm run test:e2e`, `npm run build`. Then confirm the cap test fails if you reinstate `.slice(0, 60)`, and that the chip test fails if the filter is made an OR. Revert both.

- [ ] **Step 12: Commit**

```bash
git add src/engines/pickerFilter.ts src/components/ExercisePicker.tsx src/components/ExercisePicker.module.css src/db/repo.ts tests/pickerFilter.test.ts tests/recentExercises.test.ts e2e/picker.spec.ts
git commit -m "feat: rebuild the exercise picker with muscle filters, recents and no cap"
```

---

## Task 3: Author `equipment` and add the equipment filter  ⚠️ AUDIT GATE

**Files:**
- Create: `src/data/equipment.ts`, `tests/equipment.test.ts`
- Modify: `src/types.ts`, `src/lib/exercises.ts`, `src/engines/pickerFilter.ts`, `src/components/ExercisePicker.tsx` + css, `tests/pickerFilter.test.ts`, `e2e/picker.spec.ts`

**Interfaces:**
- Consumes: `ALL_EXERCISES` (130 entries after Plan 2a).
- Produces: `Equipment`, `EQUIPMENT`, `Exercise.equipment: Equipment`, and `filterExercises(all, query, group, equipment)`.

**A decision the spec cannot express — resolve it before authoring.** Spec §5 lists six values: `barbell, dumbbell, machine, cable, bodyweight, kettlebell`. But the user's own programme includes three **band** movements — `Terminal Knee Extension` ("Band behind knee"), `Clamshells with Band`, `Lateral Band Walk` — and band is not in that list. Forcing them to `bodyweight` is wrong (they need a band) and forcing them to `machine` is absurd. **Add `band` as a seventh value** and record the deviation from §5 in the report. If you disagree, escalate rather than mis-file three exercises the user actually does.

**Do not edit `src/data/exercises.json`** — it is generated by `scripts/extract-exercises.mjs`, and regenerating would destroy hand-authored edits. Author `equipment` in a separate module merged in `src/lib/exercises.ts`, exactly as `src/data/customCatalog.ts` does for the 12 additions and the two `tracks` overrides.

- [ ] **Step 1: Write the failing coverage test**

```ts
// tests/equipment.test.ts
it('assigns exactly one valid equipment value to every catalog exercise', () => {
  const missing = ALL_EXERCISES.filter((e) => !EQUIPMENT.includes(e.equipment))
  expect(missing.map((e) => e.id)).toEqual([])
  expect(ALL_EXERCISES).toHaveLength(130)
})

it('has no equipment entry for an id that is not in the catalog', () => {
  const ids = new Set(ALL_EXERCISES.map((e) => e.id))
  expect(Object.keys(EQUIPMENT_BY_ID).filter((id) => !ids.has(id))).toEqual([])
})

it('files the programme band movements as band, not bodyweight', () => {
  for (const id of ['terminal-knee-extension', 'clamshells-with-band', 'lateral-band-walk']) {
    expect(EQUIPMENT_BY_ID[id]).toBe('band')
  }
})

it('agrees with the name where the name states the implement', () => {
  for (const e of ALL_EXERCISES) {
    if (/^barbell\b/i.test(e.name)) expect(e.equipment).toBe('barbell')
    if (/^cable\b/i.test(e.name)) expect(e.equipment).toBe('cable')
    if (/^machine\b/i.test(e.name)) expect(e.equipment).toBe('machine')
    if (/^dumbbell\b/i.test(e.name)) expect(e.equipment).toBe('dumbbell')
  }
})
```

That last test is the cheap guard that catches most transcription slips mechanically, leaving the audit gate to judge only the genuinely ambiguous entries.

- [ ] **Step 2: Run and confirm failure**

Run: `npx vitest run tests/equipment.test.ts`
Expected: FAIL — module not found.

- [ ] **Step 3: Add the type**

In `src/types.ts`:

```ts
export type Equipment =
  | 'barbell' | 'dumbbell' | 'machine' | 'cable' | 'bodyweight' | 'kettlebell' | 'band'

export const EQUIPMENT: readonly Equipment[] =
  ['barbell', 'dumbbell', 'machine', 'cable', 'bodyweight', 'kettlebell', 'band'] as const
```

and `equipment: Equipment` on `Exercise`.

- [ ] **Step 4: Author `src/data/equipment.ts`**

A single `EQUIPMENT_BY_ID: Record<string, Equipment>` covering **every** id in `ALL_EXERCISES`. Work from `src/data/exercises.json` and `src/data/customCatalog.ts`. Rules:
- The name usually states it (`Barbell Deadlift`, `Cable Face Pulls`, `Machine Leg Press`).
- `legacy-ios/WorkoutModels.swift`'s `ExerciseVisualMetadata` carries a `systemImage` per exercise — `"dumbbell"` is real evidence. Use it where the name is silent, and **cite the line** in a comment for any entry you decide that way.
- An unloaded movement is `bodyweight` (`Forearm Plank`, `Dips`, `Pull-Ups`).
- **Do not invent.** If an entry is genuinely ambiguous, pick the most likely, add a `//` comment saying why, and list it in your report for the gate.

- [ ] **Step 5: Merge it in `src/lib/exercises.ts`**

Attach `equipment` while building `ALL_EXERCISES`, alongside the existing `TRACKS_OVERRIDES` merge. Throw at import if any catalog id has no entry — a silent `undefined` would make an exercise invisible to every equipment filter.

- [ ] **Step 6: Run and confirm pass**

Run: `npx vitest run tests/equipment.test.ts` then `npm test`.
Expected: PASS, and the 249 pre-existing tests still green.

- [ ] **Step 7: Extend the filter**

Add a fourth parameter to `filterExercises(all, query, group, equipment)`, `Equipment | null`, ANDed with the others. Add the mirror tests to `tests/pickerFilter.test.ts`, including one asserting the three-way AND (query + group + equipment) and one asserting an impossible combination returns `[]`.

- [ ] **Step 8: Add the chip row**

A second monochrome chip row, testid `equipment-chip-<value>` plus `equipment-chip-all`, styled identically to the muscle row. **Not colour-coded.** Update the 320 px test to assert no horizontal page scroll with **both** rows present, and add an e2e test that combining a muscle chip and an equipment chip narrows further than either alone.

- [ ] **Step 9: Run everything**

Run `npm test`, `npm run test:e2e`, `npm run build` in the foreground. Mutation-verify the new filter tests.

- [ ] **Step 10: Commit**

```bash
git add src/types.ts src/data/equipment.ts src/lib/exercises.ts src/engines/pickerFilter.ts src/components/ExercisePicker.tsx src/components/ExercisePicker.module.css tests/equipment.test.ts tests/pickerFilter.test.ts e2e/picker.spec.ts
git commit -m "feat: author equipment across the catalog and filter the picker by it"
```

**Audit gate:** a reviewer checks every `equipment` value against the movement, and every `band`/`bodyweight` call in particular. Verify its findings against the actual entries before accepting — a reviewer's opinion on a borderline implement is an opinion.

---

## Task 4: Let the cycle be anchored

**Files:**
- Modify: `src/screens/SettingsScreen.tsx`, `src/screens/SettingsScreen.module.css`
- Test: `tests/cycleAnchor.test.ts` (new), `e2e/cycle-anchor.spec.ts` (new)

**Interfaces:**
- Consumes: `getSettings`, `patchSettings`, `todaysRoutine`, `todayLocal` (all Plan 2a).
- Produces: no new exports.

**The gap.** `seedIfEmpty` sets `cycleStartDate` to whatever day the app was first opened, and **nothing can change it afterwards** — Settings has no control, and the seeder will not re-run. So if the app was first opened on a day that is not Lower A day, the rotation is permanently misaligned. Recorded in `PLAN2A-COMPLETE.md` follow-up 2.

- [ ] **Step 1: Write the failing test**

```ts
// tests/cycleAnchor.test.ts
it('re-anchoring the cycle changes which routine today resolves to', async () => {
  await seedIfEmpty()
  const routines = await listRoutines()
  await patchSettings({ cycleStartDate: '2026-01-01' })
  const a = todaysRoutine(routines, '2026-01-01', '2026-01-03')
  expect(a?.cycleDay).toBe(3)
  await patchSettings({ cycleStartDate: '2026-01-03' })
  const b = todaysRoutine(routines, '2026-01-03', '2026-01-03')
  expect(b?.cycleDay).toBe(1)
})

it('stores the anchor as a local YYYY-MM-DD string, never a Date or epoch ms', async () => {
  await patchSettings({ cycleStartDate: '2026-03-29' })
  const s = await getSettings()
  expect(s.cycleStartDate).toBe('2026-03-29')
  expect(typeof s.cycleStartDate).toBe('string')
})
```

- [ ] **Step 2: Run and confirm it passes for the engine but the UI is absent**

Run: `npx vitest run tests/cycleAnchor.test.ts`
Expected: PASS — the engine and storage already support this. The gap is purely UI, which the e2e step covers.

- [ ] **Step 3: Add the control to Settings**

Replace the read-only cycle row with a `<input type="date">`, testid `cycle-start-date`, labelled "Cycle start date", writing through `patchSettings({ cycleStartDate })` on change. Below it, show which routine that makes today, testid `cycle-today-name`, so the effect is visible without leaving the screen.

- **Chalk, not tinted** — it is an editable value.
- Touch target ≥ 44 px; visible keyboard focus.
- **`catch` the write and show honest copy on failure**, matching this screen's existing delete-error pattern. A silent unhandled rejection is the failure mode this codebase has shipped twice.
- Never `toISOString()` — that is UTC and shifts the day in UTC+1/+2. A native date input already gives `YYYY-MM-DD`.

- [ ] **Step 4: Write the e2e proof**

```ts
// e2e/cycle-anchor.spec.ts
test('changing the cycle start date changes what Today says to train', async ({ page }) => {
  await page.goto('/')
  await expect(page.getByTestId('todays-routine')).toContainText('Lower A')
  await page.getByTestId('tab-settings').click()
  const today = new Date()
  const iso = `${today.getFullYear()}-${String(today.getMonth() + 1).padStart(2, '0')}-${String(today.getDate()).padStart(2, '0')}`
  const shifted = new Date(today.getTime() - 86_400_000)
  const shiftedIso = `${shifted.getFullYear()}-${String(shifted.getMonth() + 1).padStart(2, '0')}-${String(shifted.getDate()).padStart(2, '0')}`
  await page.getByTestId('cycle-start-date').fill(shiftedIso)
  await expect(page.getByTestId('cycle-today-name')).toContainText('Upper A')
  await page.getByTestId('tab-today').click()
  await expect(page.getByTestId('todays-routine')).toContainText('Upper A')
  await expect(page.getByTestId('start-routine')).toHaveText('Start Upper A')
})

test('the anchor survives a reload', async ({ page }) => {
  await page.goto('/')
  await page.getByTestId('tab-settings').click()
  await page.getByTestId('cycle-start-date').fill('2026-01-02')
  await expect(page.getByTestId('cycle-today-name')).not.toHaveText('')
  await page.reload()
  await page.getByTestId('tab-settings').click()
  await expect(page.getByTestId('cycle-start-date')).toHaveValue('2026-01-02')
})
```

Compute the dates rather than hardcoding, so the test does not rot. Yesterday-as-anchor means day 1 was yesterday, so today is cycleDay 2 — `Upper A`.

- [ ] **Step 5: Run everything and mutation-verify**

Run `npm test`, `npm run test:e2e`, `npm run build`. Confirm the first e2e test fails if the change handler does not persist.

- [ ] **Step 6: Commit**

```bash
git add src/screens/SettingsScreen.tsx src/screens/SettingsScreen.module.css tests/cycleAnchor.test.ts e2e/cycle-anchor.spec.ts
git commit -m "feat: let the training cycle be re-anchored from Settings"
```

---

## Definition of done

- [ ] A workout started from a routine shows every authored rep target and coaching note, verbatim, and a per-side target renders as authored rather than as a parsed number
- [ ] A free-lift workout shows neither — an honest absence
- [ ] `Workout.routineId` records the originating routine (also unblocks Plan 4 sync)
- [ ] The picker shows all 130 exercises with **no cap**, grouped by muscle group
- [ ] Muscle-group and equipment chips filter, combine as AND, and are monochrome
- [ ] Recent shows up to 8 genuinely recent exercises and is hidden when there is none
- [ ] Every catalog exercise has exactly one valid `equipment` value; the three band movements are `band`
- [ ] The cycle can be re-anchored from Settings and the change is visible on Today
- [ ] `npm test` ≥ 270, `npm run test:e2e` ≥ 75, build clean (from 249 / 65; these floors are what this plan's four tasks actually add, not an aspiration)
- [ ] All 65 pre-existing e2e tests pass **unmodified**
- [ ] The Task 3 audit gate passed, findings personally verified

## Deliberately not in this plan

Exercise detail screens (spec §5). Rest timer, last-session pre-fill, PR detection, progression nudge, plate calculator, warm-up generation, supersets, RPE — all Plan 2c. Progress charts and History navigation — Plan 3. Hosting, PWA install and Sheets sync — Plan 4. The `--success`-on-a-completed-set contract question needs a spec clarification first (`PLAN2A-COMPLETE.md` follow-up 5). iOS Safari testing needs a real device (follow-up 4).
