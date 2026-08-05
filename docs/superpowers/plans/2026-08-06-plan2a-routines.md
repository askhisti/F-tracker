# Plan 2a — Routines

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task.

**Goal:** Your six-day programme lives in the app, with every coaching note intact, and you can create, edit, reorder and delete routines. Today shows what the cycle says to train, plus the daily non-negotiables.

**Architecture:** Data model first (schema v2 + rep-target parsing), then the audit-gated name reconciliation and catalog additions, then the seed, then the UI. The reconciliation is gated because it is hand-authored data where an error is invisible until it corrupts a workout months later — the same reason Plan 1's `tracks` classification was gated.

**Tech stack:** unchanged. No new dependencies.

**Spec:** [`../specs/2026-08-06-routines-and-picker-design.md`](../specs/2026-08-06-routines-and-picker-design.md)
**Design contract (binding):** [`../specs/2026-08-05-design-contract.md`](../specs/2026-08-05-design-contract.md)

## Global Constraints

- Baseline that must not regress: **93 unit tests, 13 e2e tests, build clean.** All 20 existing testids keep working.
- Weights always in kilograms. Soft deletes only. Storage confined to `src/db/`.
- Colour means load and nothing else. Buttons, tabs, chips and chrome are monochrome. Editable numbers are chalk; displayed numbers are load-tinted. A load tint never applies to an aggregate or a count.
- Every visual value from `src/styles/tokens.css`. Zero raw hex.
- **Every coaching note from the source is carried verbatim.** They are the reason this content is worth porting.
- **No invented content.** Do not write a coaching note, invent a rep target, or fabricate an exercise the source does not have.
- Playwright reads must use auto-waiting assertions. `.count()`, `.inputValue()`, `.isEnabled()` do NOT auto-wait and produce false results. No `waitForTimeout`.
- Every touch target ≥44 px. Visible keyboard focus. `prefers-reduced-motion` respected.

## Audit gates

**Tasks 2, 3 and 8.** Task 2 (name reconciliation) and Task 3 (new catalog entries) are hand-authored data. Task 8 is the whole-plan integration audit.

---

## Task 1: Schema v2 and the rep-target parser

**Files:** `src/db/schema.ts`, `src/types.ts`, `src/engines/repTarget.ts` (new), `src/db/repo.ts`, `tests/repTarget.test.ts` (new)

Add a Dexie `version(2)` — additive only, no migration of existing rows needed since nothing ships yet. New tables `routines`, `routineExercises`, `dailyActions`, `dailyActionLogs`, each with the three system columns. Index `updatedAt` on all four; do **not** index any boolean (IndexedDB cannot key on one — Plan 1 already hit this).

Types per spec §2. Then `parseRepTarget(text: string): RepTarget`.

Tests, all 20 real formats from the source plus the failure cases:

| Input | `low` | `high` | `unit` | `perSide` |
|---|---|---|---|---|
| `12` | 12 | 12 | reps | false |
| `6-8` | 6 | 8 | reps | false |
| `10-12` | 10 | 12 | reps | false |
| `45 sec` | 45 | 45 | seconds | false |
| `30 sec each` | 30 | 30 | seconds | true |
| `10 each leg` | null | null | reps | true |
| `20 each side` | null | null | reps | true |
| `15 steps each way` | null | null | null | true |
| `20 total` | 20 | 20 | reps | false |
| `` (empty) | null | null | null | false |

`text` is always preserved verbatim. `low`/`high` are `null` whenever parsing is not certain — for a per-side count we deliberately refuse to guess whether `10 each leg` means 10 or 20.

Also assert: parsing every distinct `targetReps` string in `legacy-ios/WorkoutPlan.swift` throws nothing and preserves `text` exactly.

## Task 2: Name reconciliation  ⚠️ AUDIT GATE

**Files:** `src/data/routineExerciseMap.ts` (new), `tests/routineExerciseMap.test.ts` (new)

Map all 40 source names to a catalog `id`, or mark them as needing a new catalog entry. Spec §3 lists 14 aliases already reviewed by hand — use those verbatim. The remainder need judgement:

`DB Lateral Raise`, `Overhead Tricep Extension`, `Hanging Knee Raise`, `Calf Raise Single-Leg`, `DB Single-Arm Row`, `Rear Delt Fly`, `Leg Curl`, `Barbell or DB Curl`, `Weighted Pull-Ups or Lat Pulldown`.

Rules: a mapping must be the **same movement**, not merely a similar name — the catalog's *Cable* Lateral Raise is not a dumbbell lateral raise, and if no catalog entry matches the actual movement, mark it new rather than forcing it. The two compound names (`… or …`) resolve to one exercise each, with the alternative preserved in the routine's note.

Tests: every one of the 40 resolves to either a real catalog id or an explicit `NEW` marker; no mapping points at a non-existent id; no duplicate source names.

**Audit gate:** a reviewer checks every mapping against actual exercise mechanics, and every `NEW` marker against the full 118 to confirm nothing was missed. Verify its findings yourself before accepting — a reviewer's opinion on a borderline movement is an opinion.

## Task 3: New catalog entries  ⚠️ AUDIT GATE

**Files:** `src/data/customCatalog.ts` (new), `tests/customCatalog.test.ts`, `src/lib/exercises.ts`

Add the exercises Task 2 marked `NEW` — expected around 8–12, mostly knee-prehab movements: `Eccentric Step-Down`, `Terminal Knee Extension`, `Clamshells with Band`, `Dead Bug`, `Bird Dog`, `Tibialis Anterior Raise`, `Lateral Band Walk`, `Step-Ups`.

Each needs the full `Exercise` shape: slug `id`, name, `muscleGroup`, `primaryMuscles`, `secondaryMuscles`, `tracks`. Muscle names must come from the existing vocabulary — read the values already used in `src/data/exercises.json` and reuse them; do not invent a new muscle name.

**These are added as a separate module merged into `ALL_EXERCISES`, not written into `exercises.json`** — that file is generated by `scripts/extract-exercises.mjs` and re-running it would destroy hand-authored additions.

Tests: every new entry has a unique slug not colliding with the 118; valid `muscleGroup`; non-empty `primaryMuscles`; every muscle name already present in the base catalog; valid `tracks`. Assert the merged total equals 118 + the number added.

**Audit gate:** a reviewer checks each new entry's muscle attribution and `tracks` against the movement's actual mechanics. `Wall Sit`-style holds are `time`; `Lateral Band Walk` is `time` or `repsOnly` by judgement; `Leg Curl` on a machine is `repsWeight`.

## Task 4: Seed the programme

**Files:** `src/data/defaultProgramme.ts` (new), `src/db/seed.ts` (new), `tests/seed.test.ts`

Transcribe all six routines from `legacy-ios/WorkoutPlan.swift` — titles, subtitles, `kind`, `estimatedMinutes`, `cycleDay`, and every exercise with its `targetSets`, rep-target text, `section` and note **verbatim**. Plus the 4 daily non-negotiables and 3 rest-day actions.

`seedIfEmpty()` runs on app start: if `settings.seededAt` is unset AND `routines` is empty, insert everything and stamp `seededAt`. Both conditions matter — the stamp alone would re-seed a fresh install after a full delete, and the emptiness check alone would resurrect deleted routines.

Tests: seeding twice inserts once; seeding after deleting all routines does not resurrect them; all 6 routines and 40 exercise slots present; spot-check three notes byte-for-byte against the Swift source; the two rest days have `kind: 'rest'` and zero exercises.

## Task 5: The cycle engine

**Files:** `src/engines/cycle.ts` (new), `tests/cycle.test.ts`

`todaysRoutine(routines, cycleStartDate, today)` implementing `WorkoutPlan.swift:6-16` exactly, including the negative-modulo guard so a date before the start still resolves.

Tests: day 0 gives cycleDay 1; day 6 wraps to cycleDay 1; a date before the start resolves without throwing or returning undefined; an empty routine list returns null rather than crashing; routines with `cycleDay: null` are excluded from the rotation.

## Task 6: Routines UI

**Files:** `src/screens/RoutinesScreen.tsx` + css (replace the empty state), `src/screens/RoutineEditScreen.tsx` + css (new), `src/App.tsx`

List, create, edit, reorder (up/down buttons — not drag, which is unreliable one-handed and brittle to test), soft-delete with a two-step confirm matching Settings. Rest routines render visibly distinct and cannot be started.

Editing shows sections as headings, target sets, the rep-target **text** field (free text — never a numeric stepper, which cannot express `10 each leg`), and the note.

Testids: `routines-screen`, `new-routine` (now live, no longer disabled), `routine-item`, `routine-edit-screen`, `routine-name`, `add-routine-exercise`, `routine-exercise-item`, `move-up`, `move-down`, `save-routine`, `delete-routine`, `confirm-delete-routine`.

## Task 7: Today shows the cycle

**Files:** `src/screens/TodayScreen.tsx` + css

Above Recent: today's routine from the cycle — its title, subtitle, estimated minutes, and a **Start** button that creates a workout pre-populated with its exercises and target sets. A rest day shows its actions instead, with no start button.

Below that, the daily non-negotiables as checkboxes, persisted per date in `dailyActionLogs`. Not a streak, not a score.

Testids: `todays-routine`, `start-routine`, `daily-action`, `daily-action-check`.

## Task 8: Integration audit and tests  ⚠️ AUDIT GATE

**Files:** `e2e/routines.spec.ts` (new)

E2E: seed appears on first run; start a workout from a routine and confirm its exercises pre-populate with the right target sets; create, edit, reorder and delete a routine; a rest day cannot be started; a daily action check persists across reload.

Then a cross-screen audit: does the routines UI match the design contract; is any content invented; are all coaching notes intact; does any screen bypass `setVolumeKg` or `loadTier`; any duplicate testid.

## Definition of done

- [ ] All six routines present with all 40 exercise slots and every note verbatim
- [ ] Rep targets display exactly as authored — `10 each leg` shows as `10 each leg`
- [ ] Create, edit, reorder, delete all work
- [ ] Today shows the cycle's routine and starting it pre-populates the workout
- [ ] Daily actions check off and persist
- [ ] `npm test` ≥ 130, `npm run test:e2e` ≥ 18, build clean
- [ ] The 13 existing e2e tests pass unmodified
- [ ] All three audit gates passed, findings personally verified

## Deliberately not in this plan

The exercise picker rebuild — that is Plan 2b, per spec §5, and needs `equipment` authored for all 118 entries. Rest timer, pre-fill, PRs, progression, plate maths, warm-ups, supersets, RPE, charts, sync, deploy: later plans.
