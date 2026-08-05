> **⚠️ SUPERSEDED — do not follow this document.** It describes the SwiftUI iOS app,
> which is no longer the development target. The project migrated to a local-first
> web app on 2026-08-04; the Swift sources are parked unmodified in `legacy-ios/`.
> Start from [`PLAN1-COMPLETE.md`](PLAN1-COMPLETE.md) instead. In particular, ignore
> the "build on a Mac" instructions below — the whole reason for the migration is
> that the Mac was never available and this code was never once compiled.

# UI Overhaul — Handoff (read this first if resuming)

**Last updated:** 2026-05-03, **work complete — see [FINAL_REPORT.md](FINAL_REPORT.md)**.

> The full UI overhaul shipped clean: Wave 1 foundation, Wave 2 (5 parallel tab redesigns + cleanup), Wave 3 (7 parallel illustration batches + integration), Wave 3 audit fixes, Wave 4 final integration audit — all green. 0 BLOCKERs / 0 MAJORs in the final audit. Final-audit verdict: "I would click Build with confidence on a Mac." This handoff document is now historical; the live state is in `FINAL_REPORT.md`.

---

## (Historical) Wave-by-wave checkpoint, mostly for archival

If you're a fresh session opening this project: read **this file first**, then the spec at `specs/2026-05-01-ui-overhaul-design.md`, then the plan at `plans/2026-05-01-ui-overhaul-plan.md`. After that you have full context to continue.

---

## Where we are right now

**Wave 1 — Foundation: DONE ✅**
Wrote 9 new files. Audit ran twice (initial + re-verify). All BLOCKER and MAJOR findings fixed. 1 minor partial (#9 doc), 1 minor not-fixed at audit time but addressed in follow-up sweep (`barbell()` plate-tint param). Files:
- `Fitness tracker/DesignTokens.swift`
- `Fitness tracker/Illustrations/IllustrationFramework.swift`
- `Fitness tracker/Illustrations/ChestIllustrations.swift` (1 reference: `benchPressBarbell`)
- `Fitness tracker/Illustrations/BackIllustrations.swift` (1 reference: `pullUpsBodyweight`)
- `Fitness tracker/Illustrations/LegsIllustrations.swift` (1 reference: `squatBarbellHighBar`)
- `Fitness tracker/Illustrations/ShoulderIllustrations.swift` (1 reference: `dumbbellLateralRaise`)
- `Fitness tracker/Illustrations/CoreIllustrations.swift` (1 reference: `forearmPlank`)
- `Fitness tracker/Illustrations/FallbackIllustrations.swift` (7 archetypes covering all `MuscleGroup` cases)
- `Fitness tracker/Components/ExerciseIcon.swift` (`ExerciseIcon`, `ActivityIcon`, `WorkoutFocusIcon`)

**Wave 2A — Shared components extracted: DONE ✅**
- `Fitness tracker/Components/DesignSystemViews.swift` written. Contains migrated + refactored `PageHeader`, `SectionHeader`, `IOSCard`, `IconBadge`, `IOSRow`, new `ExerciseRow`, `BodyDiagramView`+`BodySideCanvas`, `PlateCalculatorView`, `RadarChartView`, `ProgressDetailView`. All consume DesignTokens.
- The originals in `MainApp.swift` are still there — they get deleted in Wave 2C cleanup.

**Wave 2B — 5 parallel tab redesign agents: DONE ✅**
All 5 files written to `Fitness tracker/Views/`:
- `TodayView.swift` (798 lines)
- `HistoryView.swift` (432 lines)
- `RoutinesView.swift` (624 lines)
- `ProfileView.swift` (842 lines)
- `WorkoutLoggingView.swift` (1279 lines)

**Wave 2C — MainApp cleanup: DONE ✅**
- `MainApp.swift` trimmed to 105 lines (FitnessApp + ContentView + ToastManager only). All migrated views deleted; FitnessUI enum and Color(hex:) extension removed (no callers remained). Tab references updated to use renamed types (`HistoryView`, `RoutinesView`, `ProfileView`). Tab tint = `DesignTokens.Muscle.chest`.
- Cross-tab call signatures verified to match.

**Wave 2 audit — DONE ✅ (2 MAJOR + 4 MINOR)**
- MAJOR #1: `BodySideCanvas.muscleRects` not memoized → FIXED. Replaced per-render switch with `private static let unitRects: [Muscle: [CGRect]]` + `scaledRect(_:size:expand:)` helper.
- MAJOR #2: `TodayView.refreshTodaysFilters` only triggered on `.count` change, missed in-place edits → FIXED. Changed `.onChange(of: workoutStore.sessions.count)` to `.onChange(of: workoutStore.sessions)` (and same for activities). Both types are `Hashable` so Array-Equatable works.
- MINOR #3: 8 off-token corner radii (4, 5, 6, 9, 10, 18, 22) — STILL TODO. Add `Radius.xs = 6`, `Radius.avatar = 18`, `Radius.hero = 22` tokens and route call sites. Specific sites:
  - `Views/ProfileView.swift:152` (cornerRadius: 18 — avatar)
  - `Views/ProfileView.swift:747` (cornerRadius: 9 — history-row badge)
  - `Views/TodayView.swift:383` (cornerRadius: 10 — overflow chip)
  - `Views/WorkoutLoggingView.swift:332,908` (cornerRadius: 4, 5 — PR pills, unify these)
  - `Views/WorkoutLoggingView.swift:1173,1181` (cornerRadius: 22 — activity tile)
  - `Components/DesignSystemViews.swift:92` (cornerRadius: 9 — IconBadge)
  - `Components/DesignSystemViews.swift:622` (cornerRadius: 6 — trendBadge)
- MINOR #4: 2 raw `LinearGradient(colors:[…])` → STILL TODO. Add `LinearGradient.areaFade(_:)` (vertical) and `LinearGradient.rowProgress(_:)` (horizontal) helpers in DesignTokens.swift, route 2 sites (`Views/ProfileView.swift:700-704` and `Views/WorkoutLoggingView.swift:366-370`).
- MINOR #5: HistoryView day-list filter computed per render — DEFERRED to Wave 4.
- MINOR #6: Activity-type SF Symbol selector — non-issue, just add comment.

**Wave 3 — illustration batches: 7/7 DONE ✅**

Function counts per file (target 16 / 16 / 24 / 16 / 16 / 19+ / 11+ — first column is reference + new):

| Batch | File | Status | Funcs |
|---|---|---|---|
| Chest | `ChestIllustrations.swift` | ✅ | 16 (1 ref + 15) |
| Back | `BackIllustrations.swift` | ✅ | 16 (1 ref + 15) |
| Legs | `LegsIllustrations.swift` | ✅ | 24 (1 ref + 23) |
| Shoulders | `ShoulderIllustrations.swift` | ✅ | 16 (1 ref + 15) |
| Core | `CoreIllustrations.swift` | ✅ | 16 (1 ref + 15) |
| Arms | `ArmIllustrations.swift` | ✅ | 19 (NEW file) |
| Full Body | `FullBodyIllustrations.swift` | ✅ | 11 (NEW file) |

Total: 113 new bespoke illustrations + 5 Wave 1 references + 7 muscle-group archetypes = **125 illustrations** covering all 118 catalog exercises with aliases.

Note on round 1: Core/Arms/Full Body agents timed out on the first dispatch (long idle after producing partial output). All three were re-dispatched with tighter prompts on 2026-05-03 and completed successfully.

**Wave 3 PM integration — DONE ✅**
- `ExerciseIllustrationKind` enum extended with 113 new cases (organized by muscle group). All 125 cases declared.
- `draw(in:tint:)` switch updated with 125 arms (compiler enforces exhaustiveness).
- `IllustrationCatalog.nameToKind` updated with 118+ name → kind mappings covering every `ExerciseDatabase.all` entry plus common aliases from `ExerciseMetadataResolver.aliases`.

**Wave 3 audit — PENDING ⏳**
Custom code-reviewer prompt comparing each new illustration against §3.3 standards and the 5 Wave 1 references. Prompt template in `plans/2026-05-01-wave3-dispatch-prompts.md` (final section). Auto-fix per illustration.

**Wave 4 — Polish + final audit: PENDING ⏳**
- Wave 2 minor fixes (radii tokens + gradient helpers — see MINOR #3, #4 above).
- Wave 2 deferred fix (HistoryView filter memoization — MINOR #5).
- §5 perf fixes that touch existing files (e.g. `ExerciseMetadataResolver.metadata` could build a single `[String: ExerciseDefinition]` lookup at type-init).
- Final code-reviewer dispatch on the entire delta. Auto-fix.

**Final report — PENDING ⏳**
Summary to user: what shipped, audit findings + how each was addressed, any flagged-for-follow-up, build instructions (Mac required).

---

## Open audit findings still to act on

None blocking. All Wave 1 BLOCKER and MAJOR fixes verified. Minor doc-comment polish on `barbell()` / `dumbbell()` length defaults could still be tightened in a Wave 4 sweep — not blocking.

---

## Key constraints to remember

- **User is on Windows; cannot build/run Xcode.** All correctness checks are static (read code, grep, audit by reading). The user builds on Mac after handoff.
- **Project uses `PBXFileSystemSynchronizedRootGroup` for `Fitness tracker/` folder** — new files dropped there auto-sync, no `project.pbxproj` edits needed.
- **No new external dependencies.** Already-imported: `SwiftUI`, `Combine`, `HealthKit`, `Charts`, `UIKit`.
- **The legacy `FitnessUI` enum in `MainApp.swift` is still there during the transition.** Do NOT delete it until Wave 4 explicitly verifies all callers have moved to DesignTokens. Prematurely deleting it will break the unmigrated parts of MainApp.swift.
- **No SF Symbols for exercises.** Use `ExerciseIcon` everywhere an exercise is depicted.

---

## How to resume

1. Read this file.
2. Read the spec (`specs/2026-05-01-ui-overhaul-design.md`) and plan (`plans/2026-05-01-ui-overhaul-plan.md`).
3. Check Wave 2B agent statuses. If any haven't finished, send a SendMessage to its agent ID, or if it's been too long, dispatch a new agent with the same prompt.
4. Once all 5 Wave 2B files exist in `Fitness tracker/Views/`, proceed with Wave 2C cleanup.
5. Continue through the wave sequence above.

The plan doc has the agent dispatch templates. The catalog doc has the Wave 3 contracts.
