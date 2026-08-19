# START HERE

**Last updated:** 2026-08-14
**State:** Plans 1, 1b, 2a and 2b all **complete and merged to `main`**. **273 unit tests, 76 e2e, `tsc --noEmit &&
vite build` clean.**
**Next action:** Plan 2c (the logging loop — rest timer, last-session pre-fill, PR detection, progression nudge,
plate maths). **Read [`PLAN2B-COMPLETE.md`](PLAN2B-COMPLETE.md) and [`PLAN2A-COMPLETE.md`](PLAN2A-COMPLETE.md)
first** — between them they carry three user rulings that override plan text, the follow-up list in value order,
and the lessons both plans paid for.

> **The app has never run on iOS Safari**, which is the actual target device — everything has been measured in
> Chromium. `PLAN2B-COMPLETE.md` follow-up 1 names the specific risks and is the checklist for a real-device
> session. Do that before Plan 4.

This is the single entry point. There are several documents in this folder and two of them are obsolete — read this one first.

---

## 1. What this project is

A personal gym training log for one user (Anup), migrating **off** an unbuildable SwiftUI iOS app **to** a local-first web app that syncs to Google Sheets.

**Why the migration happened:** the Swift app is ~12,300 lines that **has never once been compiled**. The user develops on Windows with no Mac, so every change was a blind static edit. Its own final audit said *"I would click Build with confidence on a Mac"* — a guess, not a build. The blocker was never code complexity; it was the absence of a feedback loop. The web version can be run and tested on Windows on every change.

**Architecture:** static PWA (Vite + React 19 + TypeScript), Dexie/IndexedDB as the source of truth on each device, a small Apps Script Web App bound to a Google Sheet for sync. The Sheet is a readable mirror, not the database.

**Config:** Google account `<your-google-account>` (a personal account, deliberately not the work one — Workspace admins often block Apps Script). Sheet ID `<SHEET_ID>`. **Both real values live in `.env.local`, which is gitignored — never commit them, this repo is public.** **No Google access from these sessions** — the connectors are unauthorised, so anything touching the Sheet must be code the user runs.

## 2. Run it

```
cd "c:\Users\a.khisti\Desktop\Fitness tracker"
npm run dev              # http://localhost:5173
npm run dev -- --host    # then open the printed LAN address on a phone
npm test                 # 273 unit tests (vitest)
npm run test:e2e         # 76 browser flows (Playwright, chromium only — no webkit project)
npm run build            # tsc --noEmit && vite build
```

## 3. Read in this order

| Document | Status |
|---|---|
| **This file** | Current |
| [`specs/2026-08-04-web-app-migration-design.md`](specs/2026-08-04-web-app-migration-design.md) | Current — the product spec. **§4.3–4.4 are superseded** by the routines spec below. |
| [`specs/2026-08-05-design-contract.md`](specs/2026-08-05-design-contract.md) | Current and **binding** — the visual system |
| [`specs/2026-08-06-routines-and-picker-design.md`](specs/2026-08-06-routines-and-picker-design.md) | Current — corrected routines model, and the picker design |
| [`PLAN1-COMPLETE.md`](PLAN1-COMPLETE.md) | Done — foundation, and its follow-up list |
| [`PLAN1B-COMPLETE.md`](PLAN1B-COMPLETE.md) | Done — app shell and design, and its follow-up list |
| [`PLAN2B-COMPLETE.md`](PLAN2B-COMPLETE.md) | **Done — read this first of the two.** Notes in the workout, the picker, equipment, cycle anchoring; follow-ups and lessons |
| [`PLAN2A-COMPLETE.md`](PLAN2A-COMPLETE.md) | **Done — read this before touching routines.** Three user rulings that still override plan text, plus its follow-up list |
| [`plans/2026-08-06-plan2a-routines.md`](plans/2026-08-06-plan2a-routines.md) | Done — the plan itself; superseded in three places by the rulings above |
| `HANDOFF.md`, `FINAL_REPORT.md` | **OBSOLETE.** Swift-era. They tell you to build on a Mac. Ignore. |

## 4. What works today

Six screens, tab navigation, a full logging loop, and the user's authored 6-day programme driving the cycle.

- **Today** — the cycle's routine for today (title, subtitle, estimated minutes, its daily actions) with a
  named start-from-routine control, plus start/resume a free-lift workout and the 5 most recent sessions with
  load spines. A rest day shows its own title and rest-day actions with no start control. No cycle anchor yet
  (fresh install, or after "Delete all data") is an honest absence, not a placeholder card.
- **Workout** — add exercises, log sets, finish. Set rows adapt to the exercise: a bench press asks kg+reps, a plank
  asks seconds only, a farmer's walk asks both. Started from a routine, each exercise shows its **authored rep target
  and coaching note verbatim** — the notes are on screen at the moment they matter
- **Exercise picker** — search (substring + subsequence, so `bnch` finds the bench press), muscle-group and equipment
  filter chips, the 8 most recently logged exercises, your best set per exercise, and **all 130 exercises** with no cap
- **Routines** — the seeded six-day programme (Lower A/B, Upper A/B, two Rest days), each row tinted by its
  own heaviest logged working weight. Create, edit (name/subtitle/kind/minutes, exercises, sections, reorder),
  and delete, all with a working two-step confirm
- **History** — month grid with load-coloured dots, session list
- **Progress** — sessions, total volume, heaviest lift; an empty state below 3 sessions
- **Settings** — read-only values, plus a working "Delete all data" that reaches every table this app writes
  (workouts, sets, routines, routine exercises, daily actions and their logs) and re-seeds the programme
  cleanly on the next reload — the app's one escape hatch, reachable even from a crashed screen

118-exercise catalog with muscle data extracted from the Swift source. Everything persists across reload. Works offline. No sync yet.

## 5. The design system, in one paragraph

**"Iron & Chalk". Colour means load and nothing else.** Competition plate colours (25 kg red, 20 kg blue, 15 kg yellow, 10 kg green, 5 kg white) tint every weight by the heaviest plate its load needs, so a 140 kg squat reads red and a 60 kg press reads blue with no legend to learn. Everything else — buttons, tabs, chrome, text — is monochrome chalk on cool iron greys. Two rules learned by building it: **editable numbers are chalk, displayed numbers are tinted** (colouring an input reads as a validation error); and **a load tint applies only to a weight that could sit on a bar**, never to an aggregate or count (total volume was briefly tinted, and since `loadTier(1220)` is 600 kg per side, *any* total was permanently red — colour that never varies is decoration).

The signature element is the **load spine**: a 3 px rule down the left edge of every session row, coloured by its tier, opacity by its volume.

## 6. How work is run here

The user's standing preference, and it has earned its cost repeatedly:

**Program-manager model.** Break work into a written plan. Dispatch one subagent per task with a crisp brief and explicit boundaries. Gate each task on a review. **Verify every agent finding against the actual code before accepting it** — reviewers have been wrong, and so have I.

Use `superpowers:subagent-driven-development`. Keep a ledger at `.superpowers/sdd/<plan-basename>/progress.md` — it is the recovery map if context is lost.

**Parallel work:** five screens were built concurrently in Plan 1b and it worked, but only because each agent was boxed to its own files with **no builds and no commits** (concurrent `vite build` writes and git index locks collide). Integration was a separate single pass.

## 7. Lessons that cost real time — do not relearn these

**Reviews catch code defects. Only measurement catches design defects.** The load spine — the signature element of the entire design — shipped rendering at **zero height** and passed a clean static audit, because its CSS used correct tokens and its logic was right. `height: 100%` on a flex child whose parent has only `min-height` collapses to 0, and setting an explicit height also cancels the `align-self: stretch` that would have saved it. Only `getBoundingClientRect()` exposed it.

**Non-auto-waiting Playwright reads lie.** `.count()`, `.inputValue()`, `.isEnabled()`, `.isDisabled()`, `.textContent()` sample the DOM before React renders. They produced **five or six confident false bug reports** in this project. Always use `expect(locator).toHaveCount()` / `toHaveValue()` / `toBeDisabled()`, and assert a settled count before `.nth()`/`.first()`/`.last()`. Never `waitForTimeout`.

**A green test can hide a live bug.** The first fix for the double-tap-creates-two-workouts bug passed its tests and did not work — the tests awaited the two calls sequentially, which is the case that never happens when you tap a button twice. Only genuinely overlapping calls (`Promise.all`) exposed it. The real fix was a Dexie transaction.

**Per-task audit gates cannot see a surface nobody was assigned.** `ExercisePicker` still spanned a 1900 px monitor after the whole design pass, because no task owned that file and the 320 px responsive test structurally cannot catch it (at 320 px the viewport and the app column are the same width). Before a parallel run, enumerate every visible file and give each an owner.

**Boolean fields cannot be IndexedDB indexes.** `where('deleted')` throws `DataError`. Index `updatedAt` (a number) instead and filter booleans in memory.

**`crypto.randomUUID` is secure-context only.** Undefined over plain HTTP to a LAN address — which is exactly how the app is reached from a phone. It shipped silently dead there; `newId()` now falls back to `crypto.getRandomValues`.

**Guard `tracksFor`.** It throws on an unknown exercise id. Always resolve with `exerciseById` first, or a render blanks the screen.

**Never bypass the engines.** Two screens hand-rolled `weight * reps` instead of `setVolumeKg`, losing its sign and NaN guards and reintroducing a bug class already fixed. All volume goes through `setVolumeKg`; all tinting through `loadTier`/`loadTierVar`/`WeightDisplay`.

## 8. Fix these early in Plan 2

Highest value first. Full lists are in the two `*-COMPLETE.md` files.

1. **`WorkoutScreen`'s sticky header double-counts the safe-area inset.** A regression from Plan 1b's own fix wave: `padding-top: env(safe-area-inset-top)` was centralised onto `.column` while the header's `max(var(--space-4), env(...))` override was deleted, so the two now add instead of being maxed. Invisible at `env()=0`, so desktop measurement missed it; on a notched phone the header has ~16 px of dead space. `index.html` sets `viewport-fit=cover`, so it shows in mobile Safari today. **One line.**
2. **Three implementations of "heaviest weight"** with three different guard sets, across Today, History and Progress. They agree only by luck. Extract one `sessionStats(sets)` helper. This is exactly how the duplicated volume bug got in.
3. **`Row` has no `testId` prop**, so `session-item` sits on a wrapper `<li>` and the spine regression test measures that wrapper as a proxy. Add padding to the `<li>` and the test fails with the spine perfectly healthy. Same gap already fixed once for `Button`.
4. **History's session rows have no testid**, so nothing verifies a logged session actually appears there.
5. **`createWorkout`'s at-most-one-active guarantee is local only** — nothing reconciles a second active workout arriving from a Sheets pull. Matters in Plan 4.
6. Editing a completed set is blocked outright (inputs `disabled`) to guarantee a completed set always has its required fields. Plan 2 should allow editing and **un-complete the set when an edit invalidates it** — which needs `useActiveWorkout` to expose `refresh` so the row visibly un-ticks. Ship together with `SetRow`'s local-state-never-resyncs issue.

## 9. Roadmap

- **Plan 2a — Routines.** Done. Ported the user's authored 6-day programme, fixed the data model, built create/edit/reorder/delete, wired Today to the cycle, added daily actions.
- **Plan 2b — Exercise picker, and notes in the workout.** Done. See [`PLAN2B-COMPLETE.md`](PLAN2B-COMPLETE.md).
- **Plan 2c — The in-set loop.** ← next. Editable bar weight/plates/rest default + the 16px input floor, last-session pre-fill, rest timer, PR detection, plate maths. Plan: [`plans/2026-08-14-plan2c-logging-loop.md`](plans/2026-08-14-plan2c-logging-loop.md).
- **Plan 2d — The smart layer.** `defaultIncrement` and `isUnilateral` authored across the catalog (audit gate), progression nudge, warm-up generation, supersets, RPE. **The nudge cannot be built before `defaultIncrement` exists** — spec §5.2 requires rounding to an achievable plate loading using a per-exercise increment. The roadmap originally packed all of this into 2c; it is eight features across a settings expansion, two hand-authored data fields, five engines and a schema change, so it was split.
- **Plan 3 — Depth.** Routine building refinements, History month navigation, Progress charts.
- **Plan 4 — Sync and ship.** Apps Script endpoint, Sheets sync, PWA install, deploy to Cloudflare Pages. See the original spec §7, and its four documented forward risks in `PLAN1-COMPLETE.md`.

## 10. Two open items for the user

- **The Google Sheet is still shared "anyone with the link."** Nothing needs it shared — the Apps Script will run as the owner. Worth setting to Restricted.
- **No git remote is configured.** A GitHub or Cloudflare account will be needed for Plan 4's hosting anyway; adding it earlier also gives an off-machine backup.

## 11. Known gaps that are deliberate, not bugs

Do not "fix" these without asking:

- **Progress shows no chart below 3 sessions.** A line chart with two points misrepresents what the app knows. An e2e test enforces this.
- **Routines' "New routine" button is live** — Plan 2a shipped create/edit/reorder/delete.
- **Settings' units, bar weight and version are read-only rows**, styled so they do not look like controls, because they are hardcoded defaults.
- **No exercise illustrations or demo videos.** The user explicitly dropped the Swift app's 125 illustrations and 118 videos. Do not resurrect them.
- **Apple Health / step counting is gone.** No web equivalent exists.
- **The rest timer will be foreground-only.** iOS has no locally scheduled notification, and a background alert would need a real push server, which the Apps Script backend cannot be. See the original spec §8.1.
