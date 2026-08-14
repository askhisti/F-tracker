> **Entry point:** read [`START-HERE.md`](START-HERE.md) first — it carries current state, the next action, and the lessons worth not relearning.

# Plan 2b Complete — Notes in the workout, and the picker

**Date:** 2026-08-14
**Branch:** `plan2b-picker-and-notes` (9 commits)
**Status:** All 4 tasks complete. One audit gate passed. Final whole-branch review returned *"ready to merge with fixes"* with **zero Critical**; its nine fixes plus one self-inflicted regression are applied and re-reviewed clean.

**Plan:** [`plans/2026-08-11-plan2b-picker-and-notes.md`](plans/2026-08-11-plan2b-picker-and-notes.md)
**Preceded by:** [`PLAN2A-COMPLETE.md`](PLAN2A-COMPLETE.md) — its **three user rulings still override plan text**; do not "correct" them.

---

## What changed

Plan 2a put the user's authored 6-day programme in the app. Plan 2b makes it usable.

```
npm test          # 273 unit tests
npm run test:e2e  # 76 browser flows (Chromium, default workers)
npm run build     # tsc --noEmit && vite build
```

Entering the plan: 249 unit / 65 e2e.

- **Coaching notes and rep targets during the workout.** They previously existed only in the routine editor — nowhere
  near the user while doing the set, which Plan 2a's final review called *"the item that determines whether the port was
  worth doing"*. Implemented by recording `Workout.routineId` and reading targets back through that link, so authored
  content is not duplicated. **This also closes the missing `Workout → Routine` link** Plan 2a flagged as needed for sync.
  `routineId` is unindexed, so it needs **no Dexie version bump** — verified against Dexie's index-delta semantics and
  every read site.
- **The picker rebuilt.** It was silently hiding **70 of 130** exercises behind a `.slice(0, 60)`. Cap gone. Added a
  7-group muscle filter plus "All", an equipment filter, a Recent section from real logged history, and a personal-best
  `WeightDisplay` per row — the only tinted element in the component.
- **`equipment` authored across all 130 exercises**, audit-gated. `band` added as a seventh value because the user's
  programme has three band movements that spec §5's six-value list cannot express.
- **The cycle can be re-anchored** from Settings, closing PLAN2A-COMPLETE follow-up 2 — the rotation had been locked to
  whatever day the app was first opened.

## Deviations from spec §5, all deliberate and upheld on review

- **The muscle chips wrap; they are not "a horizontal row of 7"**, and there are 8 (an explicit "All"). Measured: 628 px
  of chips in a 480 px column left **3 of 8 filters off-screen in every default state** with no affordance.
- **The row caption is `--text-dim`, not `--text-faint`.** Measured 2.6:1 in light mode — below even the 3:1 non-text
  floor — and it is the *sole* carrier of the muscle group inside the new Recent section, so it is information.
  `src/components/Row.tsx` already documented this rule for the codebase.
- **Recent hides under any query or filter.** A "last time" shortcut earns its place when the item is otherwise 100 rows
  away; under a chip that leaves ~20 rows it only duplicates a row at the top.

---

## Follow-ups, highest value first

**1. iOS Safari has still never been tested, and this branch closed only one instance of the auto-zoom class.** Fix 5
raised `.dateInput` to 16 px, but **three text inputs on this branch's own surfaces remain at 15 px** and will trigger
the identical zoom-in-and-never-out on tap: `src/components/ExercisePicker.module.css` `.search` (the field tapped every
time an exercise is added) and `src/screens/RoutineEditScreen.module.css` `.input` / `.textarea`. iOS Safari zooms any
focused input below 16 px and does not zoom back. Consider a `--text-input: 16px` token so the next input cannot repeat
it. The other PLAN2A follow-up-4 risk — the dynamic bottom toolbar overlaying a `sticky; bottom: 0` bar — is also still
unmeasured; there is no `dvh`/`svh` or `visualViewport` anywhere in `src/`. **Do a real-device session before Plan 4.**

**2. The picker's filters now cost vertical space instead of horizontal.** Measured list height below the filters, 130
rows at 73.4 px each:

| Viewport | List height | Rows visible |
|---|---|---|
| 320×568 | **142 px** | **~1.9 of 130** |
| 375×667 | 293 px | ~4.0 |
| 390×844 | 522 px | ~7.1 |
| 430×932 | 610 px | ~8.3 |

At 320 px the two wrapped chip rows are 173 px each. With 44 px targets, two wrapped rows cannot get below ~264 px, so
this needs a disclosure ("Filters") or a single combined row — not a padding tweak. Workable at ≥390 px; recorded so it
does not become an unrecorded regression the way the chip-scroll problem nearly did.

**3. The e2e suite is uniformly slow, and 13 tests now carry per-test timeout exemptions.** The final wave set a 20 s
global (down from Playwright's 30 s default) so a degraded run fails fast with a trace instead of grinding — two earlier
runs had produced unexplainable counts with no artifact, one taking 1.4 hours. But the re-review's arithmetic shows the
duration curve has **no break**: the "fast" 63 average ~9.4 s against the heaviest 13 at ~18 s, sloping continuously. So
the 13 exemptions are a threshold artefact, not a discovered class, and only **one** (the fidelity test, 18.6 s in
isolation) rests on an intrinsic measurement. The shared floor is structural: every test does `page.goto('/')` and pays a
cold context plus the seeder writing 6 routines and 40 slots. **The durable fix is reducing the per-test boot cost** —
seeding via a fixture or `addInitScript` rather than a full app boot per test — or pinning `workers` so numbers are
reproducible. Expect a 14th exemption otherwise.

**4. Coverage gaps parked with rulings** (none block merge; all verified as such):
- `tests/pickerFilter.test.ts` — the test closing fix 6 has a factually wrong comment (`Barbell Bench Press` *does*
  contain "press") and no non-empty assertion, so it would also pass on `[]`. Ironic, since the same wave closed exactly
  those two shapes elsewhere. Ruling: parked — against the real defect the assertion still fails, confirmed by mutation.
- `e2e/picker.spec.ts` — one `.first()` without a settled count, against the convention documented three times in `e2e/`
  and observed by its own sibling 28 lines above. Ruling: parked, no flake risk today.
- `showRecent` has three clauses (`query`, `group`, `equipment`); only `group` is tested. Ruling: parked — a deviation
  that had *no* coverage now has some.
- `fitsViewport` is duplicated **five** times, and one instance (`e2e/integration.spec.ts`) is pointed at
  fixed-position content where it is blind. Extraction into a shared helper is cleanup.

**5. Carried forward unchanged from PLAN2A-COMPLETE:** the `--success`-on-a-completed-set contract question (needs a §3
clarification, with a deliberate documented test exemption in `tests/designContract.test.ts`); the 14 renamed exercise
names; deterministic seed ids before any real multi-device data exists; and no tombstone/change log for sync.

---

## Lessons this plan paid for

**A plan author confabulates exactly like an implementer does.** This plan's own text contained **five** errors: an
invented coaching note (in a plan whose Global Constraints forbid invented content), unreachable test-count floors, a
unit test whose assertion could never have meant what it said, a non-existent Settings row, and an inert test that
asserted a hardcoded literal instead of the stored value. Two were caught by a pre-flight scan, two by implementers, and
**one shipped** to the final review. Treat plan literals as claims to verify, not as givens.

**The pre-flight scan needs a specific question it did not ask.** For each test a plan writes, name the line of
production code whose removal makes it fail. The inert `cycleAnchor` test would have died instantly under that question —
the plan even wrote "Expected: PASS" at its RED step without noticing that meant the test could not fail.

**Measure; do not read.** Every real defect on this branch was found by starting the dev server and measuring: a focus
ring clipped because `overflow-y: auto` also makes `overflow-x` a clipping container; a caption at 2.6:1; duplicate
testids appearing only once history exists; three filter chips off-screen; a Cancel button 2.09 px past the viewport with
5 px of its focus ring outside. A static read found none of them.

**A test can be blind in a way that reads as proof.** `documentElement.scrollWidth <= clientWidth` cannot see overflow
inside a `position: fixed` element, because fixed-position overflow never reaches the initial containing block. That
check had been trusted across two tasks, and it was hiding a real overflow. Separately, an "absence" assertion was
anchored on a value that renders synchronously from a static import, so it could not distinguish "nothing to show" from
"query still loading". Both were found by mutation-testing honestly — the first mutation failed to fail, and the
implementer reported that rather than switching to one that worked.

**Tightening a global to expose a problem can create one.** Cutting the e2e timeout to 20 s made contention visible, and
immediately made the fidelity test fail at default workers because it needs 18.6 s. The first response was to reduce
worker count, which hid it from the command being run but not from the command anyone would actually type.

**Old tests earn their keep by encoding guarantees, not implementations.** Task 4's new Settings card crashed on a
corrupted `cycleStartDate` and broke two Plan 2a tests written for something else entirely — because those tests encode
"Settings must survive anything", which is why navigation sits *outside* the error boundary. They caught a crash in a
screen this task never meant to touch.
