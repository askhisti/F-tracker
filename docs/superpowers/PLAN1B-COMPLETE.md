> **Entry point:** read [`START-HERE.md`](START-HERE.md) first — it carries current state, the next action, and the lessons worth not relearning.

# Plan 1b Complete — App Shell & Design Pass

**Date:** 2026-08-05
**Branch:** `feat/app-shell-design` (9 commits)
**Status:** All tasks complete. Three audit gates passed. Cross-screen audit run, its findings fixed, one item parked with a ruling.

**Design contract:** [`specs/2026-08-05-design-contract.md`](specs/2026-08-05-design-contract.md)
**Plan:** [`plans/2026-08-05-plan1b-app-shell-design.md`](plans/2026-08-05-plan1b-app-shell-design.md)
**Preceded by:** [`PLAN1-COMPLETE.md`](PLAN1-COMPLETE.md)

---

## What changed

Plan 1 delivered a working logging loop on two screens that looked like an unstyled prototype and stretched edge-to-edge on a desktop browser. Plan 1b makes it an app.

```
npm run dev              # http://localhost:5173
npm run dev -- --host    # then open the LAN address on your phone
npm test                 # 93 unit tests
npm run test:e2e         # 13 browser flows
npm run build            # clean, ~99 kB gzipped
```

| Delivered | Detail |
|---|---|
| Six screens | Today, Workout, Routines, History, Progress, Settings |
| Five-tab navigation | Monochrome, hand-drawn SVG icons, no icon library. Deliberately **hidden during a workout** so you can't navigate away mid-set. |
| Layout fixed | Single centred 480 px column with hairline edges; darker surround on desktop. No horizontal scroll at 320 px. |
| New design system | "Iron & Chalk" — chalk-white type on cool iron greys. 43 tokens, zero raw hex outside `tokens.css`. |
| The colour system | Competition plate colours (25 kg red, 20 kg blue, 15 kg yellow, 10 kg green, 5 kg white) tint every weight by the heaviest plate its load needs. **Nothing else in the app is coloured.** |
| The load spine | A 3 px rule on every session row, coloured by its tier, opacity by its volume. Scan a month and the hard weeks are visibly hot. |
| Working delete | Settings' "Delete all data" with a two-step confirm — the first production caller of `softDelete`. |

## The design bet, and why

Colour means load, and nothing else. That's the one risk this direction takes.

Plate colours are an international standard every serious lifter already reads without thinking, so a 140 kg squat reads red and a 60 kg press reads blue with no legend to learn. The discipline that makes it work is that **buttons, tabs and chrome are monochrome** — the old full-width red button was red because red was the accent, not because anything was heavy, and it communicated nothing.

Two refinements came out of building it, both now in the contract:

- **Editable numbers are chalk; displayed numbers are tinted.** Colouring a weight `<input>` reads as a validation error, and the row's spine already carries the tier.
- **A load tint applies only to a weight that could sit on a bar** — a set's weight, a session's heaviest lift, a PR. Never to an aggregate. Total volume was briefly tinted, and since `loadTier(1220)` computes 600 kg per side, *any* total was permanently red. Colour that never varies is decoration, and it teaches you the system is meaningless.

## Honest emptiness

No screen shows data that isn't real. Where a feature isn't built, the screen says so:

- **Progress** shows an empty state below three logged sessions rather than a chart with two points.
- **Routines** shows a disabled button that explains why, not a working-looking one that does nothing.
- **Settings** shows read-only rows for values that are currently hardcoded, styled so they don't look like controls.

An e2e test enforces the Progress rule, so a future change can't quietly start fabricating a trend.

---

## Follow-ups, with owners

### Fix first in Plan 2

| Item | Why |
|---|---|
| **`WorkoutScreen`'s sticky header double-counts the safe-area inset** | A regression from this pass's own fix wave. `padding-top: env(safe-area-inset-top)` was centralised onto `.column` while the header's `max(var(--space-4), env(...))` override was deleted, so the two now add instead of being maxed. Invisible at `env()=0`, which is why desktop measurement missed it; on a notched phone the header gains ~16 px of dead space. `index.html` sets `viewport-fit=cover`, so it shows in mobile Safari today, not only after PWA install. One line. |
| Three implementations of "heaviest weight" | Today, History and Progress each compute it with different guards. They agree today only because the repo already filters deleted rows and `loadTier` normalises non-positives. This is exactly how the duplicated volume bug got in. Extract one `sessionStats(sets)` helper. |
| `Row` has no `testId` prop | So `session-item` sits on a wrapper `<li>`, and the spine regression test measures that wrapper as a proxy for the row. Add padding to the `<li>` and the test fails with the spine perfectly healthy. Same gap that was already fixed once for `Button`. |
| History's session rows have no testid | Nothing can address them, so no test verifies a logged session actually appears in History or that a calendar dot is drawn. |
| Header→content gap varies | 24 px on Today and History, 16 px on Progress and Settings, 32 px on Routines by accident. Pick one. |

### Deferred

- No spine on exercise block headings in the workout screen, so mid-workout you can't scan which exercise is the heavy one. Contract §5 asks for it.
- No screen cross-fade on tab change. Contract §8 specifies `--dur-slow`; the indicator slides on `--dur-fast` and content swaps instantly.
- Uncalled exports: `tracksFor`, `estimated1RM`, `sessionDurationSeconds`, `Row.onClick`, `Card.muted`, `WeightDisplay`'s `hero` size. Note `sessionDurationSeconds` being uncalled means a plank's logged 60 s is stored and never displayed outside its own input.
- `RoutinesScreen.module.css`'s `.screen` is an empty rule the bundler strips, so Routines renders a class matching nothing.
- Settings hardcodes the bar weight (`20 kg`) and version (`0.1.0`) rather than reading `DEFAULT_BAR_KG` and `package.json`. True today, silently wrong at the next change.
- `ProgressScreen` reuses the class name `.sessionCount` for the total-volume figure.
- `ExercisePicker` still caps at 60 of 118 exercises when browsing without typing, with no indication.

---

## What the review gates caught, and what they couldn't

Five agents built five screens in parallel against one written contract. The contract held on the things it specified — one colour system with a single entry point that nothing bypassed, zero raw hex, zero dangling tokens, no invented data anywhere. What drifted was what it *didn't* specify: the outer 16 px of each screen.

Two defects are worth recording because they show the limits of each check:

**The load spine — the signature element of the whole design — shipped rendering at zero height and passed a clean static audit.** `height: 100%` on a flex child whose parent has only `min-height` resolves against an indefinite height and collapses to 0, and setting an explicit height also cancels the `align-self: stretch` that would have saved it. The CSS used correct tokens and the logic was right, so nothing in review could see it. Only measuring the rendered box exposed it. There is now a test asserting the spine's real height.

**The exercise picker escaped the app column entirely** — `position: fixed` spanning 1900 px, reproducing the exact full-width slab this whole pass existed to eliminate. It survived because no task owned `ExercisePicker`, and the 320 px responsive test structurally cannot catch it: at 320 px the viewport and the column are the same width.

The pattern behind both, and behind the two deferred contract clauses: **per-task audit gates cannot see a surface nobody was assigned.** For the next parallel run, enumerate every file that will be visible and assign each one an owner.

Also worth naming: eyeballing screenshots produced five or six false alarms in this pass — calendar day numbers that looked tinted, active-tab styling that looked split across two tabs — every one dismissed by measurement. Measuring was right every time; looking was not.
