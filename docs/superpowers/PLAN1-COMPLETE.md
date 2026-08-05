> **Entry point:** read [`START-HERE.md`](START-HERE.md) first — it carries current state, the next action, and the lessons worth not relearning.

# Plan 1 Complete — Foundation & Walking Skeleton

**Date:** 2026-08-05
**Branch:** `feat/web-app-plan1` (16 commits from `a4ad82a`)
**Status:** All 8 tasks complete. Three audit gates passed. Final whole-branch review clean.

**Spec:** [`specs/2026-08-04-web-app-migration-design.md`](specs/2026-08-04-web-app-migration-design.md)
**Plan:** [`plans/2026-08-04-plan1-foundation-walking-skeleton.md`](plans/2026-08-04-plan1-foundation-walking-skeleton.md)

---

## What works

A running web app where you can start a workout, log a set, finish it, and see it in history — with data surviving a reload.

```
npm install
npm run dev        # http://localhost:5173
npm test           # 85 unit tests
npm run test:e2e   # 5 browser flows
npm run build      # clean, 320 kB / 99 kB gzipped
```

Everything runs on Windows. That was the whole point of the migration: the SwiftUI app it replaces had never once been compiled.

| Delivered | Detail |
|---|---|
| Exercise catalog | 118 exercises extracted from the Swift source, with primary/secondary muscle data for all 118 |
| Set shapes | Four kinds — `repsWeight` (62), `repsOnly` (29), `time` (17), `timeWeight` (10). A plank asks for seconds; a bench press asks for kg and reps. |
| Storage | Dexie/IndexedDB behind a repository layer. Soft deletes only. Every row carries `id`, `updatedAt`, `deleted`. |
| Rules engines | Epley 1RM, kilogram volume, timed-work duration — all pure functions, `null`/`0` for cases where the concept does not apply |
| UI | Home (start/resume + history), workout screen with track-aware set rows, fuzzy exercise picker. Dark-first, tokenised, no UI library. |

## Deliberately not built yet

Last-session pre-fill, rest timer, PR detection, progression nudge, plate maths, warm-up generation, supersets, RPE, routines, calendar history, progress charts, Google Sheets sync, PWA install, deployment. Those are Plans 2–4.

---

## Follow-ups, with owners

Triaged by the final whole-branch review. Nothing here blocks Plan 2 from starting.

### Do these early in Plan 2

| Item | Why |
|---|---|
| `SetRow` local input state never resyncs from props | Seeds once at mount. Harmless now, but the moment Plan 2 re-opens editing on completed sets, a refresh-driven prop change will meet stale local state. Ship together with the item below. |
| Allow editing a completed set | Plan 1 blocks it outright (inputs are `disabled` once ticked) to guarantee a completed set always has its required fields. Plan 2 should permit editing and **un-complete the set when an edit invalidates it** — which needs `useActiveWorkout` to expose `refresh` so the row visibly un-ticks. |
| Unify "which number is usable" | `setShape.ts`'s `present()` accepts `Infinity`; `volume.ts`'s `usable()` rejects it. Also `isTimed` is duplicated between the two modules with nothing forcing them to stay in lockstep. Latent today (browsers sanitise non-finite number inputs) — live as soon as a non-UI writer exists. |
| `tracksFor()` has no production caller | Resolved by `WorkoutScreen` using `exerciseById(...).tracks` instead, which is the better fix. Either delete `tracksFor` or give it a caller; three tests currently pin a contract nothing depends on. |
| Rename `repo.test.ts`'s "does not orphan sets when double-tapped" | Now that `createWorkout` is atomic the test cannot fail for the reason its name gives. `'stays idempotent under concurrent calls'` is the one with teeth. |

### Carry into Plan 4 (sync) — from the final review's forward-risk analysis

1. **The at-most-one-active-workout guarantee is local only.** The Dexie transaction defends against a double-tap on one device; nothing reconciles a second `active` workout arriving from a pull. `getActiveWorkout` would then pick arbitrarily and orphan one workout's sets.
2. **`updatedAt` is wall-clock `Date.now()`** — non-monotonic, millisecond-granular. A strict `> lastPushedAt` watermark can permanently skip a row written in the same millisecond as the watermark. Reachable via the spec's "sync on workout completion" trigger.
3. **`Dexie.update()` silently no-ops on a missing id.** A pull applying a remote update for a row not yet present locally would vanish without a trace. Plan 4 needs a put-based apply path.
4. **`scripts/extract-exercises.mjs` overwrites `exercises.json` wholesale.** Spec §4.1 needs four more hand-authored fields (`equipment`, `isUnilateral`, `defaultRestSeconds`, `defaultIncrement`) across all 118 rows for plate maths, the rest timer, and the progression nudge. Re-running the script after that work destroys it, and its guards do not check for field loss.
5. **`updateSet` accepts a full `Partial<SetLog>`**, including `id` and `deleted`. No current caller misuses it; Plan 2 adds callers.

### Known limitations, accepted

- `ExercisePicker` shows only the first 60 of 118 exercises when browsing without typing, with no indication. Search reaches everything.
- No `color-scheme` declaration, so number-input spinners and scrollbars render light against the dark theme.
- `WorkoutScreen` ignores `isLoading` and returns `null` when there is no active workout — a second tab that finishes the workout leaves the first on a blank screen with no way back.
- `tests/sanity.test.ts` exercises no application code. Deliberate test-runner smoke check from Task 1.
- Rapid double-click on "+ Add set" can race two rows onto the same `setIndex`. Two identical rows sort arbitrarily between themselves; no data loss. Revisit when supersets make ordering load-bearing.
- Negative values can be typed into a set (`min="0"` is a hint, not a filter) and reach IndexedDB on an *incomplete* set. `isSetComplete` refuses to complete it, so volume and 1RM never see it — but Plan 4 would push such a row to the Sheet. The repo layer does no domain validation.

---

## Defects found and fixed during execution

Recorded because most were errors in the plan itself, not in implementation — worth knowing the review gates earned their cost.

| Defect | How it would have shown up |
|---|---|
| **`crypto.randomUUID` is secure-context gated** | The app was completely dead, silently, when served over plain HTTP to a LAN address — exactly how you open it on a phone from a Windows machine. Tapping "Start workout" did nothing, forever, with no error. Invisible to the test suite because Playwright and Vitest run on loopback. Now falls back to `crypto.getRandomValues`. |
| **A completed set stayed editable** | Clearing the weight on a ticked set persisted `{completed: true, weight: null}`. It read as logged in history and contributed zero volume and no 1RM, with nothing to indicate a problem. |
| **`NaN` and negative weights corrupted volume maths** | `NaN <= 0` is `false`, so the guards missed it — and one bad set turned an entire session total into `NaN`. Separately, `-50 × -8` cancelled to a plausible `+400`. |
| **Double-tapping "Start workout" created two workouts** | One would display while sets were logged into the other. The first fix passed its tests but did not work: the tests awaited the two calls sequentially, which is the case that never happens when you tap a button twice. Only genuinely overlapping calls exposed it; fixed with a Dexie transaction. |
| **"+ Add set" dropped just-typed values** | Adding a set before ticking the first gave a blank row, forcing you to retype the weight every time. It only worked if you happened to tick first. |
| **A dead IndexedDB index** | `deleted` was indexed as a boolean, which IndexedDB cannot key on, so the index was silently unqueryable. Would have broken Plan 4's change-tracking in a way that looked correct. |
| **An exercise misclassified** | Isometric Bicep Curl was `time`, so its weight could never be recorded. |
| **`isSetComplete` was dead code** | Built in Task 5 with no caller, so nothing stopped an invalid set being ticked. Now gates the complete button. |
| **A tautological test** | The "returns a copy" test passed against the exact by-reference bug it claimed to guard, because it mutated the array it then compared against. |
| **A racy test fixture** | `indexedDB.deleteDatabase()` returns a request, not a promise, so it could not be awaited and raced the navigation. It also turned out to be unnecessary. |
| **Missing `vite-env.d.ts`** | The plan's file list omitted it, so the build failed on every `*.module.css` import. |
| **Two unasserted tests** | Nothing verified that logged set *values* survive a reload — the plan's one-sentence goal. The test whose name promised it checked only a button label. |

---

## Note on the older documents in this folder

[`HANDOFF.md`](HANDOFF.md) and [`FINAL_REPORT.md`](FINAL_REPORT.md) describe the **SwiftUI iOS app**, which is no longer the development target. They instruct a reader to build on a Mac; do not follow that. The Swift sources are parked unmodified in [`legacy-ios/`](../../legacy-ios/) with git history preserved, and `WorkoutModels.swift` remains the source for the exercise catalog. Note also that `FINAL_REPORT.md`'s file list is stale — the files it names were consolidated into a single `Design.swift`.
