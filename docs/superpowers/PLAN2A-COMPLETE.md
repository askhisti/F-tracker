> **Entry point:** read [`START-HERE.md`](START-HERE.md) first — it carries current state, the next action, and the lessons worth not relearning.

# Plan 2a Complete — Routines

**Date:** 2026-08-11
**Branch:** `plan2a-routines` (21 commits)
**Status:** All 8 tasks complete. Three audit gates passed. Final whole-branch review returned *"ready to merge with fixes"* with **zero Critical**; its four fixes are applied and re-reviewed clean.

**Plan:** [`plans/2026-08-06-plan2a-routines.md`](plans/2026-08-06-plan2a-routines.md)
**Spec:** [`specs/2026-08-06-routines-and-picker-design.md`](specs/2026-08-06-routines-and-picker-design.md)
**Design contract (binding):** [`specs/2026-08-05-design-contract.md`](specs/2026-08-05-design-contract.md)
**Preceded by:** [`PLAN1B-COMPLETE.md`](PLAN1B-COMPLETE.md)

---

## What changed

`legacy-ios/WorkoutPlan.swift` held a complete authored 6-day training programme — six routines, 40 exercise slots,
per-exercise coaching notes built around hiking preparation and a knee problem. Plan 1 ported the 118-exercise catalog
and missed the programme sitting beside it. Plan 2a ports it and makes it usable.

```
npm test          # 249 unit tests
npm run test:e2e  # 65 browser flows (Chromium)
npm run build     # tsc --noEmit && vite build
```

Baseline entering the plan was 93 unit / 13 e2e.

- **Schema v2** — `routines`, `routineExercises`, `dailyActions`, `dailyActionLogs`, `settings`. Additive only, no
  upgrade function; Dexie treats `.stores()` as a delta so v1's indexes carry forward untouched. No boolean is indexed.
- **`parseRepTarget`** — stores the authored string verbatim and parses only when certain. `10 each leg` keeps its text
  and refuses to guess a number; `30 sec each` keeps 30, because a per-side *duration* is unambiguous where a per-side
  *count* is not.
- **The 40-name reconciliation** (`src/data/routineExerciseMap.ts`) — every authored name mapped to a catalog id, audit
  gated. An earlier automated matcher had proposed *Dead Bug → Dead Hang* and *Step-Ups → Pull-Ups*.
- **12 new catalog entries** (`src/data/customCatalog.ts`) — mostly the knee-prehab work. Muscle data transcribed from
  authored legacy tables, not invented. `ALL_EXERCISES` is now 130.
- **The seed** — all 6 routines, 40 slots, 7 daily actions, in one transaction, guarded so it never re-seeds over edits
  or resurrects deleted routines.
- **The cycle engine** (`src/engines/cycle.ts`) — pure, DST-safe, with the original's negative-modulo guard preserved.
- **Routines screens** — list with a history-derived load spine, plus create / edit / reorder / soft-delete.
- **Today** — the cycle's routine, start-from-routine (pre-populating set rows), daily-action checkboxes.
- **An app-wide error boundary** with navigation deliberately outside it.

## Three user rulings that amended the plan mid-flight

Recorded because they override the plan text, and a later reader will otherwise "correct" them back.

**A — seeding wins over an existing e2e assertion.** `e2e/navigation.spec.ts` asserted `'No routines yet.'` on an empty
database; seeding makes that state cease to exist. The DoD's "13 e2e tests pass unmodified" became **12 unmodified + 1
deliberately updated**. Exactly one assertion in one test changed.

**B — the routines load spine derives from logged history.** Spec §4 asked for a spine from "their heaviest exercise's
typical load", but a routine stores no weights at all. Ruling: tier from the **heaviest single completed working-set
weight ever logged** on that routine's exercises — one real weight that could sit on a bar, not an aggregate. **No spine
at all** when there is no history; **constant opacity**, deliberately deviating from contract §5's volume-scaled opacity,
because a routine has no volume and §2 forbids tinting an aggregate. Rest routines never get one.

**C — two catalog entries had their `tracks` corrected.** `russian-twists` was `repsWeight` (weight required `> 0`), so a
bodyweight set could **never be marked complete**; `cable-pallof-press` was `timeWeight` (`reps: 'hidden'`), so its
prescribed `"12 each side"` was **unrecordable**. Both are now `repsOnly`. These were catalog data bugs, not mapping
errors — a required weight on Russian twists is wrong for any user. Applied as merge-time overrides in
`src/data/customCatalog.ts`, since `exercises.json` is generated.

## What is deliberately not here

Rest timer, last-session pre-fill, PR detection, progression nudge, plate calculator, warm-up generation, supersets,
RPE, progress charts, Sheets sync, PWA install, deploy. The exercise picker rebuild is Plan 2b.

---

## Follow-ups, highest value first

**1. Coaching notes and rep targets are invisible mid-workout.** `startWorkoutFromRoutine` carries neither onto the set
rows, so *"Stand on step, lower slowly 4 seconds on right leg only. Key for descent."* sits in the routine editor and
nowhere near you while you are on the step. The data exists (`RoutineExercise.note`, `repTarget.text`); nothing reads it
at workout time, and `SetLog` has no field for it. **Related and cheap to fix now: there is no link from a `Workout`
back to the `Routine` it came from** — only `name: routine.name`. Decide denormalise-onto-`SetLog` vs join-back-through-
the-routine. This is the single item that determines whether porting the notes was worth doing.

**2. Nothing can anchor the cycle or assign a `cycleDay`.** `seedIfEmpty` sets `cycleStartDate` once, on first launch.
Settings has no control for it; the edit screen has no `cycleDay` field; created routines are hardcoded `cycleDay: null`.
So if the app is first opened on a day that is not Lower A day, the rotation is permanently off and cannot be corrected;
a created routine can never join the cycle; and soft-deleting one cycle routine shrinks the rotation to five with no way
back. **A plan defect, not an implementation one** — neither the plan nor spec §2.4 asked for anchoring UI.

**3. 14 of the 40 authored names display as their catalog names.** `Back Squat` → `Barbell High-Bar Squat`, `Plank` →
`Forearm Plank`, `Deadlift` → `Barbell Deadlift`, and so on. Intended: one canonical name per exercise is what makes
history aggregate correctly, and every pair was reviewed as the same movement. If the authored wording should be
preserved, add an optional `displayName` on `RoutineExercise` shown in routine context while history still keys on
`exerciseId`.

**4. iOS Safari has never been tested.** All measurement is Chromium-only (`playwright.config.ts` has one project) while
the target device is an iPhone. Two concrete risks: **inputs below 16px** (`RoutineEditScreen`'s `.input`/`.textarea` at
`--text-m` = 15px, and `ExercisePicker`'s search field) trigger auto-zoom on focus that does not zoom back out; and the
**dynamic bottom toolbar** overlays the layout viewport, so a `sticky; bottom: 0` tab bar and the action group parked
`--tabbar-h` above it may land under browser chrome — there is no `dvh`/`svh` or `visualViewport` anywhere in `src/`.
`SetRow` uses `--text-xl` and is fine, which suggests this was known once. Do a real-device session before Plan 4.

**5. A completed set is tinted `--success`, which aliases `--load-10` green.** Breaks contract §2 ("a load tint applies
only to a weight that could physically sit on a bar"). Pre-existing and unchanged by this plan, but ruling C makes it
visible: a bodyweight Russian Twists set completes **green** while its own spine reads **grey**. The contract is not
self-contradictory — §2 is operative and §3 merely fails to say *where* the aliases may be used. **Needs a §3
clarification**, suggested wording: *"the semantic aliases inherit the load palette and are therefore subject to §2 —
they may tint only a load-bearing value. A completion, error or PR state is expressed by weight, opacity, iconography or
copy, never by a load colour."* `tests/designContract.test.ts` carries a documented exemption for `SetRow.module.css`
plus a second test that fails loudly if the violation is fixed and the exemption is left stale.

**6. Before Plan 4's Sheets sync, two things are cheap now and expensive later.** `seedIfEmpty` generates
non-deterministic UUIDs for content that is fixed and authored — two devices that both seed before their first sync
produce 6 duplicate routines, 40 duplicate exercise rows and 7 duplicate daily actions with no natural key to reconcile
on. Deterministic ids (`routine-cycle-1`, `daily-action-0`) make the seed idempotent across devices for free. And there
is no tombstone or change log beyond row-level `updatedAt`.

**7. Tests that are weaker than they look.** Found by a late audit, none a product defect, all cheap:
`tests/load.test.ts`'s `loadTierVar` check asserts an alternation over *all* tokens, so the entire colour system could
collapse to grey and stay green — no unit test pins any tier to its own token; `tests/cycle.test.ts`'s
`expect(r?.cycleDay).not.toBeNull()` passes when `todaysRoutine` returns `null` outright; `tests/todayRepo.test.ts`'s
`.every()` over a possibly-empty array is the **only** test of the displayed-order contract and passes on zero rows;
`e2e/integration.spec.ts`'s occlusion check passes when `elementFromPoint` returns `null` (`top?.closest(...) !== null`
is `true` for `undefined`); `tests/seed.test.ts`'s dangling-id filter passes if nothing was seeded. Each needs a
non-emptiness floor or a positive assertion.

**8. Smaller, recorded.** `src/db/seed.ts`'s guard rationale comment still claims the emptiness clause prevents
resurrecting deleted routines — after the wipe fix, only the `seededAt` clause does, so the comment is a trap for anyone
removing the "redundant" stamp. No back affordance at the top of the routine edit screen (with the tab bar correctly
hidden, the only exit is scrolling past every exercise card). A newly added exercise lands mid-list with no scroll or
focus cue. Contract §4's bottom-third rule was adjudicated and enforced on Today only — `save-routine` sits after up to
11 cards and `new-routine` sits at the top of its list; either extend the ruling or record why they are exempt.

---

## Lessons this plan paid for

**Reviews catch code defects; only measurement catches design defects — and one viewport is not enough.** The Today
action group measured perfectly at 390×844 and left its button **genuinely untappable** at 1280×720, because a
`position: sticky` tab bar floats over whatever is at the viewport bottom regardless of what sits below it in flow.
Caught by a pre-existing test failing 2 of 4 under `--repeat-each`, not by reading.

**A test that cannot fail is worse than no test, because it reads as coverage.** Two audit checks in this plan looked
like guards and were inert: a `tracksFor` check that permanently exempted every screen it was written for (it required
the file to *lack* `exerciseById`, which all of them have), and a "colour means load" scan blind to the semantic aliases
that are the same five colours renamed. Mutation-verify every new test — break the thing it guards, watch it fail,
revert.

**Agents will confabulate supporting detail for a conclusion that is correct.** One rationale comment in an audit-gated
data file needed three attempts, each version asserting an equipment fact the evidence did not support, while the
verdict itself was right throughout. When a comment states a fact, name the file and line it comes from, or drop it.

**Fixing an invariant at the edit sites is not the same as guaranteeing it.** The section-grouping rule took three fix
rounds: named-section contiguity, then the ungrouped-run mis-attribution, then the load path — because the fourth edit
site was *reading from the database*, where no mutation occurs and no guard fires. Enumerate every writer **and** every
reader.

**Ask what the screen claims when the data is in a shape you did not anticipate.** The section headings rendered an
ungrouped exercise beneath a heading it did not belong to, reachable in one button press, and persisted through save.

**The ledger protects committed work; an interrupted task with an uncommitted tree is protected by nothing.** Three
sessions ended on an API spend limit. Two lost nothing. The third had a full task's work uncommitted, and the working
tree was the only record. For a long task, commit a working increment rather than only at the end.
