# Routines and Exercise Picker — Design

**Date:** 2026-08-06
**Status:** Awaiting review
**Corrects:** [`2026-08-04-web-app-migration-design.md`](2026-08-04-web-app-migration-design.md) §4.3 and §4.4, which cannot represent the user's real content
**Design system:** [`2026-08-05-design-contract.md`](2026-08-05-design-contract.md) — binding, unchanged

---

## 1. Why this exists

Two gaps, both found by the user opening the app rather than by any review.

**The programme was never ported.** `legacy-ios/WorkoutPlan.swift` contains a complete, authored 6-day training cycle — six routines, 40 exercise slots, per-exercise coaching notes, daily mobility non-negotiables, and rest-day actions. It is specifically built around hiking preparation and a knee problem (*"Key for descent"*, *"Reduces medial knee load"*, *"Helps front ankle pain"*, *"Upper trap support for backpack load"*). The 118-exercise catalog was ported; the programme sitting beside it was not.

**The original spec's routine model cannot hold it.** §4.4 defined rep targets as `targetRepsLow` / `targetRepsHigh` integers. The real content uses 20 distinct formats, including `10 each leg`, `15 steps each way`, `45 sec` and `20 total`. Building against the old model would silently discard most of it.

**The exercise picker is a flat list.** Searchable, capped at 60 visible, showing name and muscle group. No filters, no recents, no per-exercise history.

## 2. Corrected data model

### 2.1 Rep targets — store the text, parse what parses

The source of truth is the **original string**, because that is what carries the user's intent. A parsed form is stored alongside it *only when the string is genuinely a plain count or range*, so later progression logic can act where it applies and leave the rest alone.

```ts
interface RepTarget {
  text: string                    // verbatim: "10 each leg", "6-8", "45 sec"
  low: number | null              // 6 for "6-8", 12 for "12", null for "10 each leg"
  high: number | null             // 8 for "6-8", 12 for "12", null otherwise
  unit: 'reps' | 'seconds' | null // "45 sec" -> seconds
  perSide: boolean                // true for "each leg", "each side", "each way"
}
```

`text` always displays. `low`/`high` stay `null` whenever parsing is not certain — a wrong guess is worse than no guess, and the progression nudge already refuses to act without a range.

**Rule:** never show a parsed value to the user. Display `text`. Parsing exists solely so future logic can opt in.

### 2.2 Sections within a routine

The programme groups exercises under headings — `Knee Prehab`, `Core` — with the main work ungrouped. So `routineExercises` gains `section: string | null`. Rendering groups consecutive entries by section, with an ungrouped run first.

### 2.3 Rest days are real routine entries

Two of the six days are rest, carrying their own mobility actions. So `routines` gains:

```ts
kind: 'training' | 'rest'
```

A rest routine has no exercises and cannot be started. Today displays it as the day's plan with its actions listed.

### 2.4 The cycle

The programme is a rotating cycle, not a weekly calendar. `routines` gains `cycleDay: number | null` (1-based). A `settings.cycleStartDate` anchors it, and today's routine is:

```
templates[((daysElapsed % count) + count) % count]
```

This is the logic from `WorkoutPlan.swift:6-16`, preserved exactly, including its negative-modulo guard for dates before the start.

`cycleDay: null` means a standalone routine outside the cycle — which is what a user-created routine gets by default.

### 2.5 Daily actions

Recurring non-negotiables — the morning stretches, the evening walk — plus extra rest-day ones. New table:

```ts
interface DailyAction extends SystemColumns {
  title: string
  detail: string
  scope: 'daily' | 'restDay'
  sortOrder: number
}
```

Completion is tracked per date in a `dailyActionLogs` table keyed by `(actionId, date)`. Not a streak, not a score — just a checkbox with a date.

### 2.6 Estimated duration

`routines.estimatedMinutes: number | null`, straight from the source.

## 3. Porting the programme

Six routines, 40 exercise slots, 40 distinct names. **Only 9 match the catalog exactly.** The rest split three ways and every one needs review — an automated matcher proposed *Dead Bug → Dead Hang* and *Step-Ups → Pull-Ups*, both wrong.

| Category | Count | Action |
|---|---|---|
| Exact catalog match | 9 | Use directly |
| Alias of a catalog entry | ~19 | Map, then audit every mapping |
| Not in the catalog | ~12 | Add to the catalog with authored muscle data and `tracks` |

Confirmed aliases (reviewed by hand, not by the matcher):

```
Back Squat            -> Barbell High-Bar Squat
Deadlift              -> Barbell Deadlift
Plank                 -> Forearm Plank
Walking Lunge         -> Walking Lunges
Hammer Curl           -> Hammer Curls
Russian Twist         -> Russian Twists
DB Shrugs             -> Shrugs
Face Pulls            -> Cable Face Pulls
Barbell Bent-Over Row -> Bent-Over Barbell Row
Incline DB Press      -> Incline Dumbbell Press
Romanian Deadlift     -> Romanian Deadlift (RDL)
Pallof Press          -> Cable Pallof Press
Leg Press             -> Machine Leg Press
Wall Sit at 45 degrees-> Wall Sit
```

Needing judgement, flagged for the audit gate rather than guessed here: `DB Lateral Raise` (dumbbell, and the catalog's nearest is *Cable* Lateral Raise), `Overhead Tricep Extension` (catalog has *Cable* Tricep Extension), `Hanging Knee Raise` vs *Hanging Leg Raise*, `Calf Raise Single-Leg` vs *Standing Calf Raise*, `DB Single-Arm Row` vs *Dumbbell Row*, `Rear Delt Fly`, `Leg Curl` vs *Lying Hamstring Curl*, and `Barbell or DB Curl` / `Weighted Pull-Ups or Lat Pulldown` which are compound choices and must resolve to one exercise each, with the alternative kept in the note.

Genuinely new, mostly the knee-prehab work that is the most valuable part to preserve: `Eccentric Step-Down`, `Terminal Knee Extension`, `Clamshells with Band`, `Dead Bug`, `Bird Dog`, `Tibialis Anterior Raise`, `Lateral Band Walk`, `Step-Ups`.

**Seeding:** on first run, if `routines` is empty, seed the six. Guarded by a `settings.seededAt` stamp so it never re-seeds over edits, and never resurrects a routine the user deleted.

**Every coaching note is carried verbatim.** They are the reason this content is worth porting.

## 4. Routine editing

- **List** — routines as `Row`s with a load spine from their heaviest exercise's typical load; rest days visibly distinct and unstartable.
- **Create / edit** — name, optional subtitle, kind, estimated minutes, and an ordered exercise list. Each entry: exercise, target sets, rep-target text, optional section, optional note.
- **Reorder** — move up/down buttons, not drag. Drag-and-drop is unreliable one-handed and untestable in Playwright without brittle mouse simulation.
- **Delete** — soft delete with confirm, matching Settings' existing two-step pattern.
- **Start from routine** — creates a workout pre-populated with the routine's exercises and their target sets, each set empty and awaiting entry.

## 5. Exercise picker

Rebuilt as three stacked controls above the list:

1. **Search** — existing substring plus subsequence match, unchanged.
2. **Muscle group filter** — a horizontal row of 7 chips. Monochrome; a selected chip is chalk-on-iron inverted. **Not colour-coded** — a muscle group is not a load.
3. **Equipment filter** — barbell, dumbbell, machine, cable, bodyweight, kettlebell.

`equipment` does not exist on the catalog yet and must be authored for all 118 entries — it was listed in the original spec §4.1 as hand-authored work and deferred.

Then the list, in sections:

- **Recent** — the 8 most recently logged exercises, from real set history. Hidden when there is none.
- **All** — the filtered catalog, grouped by muscle group, **no 60-item cap**. The current cap silently hides 58 of 118 with no indication; virtualisation is not needed at this size.

Each row shows the exercise name, its muscle group in `--text-faint`, and — where history exists — the user's best set as a `WeightDisplay`, which is the one place a load tint belongs here.

**Exercise detail** is deliberately out of scope for this pass. It needs per-exercise history and PR data that Plan 2's logging work produces. Tapping a row picks the exercise, as now.

## 6. What this does not include

Rest timer, last-session pre-fill, PR detection, progression nudge, plate calculator, warm-up generation, supersets, RPE, progress charts, Sheets sync, PWA install, deploy. Unchanged from the original spec's later plans.

## 7. Decisions made without asking

Both are reversible and stated for objection:

1. **Rep targets store text plus optional parsed structure**, rather than forcing everything into numbers or storing text alone. Forcing numbers loses `10 each leg`; text alone blocks the progression nudge from ever working on the plain cases.
2. **Rest days are routines with `kind: 'rest'`**, not calendar annotations. They carry actions and occupy a cycle slot, which makes them part of the plan rather than the absence of one.
