# UI Overhaul — Implementation Plan

**Spec:** [docs/superpowers/specs/2026-05-01-ui-overhaul-design.md](../specs/2026-05-01-ui-overhaul-design.md)
**Execution model:** Program manager (main thread) dispatches subagents in parallel within each wave; sequential audit + fix gate between waves; auto-fix audit findings.

## Wave 1 — Foundation (sequential, main thread)

### 1.1 Write `Fitness tracker/DesignTokens.swift`
- All colors, spacing, radii, typography, shadows, animations per spec §2.

### 1.2 Write `Fitness tracker/Illustrations/IllustrationFramework.swift`
- `ExerciseIllustrationKind` enum: one case per Wave 1 reference (5 cases initially) + 7 archetype cases.
- `ExerciseIllustration` value type that resolves a name to a kind or archetype.
- `ExerciseIllustration.resolve(forName:)` static factory.
- Equipment overlay shapes (Barbell, DumbbellPair, KettlebellOne, CableHandle).
- Figure body shape primitives (head circle, torso line, limb segment) re-usable by all illustrations.
- Documentation block at top with the §3.3 standards table embedded as a comment so future illustration authors see it inline.

### 1.3 Write the 5 reference illustrations
- `Illustrations/ChestIllustrations.swift` → `BenchPressBarbellIllustration: Shape`
- `Illustrations/BackIllustrations.swift` → `PullUpsBodyweightIllustration: Shape`
- `Illustrations/LegsIllustrations.swift` → `SquatBarbellHighBarIllustration: Shape`
- `Illustrations/ShoulderIllustrations.swift` → `DumbbellLateralRaiseIllustration: Shape`
- `Illustrations/CoreIllustrations.swift` → `ForearmPlankIllustration: Shape`
- Each uses the framework primitives so the visual style is shared.

### 1.4 Write `Fitness tracker/Illustrations/FallbackIllustrations.swift`
- 7 archetype illustrations covering all `MuscleGroup` cases.

### 1.5 Write `Fitness tracker/Components/ExerciseIcon.swift`
- The badge view rendering an illustration in tinted gradient background.

### 1.6 Wave 1 audit (subagent)
- Dispatch code-reviewer agent against the Wave 1 files using §7 audit checklist.
- For each finding, dispatch a fix-agent.
- Re-audit until clean.

---

## Wave 2A — Shared component extraction (sequential, main thread)

Extract from `MainApp.swift`:
- `IOSCard`, `IOSRow`, `IconBadge`, `PageHeader`, `SectionHeader`
- `BodyDiagramView` + `BodySideCanvas` + `Muscle` rect logic
- `RadarChartView`, `PlateCalculatorView`, `ProgressDetailView`

Into `Fitness tracker/Components/DesignSystemViews.swift`. While moving, refactor each to consume `DesignTokens` (replace hardcoded constants).

Then remove these declarations from `MainApp.swift`.

Project must compile after 2A.

---

## Wave 2B — Parallel tab redesigns (5 agents in parallel)

Dispatched in a single message with 5 Agent tool calls:

1. **today-redesign-agent** → `Views/TodayView.swift`
2. **history-redesign-agent** → `Views/HistoryView.swift`
3. **routines-redesign-agent** → `Views/RoutinesView.swift`
4. **profile-redesign-agent** → `Views/ProfileView.swift`
5. **logging-redesign-agent** → `Views/WorkoutLoggingView.swift`

Each agent gets the spec, a list of files it MUST NOT touch, the §4 brief for its tab, and the §5 perf fixes that apply to it.

---

## Wave 2C — MainApp cleanup (sequential, main thread)

1. Read each new `Views/*.swift` file. Verify:
   - It declares the expected struct.
   - It only references types that exist (DesignTokens, Illustrations, Components, Models).
2. In a single edit pass on `MainApp.swift`:
   - Delete migrated declarations.
   - Update `ContentView` to use renamed types (`HistoryView`, `RoutinesView`, `ProfileView`).
3. Verify `MainApp.swift` ≤ 800 lines.

---

## Wave 2 audit (subagent)
- Dispatch code-reviewer agent on §7 "After Wave 2" checklist.
- Auto-fix findings.

---

## Wave 3 — Parallel illustration batches (7 agents)

Dispatched in single message with 7 Agent tool calls:

1. **chest-illustration-agent** → fill out `ChestIllustrations.swift` (~14 remaining)
2. **back-illustration-agent** → fill out `BackIllustrations.swift` (~14)
3. **legs-illustration-agent** → fill out `LegsIllustrations.swift` (~24)
4. **shoulder-illustration-agent** → fill out `ShoulderIllustrations.swift` (~15)
5. **arm-illustration-agent** → create `ArmIllustrations.swift` (19)
6. **core-illustration-agent** → fill out `CoreIllustrations.swift` (~15)
7. **fullbody-illustration-agent** → create `FullBodyIllustrations.swift` (8)

Each agent receives: full spec, the §3.3 drawing standards, the 5 reference illustrations as authoritative templates, the list of exercise names from `ExerciseDatabase` they must cover, the framework primitives available.

After all finish, integration step: PM updates `IllustrationFramework.swift` `ExerciseIllustrationKind` enum with all new cases.

---

## Wave 3 audit (subagent)
- Dispatch illustration-consistency-audit agent (custom prompt — compares each new illustration against §3.3 standards and reference templates).
- Auto-fix findings via per-illustration fix-agents.

---

## Wave 4 — Polish + final audit (sequential, main thread)

1. Apply remaining §5 perf fixes (those that touch MainApp.swift, AppServices.swift).
2. Verify motion: spring animations on appearance, no ambient motion.
3. Visual walkthrough (read-through) of every screen via diff inspection.
4. Final code-reviewer dispatch on the entire delta.
5. Auto-fix.

---

## Final report
- Summary of what shipped.
- Audit findings + how each was addressed.
- Anything not done + why.
- Build instructions for user (Mac required).
