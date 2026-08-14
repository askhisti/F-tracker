# Plan 2c — The in-set loop

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Logging a set stops being data entry. The weights you used last time are already in the boxes, the rest timer starts itself, a personal record announces itself, and the app tells you which plates to put on the bar.

**Architecture:** Task 1 gives Settings the real values the rest of the plan needs (bar weight, plates, default rest) and closes the iOS zoom risk while in those files. Tasks 2-5 are each a pure engine in `src/engines/` plus its UI, in the order they touch a set: pre-fill before, timer after, PR on completion, plate maths alongside.

**Tech stack:** unchanged. No new dependencies.

**Preceded by:** [`../PLAN2B-COMPLETE.md`](../PLAN2B-COMPLETE.md) and [`../PLAN2A-COMPLETE.md`](../PLAN2A-COMPLETE.md) — **read both**; three user rulings there override plan text.
**Spec:** [`../specs/2026-08-04-web-app-migration-design.md`](../specs/2026-08-04-web-app-migration-design.md) §5.1-5.2 are binding for these engines; §8.1 governs the timer.
**Design contract (binding):** [`../specs/2026-08-05-design-contract.md`](../specs/2026-08-05-design-contract.md)

## Scope: this is half of the roadmap's "Plan 2c"

The roadmap listed eight features. That spans a Settings expansion, two new hand-authored fields across 130 exercises, five engines, and a schema change for supersets — too much for one plan, and the back half depends on data the front half does not need.

**This plan (2c):** settings values, last-session pre-fill, rest timer, PR detection, plate maths.
**Plan 2d, next:** `defaultIncrement` and `isUnilateral` authored across the catalog (audit gate), progression nudge, warm-up generation, supersets, RPE. The progression nudge in particular *cannot* be built before `defaultIncrement` exists — spec §5.2 requires rounding to an achievable plate loading using a per-exercise increment.

## Global Constraints

- Baseline that must not regress: **273 unit tests, 76 e2e tests, build clean.** Every existing testid keeps working.
- Weights always in kilograms. Soft deletes only. **All storage code confined to `src/db/`.**
- **Every engine in `src/engines/` is a pure function with no I/O** — no Dexie import, no `new Date()` for "now" inside it. Time and settings are parameters. That is what makes them testable, and spec §5.2 is explicit about it.
- **Colour means load and nothing else.** The timer, the plate list and the PR treatment are monochrome chalk on iron unless the thing being coloured *is* a weight. A load tint applies only to a weight that could physically sit on a bar — never an aggregate, a count, or a duration.
- Editable numbers are chalk; displayed numbers are load-tinted. **Never bypass the engines** — all volume through `setVolumeKg`, all tinting through `loadTier`/`loadTierVar`/`WeightDisplay`.
- **Warm-ups and uncompleted sets are excluded from every PR and volume calculation** (spec §5.2). `src/engines/volume.ts` already encodes that filter — reuse it, do not write a fourth.
- Every visual value from `src/styles/tokens.css`. **Zero raw hex.** Every touch target ≥ 44 px. Visible keyboard focus. `prefers-reduced-motion` respected. No horizontal page scroll at 320 px.
- **Any focusable text input is ≥ 16 px** — iOS Safari zooms anything smaller on focus and never zooms back. See Task 1.
- Playwright: `expect(locator).toHaveCount()` / `toHaveValue()` / `toBeDisabled()` / `toHaveText()`. **Never** `.count()`, `.inputValue()`, `.isEnabled()`, `.isDisabled()`, `.textContent()`; **never `waitForTimeout`**. Settled count before `.nth()`/`.first()`/`.last()`.
- **Mutation-verify every new test**: break the thing it guards, confirm it fails, revert — using backup copies, not `git checkout <file>`.
- **For every test this plan writes, the implementer must be able to name the line of production code whose removal makes it fail.** If it cannot, the test is inert. This plan's predecessor shipped exactly such a test to its final review.

## Audit gates

**None.** No hand-authored per-exercise data in this plan — that is Plan 2d's `defaultIncrement`/`isUnilateral` work.

## File structure

| File | Responsibility |
|---|---|
| `src/types.ts` | `AppSettings` gains `barWeightKg`, `availablePlates`, `defaultRestSeconds` |
| `src/db/repo.ts` | settings accessors extended; `lastSessionFor(exerciseId)` |
| `src/engines/plates.ts` (new) | plate decomposition — pure |
| `src/engines/pr.ts` (new) | PR detection dispatching on `tracks` — pure |
| `src/hooks/useRestTimer.ts` (new) | the timer's state; the only place `Date.now()` is read |
| `src/screens/SettingsScreen.tsx` + css | editable bar weight, plates, default rest |
| `src/screens/WorkoutScreen.tsx` + css | pre-fill, "last time" reference, timer, PR treatment, plate readout |

---

## Task 1: Settings that hold real values, and the iOS zoom fix

**Files:**
- Modify: `src/types.ts`, `src/db/repo.ts`, `src/screens/SettingsScreen.tsx`, `src/screens/SettingsScreen.module.css`
- Modify: `src/components/ExercisePicker.module.css`, `src/screens/RoutineEditScreen.module.css` (16 px inputs)
- Test: `tests/settingsValues.test.ts` (new), `e2e/settings-values.spec.ts` (new)

**Interfaces:**
- Consumes: `getSettings`, `getSettingsSnapshot`, `patchSettings`, `SETTINGS_ID`.
- Produces: `AppSettings.barWeightKg: number`, `.availablePlates: number[]`, `.defaultRestSeconds: number`.

**Why first.** Tasks 3 and 5 cannot be built against hardcoded values: the plate engine needs the real bar weight and plate inventory, and the timer needs a default. Settings currently renders `Bar weight 20 kg` as a **read-only row** with the hint "these are hardcoded defaults".

**No Dexie version bump.** These are unindexed fields on the existing singleton, so `.stores()` does not change — the same reasoning verified for `Workout.routineId` in Plan 2b. Existing rows lack the fields, so **every read must default them**; do that in one place.

- [ ] **Step 1: Write the failing test**

```ts
// tests/settingsValues.test.ts
it('defaults the new fields for a settings row written before they existed', async () => {
  await dbRef.settings.put({ id: SETTINGS_ID, seededAt: null, cycleStartDate: null,
    updatedAt: Date.now(), deleted: false } as AppSettings)
  const s = await getSettings()
  expect(s.barWeightKg).toBe(20)
  expect(s.availablePlates).toEqual([25, 20, 15, 10, 5, 2.5, 1.25])
  expect(s.defaultRestSeconds).toBe(120)
})

it('round-trips edited values', async () => {
  await patchSettings({ barWeightKg: 15, availablePlates: [20, 10, 5], defaultRestSeconds: 90 })
  const s = await getSettings()
  expect(s.barWeightKg).toBe(15)
  expect(s.availablePlates).toEqual([20, 10, 5])
  expect(s.defaultRestSeconds).toBe(90)
})

it('rejects a negative or zero bar weight rather than storing it', async () => {
  await expect(patchSettings({ barWeightKg: 0 })).rejects.toThrow()
  await expect(patchSettings({ barWeightKg: -5 })).rejects.toThrow()
})
```

- [ ] **Step 2: Run it, confirm it fails**

Run: `npx vitest run tests/settingsValues.test.ts`
Expected: FAIL — the fields do not exist.

- [ ] **Step 3: Add the fields and the defaults**

In `src/types.ts`, on `AppSettings`:

```ts
  barWeightKg: number            // the bar the user actually owns; plate maths subtracts it
  availablePlates: number[]      // kg per plate, descending; what they can actually load
  defaultRestSeconds: number     // rest timer default when a routine gives no override
```

Defaults `20`, `[25, 20, 15, 10, 5, 2.5, 1.25]`, `120`, applied **inside `getSettings`/`getSettingsSnapshot`** so no caller repeats them. Validate in `patchSettings`: `barWeightKg > 0`, `defaultRestSeconds > 0`, `availablePlates` non-empty with every entry `> 0`; throw otherwise. **Storage is the right place for this** — a stored zero would make the plate engine divide the whole target across plates and produce nonsense.

- [ ] **Step 4: Run it, confirm it passes**

Run: `npx vitest run tests/settingsValues.test.ts` → PASS.

- [ ] **Step 5: Make the Settings rows editable**

Replace the read-only `Bar weight` row with a number input (testid `bar-weight`), add `default-rest` (seconds) and `available-plates` (a comma-separated text field, parsed and re-sorted descending on blur — a chip editor is Plan 3 polish). Keep `Units` and `Version` read-only and keep their hint truthful by moving it to describe only those.

- **Chalk, not tinted** — these are editable numbers.
- **`catch` every write and surface an honest message**, matching this screen's delete-error pattern. Silent unhandled rejections have shipped twice in this project.
- Reuse the `cycle-start-date` card's structure — it already solves the layout, the 44 px target and the 16 px font.

- [ ] **Step 6: Close the iOS zoom risk across the app**

`PLAN2B-COMPLETE.md` follow-up 1: **three inputs are still 15 px** (`--text-m`), and iOS Safari zooms any focused input below 16 px and never zooms back — on the search field tapped every time an exercise is added, and on the routine name and notes fields.

Add a token to `src/styles/tokens.css`:

```css
  --text-input: 1rem;   /* 16px floor — iOS Safari zooms any smaller focused input and never returns */
```

Apply it to `.search` in `ExercisePicker.module.css`, `.input` and `.textarea` in `RoutineEditScreen.module.css`, and any input you add. Then add a **unit** test that greps every `src/**/*.module.css` for a rule that sets `font-size` on a selector containing `input`/`textarea`/`.search` and asserts none resolves below 16 px — mirroring `tests/designContract.test.ts`'s existing scans, so the next input cannot reintroduce it. Assert the scanned file list is non-empty.

- [ ] **Step 7: e2e**

Assert bar weight, default rest and plates round-trip across a reload, and that an invalid bar weight shows the error copy and does not persist.

- [ ] **Step 8: Verify and commit**

`npm test`, `npm run test:e2e`, `npm run build`, foreground and sequential.

```bash
git commit -m "feat: editable bar weight, plates and rest default; 16px input floor"
```

---

## Task 2: Last-session pre-fill and the "last time" reference

**Files:**
- Modify: `src/db/repo.ts` (`lastSessionFor`), `src/screens/WorkoutScreen.tsx` + css
- Test: `tests/lastSession.test.ts` (new), `e2e/prefill.spec.ts` (new)

**Interfaces:**
- Produces: `lastSessionFor(exerciseId: string, excludeWorkoutId: string): Promise<SetLog[]>` — the completed working sets of the most recent *other* workout containing that exercise, in `setIndex` order.

**Spec §5.1:** *"When an exercise is opened during a workout, the app looks up the most recent completed session containing that exercise and pre-fills each set row with that session's weight and reps. Each row also displays the previous values in muted type — the 'last time' reference."*

**Two rules that are easy to get wrong:**
- **Exclude the current workout**, or the second set of today pre-fills from the first set of today and the reference becomes circular.
- **Working sets only, completed only.** Warm-ups must not pre-fill a working set.

- [ ] **Step 1: Write the failing tests**

`addCompleted(workoutId, exerciseId, weight, reps, completedAt)` below is a **local helper you write in this file** — there is no shared fixture module. Follow the raw-row pattern in `tests/routineRepo.test.ts` (`dbRef.sets.add({...})` with explicit system columns) so `completedAt` is a **fixed** number; `Date.now()` makes ordering assertions racy.

```ts
it('returns the most recent other workout\'s completed working sets, in order', async () => {
  const older = await createWorkout('older');  await addCompleted(older.id, 'barbell-bench-press', 90, 5, 1000)
  await finishWorkout(older.id)
  const recent = await createWorkout('recent'); await addCompleted(recent.id, 'barbell-bench-press', 100, 5, 2000)
  await addCompleted(recent.id, 'barbell-bench-press', 100, 4, 2100)
  await finishWorkout(recent.id)
  const current = await createWorkout('current')
  const sets = await lastSessionFor('barbell-bench-press', current.id)
  expect(sets.map((s) => [s.weight, s.reps])).toEqual([[100, 5], [100, 4]])
})

it('never returns sets from the current workout', async () => {
  const w = await createWorkout('w'); await addCompleted(w.id, 'dips', null, 8, 1000)
  expect(await lastSessionFor('dips', w.id)).toEqual([])
})

it('ignores warm-ups, incomplete and soft-deleted sets', async () => { /* … */ })
it('returns an empty array with no history, so the caller shows nothing', async () => {
  expect(await lastSessionFor('barbell-bench-press', 'nope')).toEqual([])
})
```

- [ ] **Step 2: Run, confirm failure.** `npx vitest run tests/lastSession.test.ts`
- [ ] **Step 3: Implement `lastSessionFor`** in `src/db/repo.ts`. Group that exercise's completed, non-deleted, non-warm-up sets by `workoutId`, drop the current one, pick the group whose max `completedAt` is highest, and return it sorted by `setIndex`.
- [ ] **Step 4: Run, confirm pass.**
- [ ] **Step 5: Pre-fill the rows.** When an exercise is added to a workout, seed each new set row's `weight` and `reps` from the matching index of `lastSessionFor` where one exists. **Leave the set uncompleted** — pre-fill is a starting point, not a claim that it happened. Show the previous values beneath each row in `--text-dim` (testid `last-time`), e.g. `Last time 100 kg × 5`. Show nothing where there is no history — absence, not a placeholder.
- [ ] **Step 6: e2e.** Log a bench session, finish, start another, add bench, and assert the inputs carry the previous values and `last-time` renders them. Then assert a first-ever exercise pre-fills nothing and shows no `last-time`.
- [ ] **Step 7: Verify and commit.**

---

## Task 3: The rest timer

**Files:**
- Create: `src/hooks/useRestTimer.ts`, `src/components/RestTimer.tsx` + css
- Modify: `src/screens/WorkoutScreen.tsx`
- Test: `tests/restTimer.test.ts` (new), `e2e/rest-timer.spec.ts` (new)

**Spec §5.1 step 2:** the timer starts **automatically** when a set is completed, using the routine override or the default. **Spec §8.1 is binding and limiting:** iOS has no locally scheduled notification, and a background alert would need a real push server the Apps Script backend cannot be. **So the timer is foreground-only, and the UI must not imply otherwise.** Do not add a Notification API call, and do not promise a buzz.

**Design consequence:** because it cannot alert in the background, the timer must be *readable at a glance* — large, tabular, and it must keep counting correctly across a tab switch. Derive the display from a start timestamp and wall-clock now, **never** from an accumulating `setInterval` counter, which drifts and stops when the tab is backgrounded.

- [ ] **Step 1: Write the failing test** for a pure `restRemaining(startedAt, durationSeconds, now)` returning seconds remaining, clamped at 0, plus `restLabel(seconds)` formatting `m:ss`.

```ts
expect(restRemaining(10_000, 120, 10_000)).toBe(120)
expect(restRemaining(10_000, 120, 70_000)).toBe(60)
expect(restRemaining(10_000, 120, 200_000)).toBe(0)      // clamped, never negative
expect(restRemaining(10_000, 120, 130_000 + 86_400_000)).toBe(0)  // a tab left open overnight
expect(restLabel(90)).toBe('1:30'); expect(restLabel(5)).toBe('0:05'); expect(restLabel(0)).toBe('0:00')
```

- [ ] **Step 2: Run, confirm failure.**
- [ ] **Step 3: Implement the pure functions**, then `useRestTimer` around them — the hook is the **only** place `Date.now()` is read, via an interval that merely re-renders. Completing a set starts it; starting a new one restarts it; it clears on finish.
- [ ] **Step 4: Run, confirm pass.**
- [ ] **Step 5: The UI.** A compact bar above the set rows, testid `rest-timer`, showing `restLabel`. **Monochrome** — a duration is not a load, so it is never tinted, and it must not use `--danger`/`--success` (those alias load colours; see `PLAN2B-COMPLETE.md` follow-up 5). At zero it reads `Rest done` and stays visible until the next set starts. Respect `prefers-reduced-motion`: no pulsing.
- [ ] **Step 6: e2e.** Complete a set, assert `rest-timer` appears with a value matching `m:ss`. **Do not `waitForTimeout` to watch it count** — instead assert it is present and formatted, and cover the counting in the unit tests where time is a parameter. That is the whole reason the engine is pure.
- [ ] **Step 7: Verify and commit.**

---

## Task 4: PR detection

**Files:**
- Create: `src/engines/pr.ts`, `tests/pr.test.ts`
- Modify: `src/screens/WorkoutScreen.tsx` + css
- Test: `e2e/pr.spec.ts` (new)

**Spec §5.2, binding.** Dispatches on `tracks`:
- rep-based (`repsWeight`, loaded `repsOnly`): **heaviest weight ever**, **best estimated 1RM**, **best single-session volume**
- `time` / `timeWeight`: **longest hold**, and **longest hold at a given load**
- **Warm-ups and uncompleted sets always excluded.**
- Estimated 1RM is Epley, `weight × (1 + reps / 30)`, and is **undefined for time-based exercises — render no 1RM rather than a nonsense number.**

`src/engines/volume.ts` already has Epley and `setVolumeKg` with the correct filters. **Reuse them.**

- [ ] **Step 1: Write the failing tests** — one per PR kind, plus: a warm-up heavier than every working set is **not** a PR; an uncompleted heavier set is **not** a PR; the first ever set of an exercise **is** a PR of its kind; a `time` exercise yields **no** 1RM PR and no weight PR; equalling a previous best is **not** a PR (strictly greater).
- [ ] **Step 2: Run, confirm failure.**
- [ ] **Step 3: Implement `detectPRs(set, history, tracks): PRKind[]`** — pure, history passed in.
- [ ] **Step 4: Run, confirm pass.**
- [ ] **Step 5: The treatment.** Contract §8 allows exactly one motion: the number scales 1.0 → 1.06 → 1.0 **once**. A PR badge names which record it is (testid `pr-badge`) — "Heaviest", "Best 1RM", "Longest hold". `--pr` aliases `--load-25`, and a PR *weight* is a real load, so tinting **the weight** is legal; tinting the badge chrome is not. Respect `prefers-reduced-motion`.
- [ ] **Step 6: e2e.** Log 100 kg, finish, start a new workout, log 105 kg, assert `pr-badge` appears; then log 95 kg and assert it does not.
- [ ] **Step 7: Verify and commit.**

---

## Task 5: Plate maths

**Files:**
- Create: `src/engines/plates.ts`, `tests/plates.test.ts`
- Modify: `src/screens/WorkoutScreen.tsx` + css
- Test: `e2e/plates.spec.ts` (new)

**Spec §5.2:** *"Greedy decomposition of `(target − barWeight) / 2` against `availablePlates`. Returns exact solution or nearest achievable weight, and says which."*

The "and says which" is the requirement most likely to be dropped, and it is the one that matters — silently rounding a target is how a user ends up lifting a different weight than they think.

- [ ] **Step 1: Write the failing tests**

```ts
const P = [25, 20, 15, 10, 5, 2.5, 1.25]
expect(platesFor(100, 20, P)).toEqual({ exact: true,  perSide: [25, 15], achieved: 100 })
expect(platesFor(20, 20, P)).toEqual({ exact: true,  perSide: [], achieved: 20 })   // bare bar
expect(platesFor(101, 20, P)).toEqual({ exact: false, perSide: [25, 15], achieved: 100 })
expect(platesFor(15, 20, P)).toEqual({ exact: false, perSide: [], achieved: 20 })   // below the bar
expect(platesFor(100, 20, [])).toEqual({ exact: false, perSide: [], achieved: 20 }) // no plates at all
expect(platesFor(102.5, 20, P).perSide).toEqual([25, 15, 1.25])
```

Cover the boundaries spec §7's test plan names: zero plates available, unachievable target, a target below the bar, and a bodyweight exercise (which must not call this at all).

- [ ] **Step 2: Run, confirm failure.**
- [ ] **Step 3: Implement `platesFor(targetKg, barWeightKg, availablePlates)`** — pure, greedy, descending, never returning a plate that overshoots. Report `exact` honestly.
- [ ] **Step 4: Run, confirm pass.**
- [ ] **Step 5: The readout.** Under a `repsWeight` set row with a weight entered, show the per-side loading (testid `plate-readout`), e.g. `Per side: 25 + 15`. When not exact, say so plainly — `Nearest: 100 kg (25 + 15)` — never silently round. Show nothing for bodyweight or time-based exercises, and nothing when the weight is empty. **Guard `tracksFor` through `exerciseById` first** — it throws on an unknown id and blanks the screen.
- [ ] **Step 6: e2e.** Enter 100 kg on a barbell lift and assert the readout; change to 101 and assert it says nearest; switch to a bodyweight exercise and assert no readout.
- [ ] **Step 7: Verify and commit.**

---

## Definition of done

- [ ] Bar weight, available plates and default rest are editable, validated, and survive a reload
- [ ] No focusable text input anywhere in `src/` is below 16 px, enforced by a test
- [ ] Adding an exercise pre-fills last session's weights and reps and shows a "last time" reference; a first-ever exercise shows neither
- [ ] Completing a set starts a rest timer that reads correctly after a tab switch, and the UI never implies a background alert
- [ ] PRs fire on the right kinds per `tracks`, exclude warm-ups and uncompleted sets, and no 1RM is shown for a time-based exercise
- [ ] The plate readout gives per-side loading and **says when it is not exact**
- [ ] `npm test` ≥ 300, `npm run test:e2e` ≥ 84, build clean (from 273 / 76 — these are what the five tasks actually add, counted per task, not an aspiration)
- [ ] All 76 pre-existing e2e tests pass **unmodified**

## Deliberately not in this plan

`defaultIncrement` and `isUnilateral` authoring, the progression nudge, warm-up generation, supersets and RPE — all **Plan 2d**, and the nudge genuinely cannot be built before `defaultIncrement` exists. Progress charts and History navigation — Plan 3. Hosting, PWA install and Sheets sync — Plan 4. The `--success`-on-a-completed-set contract clarification and the real-device iOS session are recorded in `PLAN2B-COMPLETE.md` and are not code tasks.
