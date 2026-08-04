# Fitness Tracker — Full UI Overhaul

**Status:** Approved (verbal, 2026-05-01) — execution authorised to proceed autonomously with audit gates between waves.
**Goal:** Replace amateur-feeling UI with a polished design inspired by Apple Health (structure, restraint) and Hevy (color energy, exercise iconography). Deliver bespoke illustrated icons for every exercise, fix lag, and apply a consistent design system across every screen.

This document is **the contract** that subagents follow during parallel execution. Sections marked **[STANDARD]** are non-negotiable rules — agents must obey verbatim. Sections marked **[BRIEF]** describe intent; agents have judgement room within them.

---

## 1. Design Principles **[STANDARD]**

1. **Apple Health structure, Hevy color energy.** Spacing, typographic restraint, separator weight, and information density follow Apple Health. Color saturation, gradient badges, and exercise iconography follow Hevy.
2. **Color carries meaning, never decoration.** Every accent color codes either a muscle group, an activity type, or a state (success/warning/PR). Don't use accent color for ornamentation.
3. **Icons are the visual hero.** Big illustrated badges drive recognition. Surrounding chrome stays quiet so badges read first.
4. **Light + dark first-class.** Every color, gradient, shadow, and stroke is verified in both modes. Both modes ship together; neither is an afterthought.
5. **No SF Symbols inside an exercise context.** Once the new system ships, an exercise in any view (list, detail, history, picker, summary) renders an `ExerciseIllustration`. SF Symbols may still be used for *non-exercise* UI (chevrons, system actions, tab bar, settings rows).
6. **Performance is part of the design.** Every view must be profiled for redraw scope; no view rebuilds the whole tree when one cell changes.
7. **Motion is restrained.** Spring animations on appearance and selection, not constant ambient motion. No looping animations except the workout timer.
8. **Accessibility is non-negotiable.** Every illustration has a meaningful `accessibilityLabel`. All text/background pairs hit WCAG AA contrast (4.5:1 for body text, 3:1 for large/icon).

---

## 2. Design Tokens **[STANDARD]**

A new file `Fitness tracker/DesignTokens.swift` is the single source of truth. No view re-defines colors, spacing, or radii locally. The existing `FitnessUI` enum stays for backward compat but is reduced to a thin re-export of `DesignTokens` so existing call sites keep working during migration.

### 2.1 Colors

```
// Muscle group palette (used for illustration tints, badges, charts)
muscle.chest       = #2F7BE4 / #4A95F5    (light / dark)
muscle.back        = #E68A00 / #FFA526
muscle.legs        = #D6314F / #FF4F70
muscle.shoulders   = #A845E0 / #C77AF5
muscle.arms        = #00A642 / #28C760
muscle.core        = #E0B400 / #FFD03A
muscle.fullBody    = #5A6470 / #8A92A0

// Activity palette
activity.hike      = #E68A00 / #FFA526   (same family as back, distinct hue planned via gradient)
activity.cycling   = #00A642 / #28C760
activity.bouldering= #D6314F / #FF4F70
activity.swimming  = #2F7BE4 / #4A95F5
activity.yoga      = #A845E0 / #C77AF5
activity.spinning  = #E0B400 / #FFD03A
activity.sauna     = #D6314F / #FF4F70
activity.massage   = #2F7BE4 / #4A95F5

// State palette
state.success      = #1FA855 / #2DC766
state.warning      = #E0B400 / #FFD03A
state.danger       = #D6314F / #FF4F70
state.pr           = #FFB800 / #FFC92E    (gold — used only for personal records and streaks)

// Surface palette (semantic, not raw colors)
surface.background = systemGroupedBackground
surface.card       = secondarySystemGroupedBackground
surface.elevated   = tertiarySystemGroupedBackground
surface.divider    = separator with 0.5pt width
```

Each color is defined as `Color(light: ..., dark: ...)` using a `DynamicColor` helper, NEVER hardcoded hex outside `DesignTokens.swift`.

### 2.2 Gradient

Every "energy" surface (illustration badge, primary CTA, progress fill) uses the same shape of gradient: `LinearGradient(colors: [base, base.darker(0.2)], startPoint: .topLeading, endPoint: .bottomRight)`. Gradient direction and offset are constants, not view-defined.

### 2.3 Typography

```
display.large    = SF Pro Display, 34pt, .bold, -0.4 tracking      (page hero)
display.medium   = SF Pro Display, 28pt, .bold, -0.3 tracking      (section hero)
title.large      = SF Pro Text,    22pt, .semibold                (card title)
title.medium     = SF Pro Text,    17pt, .semibold                (row title)
body             = SF Pro Text,    17pt, .regular
callout          = SF Pro Text,    16pt, .regular
subhead          = SF Pro Text,    15pt, .regular
footnote         = SF Pro Text,    13pt, .regular
caption          = SF Pro Text,    12pt, .regular
metric.large     = SF Pro Rounded, 36pt, .semibold (numerals)     (steps, weight)
metric.medium    = SF Pro Rounded, 22pt, .semibold (numerals)     (set count)
section.label    = SF Pro Text,    13pt, .semibold, 0.6 tracking, uppercase, secondary color
```

### 2.4 Spacing

```
space.xs  = 4
space.s   = 8
space.m   = 12
space.l   = 16    (default horizontal page padding)
space.xl  = 20
space.xxl = 28
space.xxxl= 40
```

### 2.5 Radii

```
radius.s  = 8     (input fields, small chips)
radius.m  = 12    (small badges)
radius.l  = 16    (cards, primary CTAs)
radius.xl = 20    (hero cards)
radius.badge = 14 (illustration badges, medium size; other sizes scale per §3.5)
```

### 2.6 Shadow

```
shadow.card   = light: y=2, blur=8, color black 0.04
                dark: none, replaced by 1pt 0.07 white inner stroke
shadow.cta    = light: y=4, blur=12, color base 0.20
                dark: none
```

### 2.7 Animation

```
ease.snap    = .spring(response: 0.32, dampingFraction: 0.86)   (default)
ease.smooth  = .easeInOut(duration: 0.22)                       (transitions)
ease.celebrate=.spring(response: 0.45, dampingFraction: 0.62)   (PR / completion)
```

---

## 3. Illustration Framework **[STANDARD]**

### 3.1 File layout

```
Fitness tracker/
├── DesignTokens.swift                    (Wave 1)
├── Illustrations/
│   ├── IllustrationFramework.swift      (Wave 1) — base shapes, equipment overlays, ExerciseIllustration enum
│   ├── ChestIllustrations.swift         (Wave 1: 2 reference, Wave 3: rest)
│   ├── BackIllustrations.swift          (Wave 1: 1 reference, Wave 3: rest)
│   ├── LegsIllustrations.swift          (Wave 1: 1 reference, Wave 3: rest)
│   ├── ShoulderIllustrations.swift      (Wave 1: 1 reference, Wave 3: rest)
│   ├── ArmIllustrations.swift           (Wave 3)
│   ├── CoreIllustrations.swift          (Wave 3)
│   ├── FullBodyIllustrations.swift      (Wave 3)
│   └── FallbackIllustrations.swift      (Wave 1) — muscle archetype + custom inference
├── Components/
│   ├── ExerciseIcon.swift               (Wave 1) — the badge view
│   ├── DesignSystemViews.swift          (Wave 2) — IOSCard, IOSRow, IconBadge, PageHeader, SectionHeader migrated here
│   └── (other components Wave 2 needs)
```

### 3.2 ExerciseIllustration contract **[STANDARD]**

```swift
/// Authoritative type for "the picture of an exercise." Anything rendering an
/// exercise in the UI MUST resolve via this type — never raw SF Symbol strings.
enum ExerciseIllustration {
    case named(ExerciseIllustrationKind)        // catalog match
    case archetype(MuscleGroup, ExerciseType)   // fallback for customs (auto-picked)
}

/// Closed enum: every illustration we draw lives here. New illustrations
/// add a case + a SwiftUI Shape implementation. Compiler enforces completeness.
enum ExerciseIllustrationKind: String, CaseIterable, Codable {
    case benchPressBarbell
    case benchPressDumbbell
    // … one case per drawn illustration
}
```

### 3.3 Drawing standards **[STANDARD]**

Every illustration is a `SwiftUI.Shape` (or composition of shapes) drawn with these rules:

| Rule | Value |
| --- | --- |
| Native canvas | 64×64 points (logical) |
| Stroke width (figure body) | 2.4pt at 64×64 (scales with size) |
| Stroke width (equipment) | 2.0pt at 64×64 |
| Stroke style | `.round` line cap, `.round` line join |
| Fill | None on figure (line art); solid fill on equipment when needed for clarity |
| Color | Always the muscle-group tint (for figure) and `.white.opacity(0.92)` for equipment when on a tinted-gradient badge background |
| Corner radius (rectangles) | 1.0pt min on small details |
| Figure proportions | Head: 6pt diameter; torso: 12pt × 16pt; limbs 2.4pt stroke. Adult proportions, head ~1/8 of body — no chibi, no hyper-realism |
| Anatomy detail | Stylized — no faces, no fingers/toes, simplified joints (round circles at shoulder/hip/knee/elbow when bent) |
| Pose direction | Profile (side view) when movement plane is sagittal (squat, bench, deadlift, curl). Front view when movement plane is coronal (lateral raise, lunge front-facing). Choose the view that most clearly conveys the movement. |
| Equipment depiction | Barbell: 36pt long horizontal line with 6×6pt plates at each end. Dumbbell: 16pt horizontal line with 5×5pt rounded rectangles at each end. Cable: thin curved line ending in a handle (3pt circle). Machine: simplified rectangular frame. Bodyweight: figure only. |
| Background | None — illustration is rendered onto the badge's gradient background |

### 3.4 Reference illustrations (drawn in Wave 1) **[STANDARD]**

These are the authoritative style templates. Wave 3 illustration agents read these and match the style precisely.

1. `benchPressBarbell` — Profile, supine on bench (2pt rectangle bench), barbell pressed up at arms-extended position.
2. `pullUpsBodyweight` — Front view, hanging arms-extended on bar (1pt horizontal line at top), legs together angled slightly forward.
3. `squatBarbellHighBar` — Profile, parallel-depth squat, barbell across upper back.
4. `dumbbellLateralRaise` — Front view, arms at 90° abducted, dumbbell in each hand.
5. `forearmPlank` — Profile, body straight horizontal, forearms on ground.

### 3.5 ExerciseIcon view **[STANDARD]**

```swift
ExerciseIcon(exercise: "Barbell Bench Press", size: .medium)
// Resolves illustration via ExerciseDatabase + fallback inference.
// Renders illustration on a tinted gradient badge of muscle-group color.
// Sizes: .xs(28) .small(36) .medium(48) .large(64) .hero(88)
// Badge corner radius scales with size: 8 / 10 / 12 / 14 / 18.
```

### 3.6 Fallback resolution **[STANDARD]**

When `ExerciseDatabase` doesn't know the exercise (user-added custom):

```
1. Find best alias in ExerciseMetadataResolver.aliases or inferredMetadata().
2. If alias maps to a known illustration, use it.
3. Otherwise, return .archetype(muscleGroup, exerciseType) — a generic
   muscle-group illustration drawn in the same style.
```

There are 7 archetype illustrations (one per `MuscleGroup`). They are explicitly designed to look intentional, not "missing." Each is a stylized figure pose representative of the muscle group:
- chest: pushup-style press
- back: pull-down style
- legs: squat hold
- shoulders: lateral raise
- arms: curl
- core: plank
- fullBody: standing balanced figure with subtle motion lines

---

## 4. Tab-by-Tab Redesign Briefs **[BRIEF]**

Every tab adopts the new design system. Existing functionality is preserved unless explicitly noted. No tab introduces new features; this is a polish pass.

### 4.1 Today

- New hero greeting block with date and weather-style large temperature-equivalent (the user's headline metric: today's plan focus + estimated time).
- Steps moved into a card with a thicker ring progress indicator and inline goal editor (sheet on tap).
- "Up Next" card uses the new `ExerciseIllustration` for each exercise in the preview — current chevron-list of small SF Symbols is replaced.
- Daily Actions card: rows use new `IOSRow` migrated to the new component file.
- Progress card: muscle radar chart redrawn with smoother spline and DesignTokens colors.
- Completed Today: green tint surface kept, but rows use illustrations.
- **Perf:** memoize `todayRecommendation` via `@State` + `.onChange(of: recommendationKey)` so the engine doesn't run on every body access. Filter `todaysWorkouts`/`todaysActivities` once in `onAppear` + on `sessions` change, not on every render.

### 4.2 History (was CalendarLogView)

- Calendar grid: cells redesigned. Workout days display the muscle-group color as a subtle gradient ring, not a filled circle.
- Sessions list under the calendar: each session row uses the new exercise illustrations (for the dominant muscle group of the session).
- Filter pill bar across top (All / Workouts / Activities / Wellness) — new component.
- Tapping a session opens a redesigned detail sheet with sets table and per-exercise illustrations.

### 4.3 Routines (was PlanView)

- Routine list: each routine card shows a stack of mini-illustration badges for its first 4 exercises (like Hevy's routine cards).
- Edit-routine flow: exercise picker uses illustrations in the list and search results.
- Custom-exercise creation: muscle-group + exercise-type pickers immediately preview which illustration archetype will be used.

### 4.4 Profile (was SettingsView)

- Profile header card with avatar (initials placeholder), display name, and quick stats row (workouts this week, streak, total volume).
- Settings sections grouped under clean headers; rows migrated to new `IOSRow`.
- Body Weight log: chart styled with DesignTokens, weight entries use the same gradient style.

### 4.5 Workout Logging

- This is the most-used screen. Highest priority for polish.
- Sticky timer header at top with elapsed time and finish CTA.
- `HevyExerciseBlock`: redrawn with new `ExerciseIcon`, refined set-row chrome, gradient progress per set, tactile haptic on set completion.
- Add Exercise button styled as a subtle outlined CTA, not a filled blue rectangle.
- **Perf:** scope the 1-second timer redraw to ONLY the timer string view (extract into a separate `TimerHeader` view that owns the `Timer.publish`). Currently the entire `WorkoutLoggingView` body redraws every second.

---

## 5. Performance Fixes (identified, will be applied during waves) **[STANDARD]**

| Area | Issue | Fix |
|---|---|---|
| `TodayView.todayRecommendation` | Computed property creates a new `WorkoutRecommendationEngine` and runs full plan calc on every body access. Even a re-render from a keyboard appearance cost a full plan compute. | Memoize via `@State private var cachedRecommendation` updated in `onAppear` + `.onChange` of `(workoutStore.sessions, activityStore.activities, manualOverrideTemplateId, planStore.plan, protectionStore.rules)`. |
| `TodayView` `todaysWorkouts/Activities` filter | `.filter` runs on every render. | Same memoization pattern, derived state. |
| `WorkoutLoggingView` 1-sec timer | `Timer.publish(every: 1)` triggers full body redraw because `elapsedSeconds` is a state in the parent. | Extract `TimerHeader` subview owning its own `@State elapsedSeconds` and `Timer.publish`. Parent doesn't observe seconds. |
| `BodyDiagramView` Canvas | Canvas redraws when ANY parent state changes because no `.drawingGroup()` and computation isn't memoized by activation key. | Add `.drawingGroup()` to flatten layer; memoize muscle-rects calc per `(side, activation)` via cached static lookup. |
| `HevyExerciseBlock` row | Whole block redraws when any set row's value updates because of `@Binding` cascade. | Each `SetRow` becomes its own `Equatable` view with `EquatableView` wrapper; binding only triggers row redraw, not block. |
| `bestE1RM(for:in:)` | Recomputed for every block on every render. | Memoize at `WorkoutLoggingView` init or via `@State` keyed by sessions count + name. |
| `ExerciseMetadataResolver.metadata` | Called per-row per-render; iterates `ExerciseDatabase.all` linearly. | Build `[String: ExerciseDefinition]` lookup once at app launch. |
| List/Stack views (e.g. `CalendarLogView`) | Use `VStack` + `ForEach` for long lists which keeps every view alive in memory. | Switch to `LazyVStack` where the list can grow >20 items. |

---

## 6. Agent Boundaries **[STANDARD]**

Parallel agents must not modify the same files. This is the carve-up:

### Wave 1 (sequential, single agent or main-thread)

| Files |
|---|
| `Fitness tracker/DesignTokens.swift` (NEW) |
| `Fitness tracker/Illustrations/IllustrationFramework.swift` (NEW) |
| `Fitness tracker/Illustrations/ChestIllustrations.swift` (NEW, 1 reference illustration: `benchPressBarbell`) |
| `Fitness tracker/Illustrations/BackIllustrations.swift` (NEW, 1 reference illustration: `pullUpsBodyweight`) |
| `Fitness tracker/Illustrations/LegsIllustrations.swift` (NEW, 1 reference illustration: `squatBarbellHighBar`) |
| `Fitness tracker/Illustrations/ShoulderIllustrations.swift` (NEW, 1 reference illustration: `dumbbellLateralRaise`) |
| `Fitness tracker/Illustrations/CoreIllustrations.swift` (NEW, 1 reference illustration: `forearmPlank`) |
| `Fitness tracker/Illustrations/FallbackIllustrations.swift` (NEW, 7 archetypes) |
| `Fitness tracker/Components/ExerciseIcon.swift` (NEW) |

### Wave 2 (mixed: 2A sequential, 2B parallel)

**Phase 2A** (sequential, program manager): extract `Shared Components` from `MainApp.swift` into `Components/DesignSystemViews.swift`. This is mechanical — code is moved, then redesigned to use DesignTokens. Done first so phase-2B tab agents can reference the migrated component types.

**Phase 2B** (parallel, agents): tab agents write their new view files. Each tab agent references `IOSCard`, `IOSRow`, `PageHeader`, etc. by their existing type names (the types live in `DesignSystemViews.swift` after 2A).

**Phase 2C** (sequential, program manager): single cleanup pass on `MainApp.swift` removing all migrated tab declarations, updating `ContentView` to use renamed types. Project must compile after this pass.



**Important:** Wave 2 agents NEVER edit `MainApp.swift` directly. They only WRITE new files. After all Wave 2 agents finish, the program manager performs a single sequential pass to remove the migrated declarations from `MainApp.swift`. This eliminates merge-conflict risk on the shared file.

| Agent | WRITES (NEW files) | READS only |
|---|---|---|
| **Today** | `Fitness tracker/Views/TodayView.swift` (struct `TodayView` + `UpNextCard`, `StepGoalCard`, `DailyActionsCard`, `ProgressCard`) | DesignTokens, Illustrations, Components, AppServices, WorkoutModels, MainApp.swift |
| **History** | `Fitness tracker/Views/HistoryView.swift` (struct `CalendarLogView` renamed to `HistoryView` + `CustomCalendarView`) | same |
| **Routines** | `Fitness tracker/Views/RoutinesView.swift` (struct `PlanView` renamed to `RoutinesView` + `PlanEditView`, `ExerciseSelectionView`, `ExerciseListView`, `CustomExerciseFormView`) | same |
| **Profile** | `Fitness tracker/Views/ProfileView.swift` (struct `SettingsView` renamed to `ProfileView` + `LowerBodyProtectionSettingsView`, `EditRuleView`, `BodyWeightView`) | same |
| **Workout Logging** | `Fitness tracker/Views/WorkoutLoggingView.swift` (`WorkoutLoggingView` + `HevyExerciseBlock`, `WorkoutCompletionView`, `ExerciseDetailLogView`, `WorkoutSessionDetailView`, `ActivityDetailView`, `ActivityLoggingView`, `WorkoutSummary`) | same |
| **Shared Components** | `Fitness tracker/Components/DesignSystemViews.swift` (`IOSCard`, `IOSRow`, `IconBadge`, `PageHeader`, `SectionHeader`, `BodyDiagramView`, `RadarChartView`, `PlateCalculatorView`, `ProgressDetailView`) | DesignTokens, Illustrations |

**Type-rename note:** `CalendarLogView` → `HistoryView`, `PlanView` → `RoutinesView`, `SettingsView` → `ProfileView`. The program manager updates the single reference site (`ContentView` in `MainApp.swift`) during the sequential cleanup pass.

**Cleanup pass** (program manager, after Wave 2 agents finish):
1. Read every NEW file and confirm it compiles standalone (grep-check that all symbols it references exist).
2. Delete the migrated declarations from `MainApp.swift` in one edit pass.
3. Update `ContentView` to reference renamed types.
4. Verify `MainApp.swift` ≤ 800 lines.

### Wave 3 (parallel illustration batches)

| Agent | OWNS |
|---|---|
| **Chest batch** | `Fitness tracker/Illustrations/ChestIllustrations.swift` (remaining ~14) |
| **Back batch** | `Fitness tracker/Illustrations/BackIllustrations.swift` (remaining ~14) |
| **Legs batch** | `Fitness tracker/Illustrations/LegsIllustrations.swift` (remaining ~24) |
| **Shoulders batch** | `Fitness tracker/Illustrations/ShoulderIllustrations.swift` (remaining ~15) |
| **Arms batch** | `Fitness tracker/Illustrations/ArmIllustrations.swift` (NEW; 19) |
| **Core batch** | `Fitness tracker/Illustrations/CoreIllustrations.swift` (remaining ~15) |
| **Full Body batch** | `Fitness tracker/Illustrations/FullBodyIllustrations.swift` (NEW; 8) |

Each agent reads the Wave 1 reference illustrations and matches the style precisely.

### Wave 4

Single agent (program manager): perf fixes that touch existing files, final polish, integration audit.

---

## 7. Audit Checklist **[STANDARD]**

Run after each wave. The audit agent emits a finding list; the program manager dispatches fix-agents for each finding.

### After Wave 1
- [ ] `DesignTokens.swift` compiles standalone (no fitness-domain dependencies).
- [ ] Every color is `Color(light:dark:)`. Grep finds zero raw `#hex` outside DesignTokens.
- [ ] `ExerciseIllustrationKind` cases have one corresponding `Shape` implementation each. No `fatalError()` paths.
- [ ] All 5 reference illustrations render at 28pt, 48pt, and 88pt without cropping or stroke artifacts.
- [ ] Fallback illustrations cover all 7 `MuscleGroup` cases.
- [ ] `ExerciseIcon` exposes the size enum exactly as specified (xs/small/medium/large/hero with the listed point sizes and badge radii).
- [ ] Light/dark mode parity verified for every new file (no hardcoded white/black).
- [ ] Every illustration has `accessibilityLabel`.
- [ ] No TODO/FIXME left behind in Wave 1 files.

### After Wave 2
- [ ] No view re-defines colors, gradients, or radii — all reference DesignTokens.
- [ ] No raw SF Symbol string is used to represent an exercise. Grep `Image(systemName:` and verify each remaining occurrence is for a non-exercise UI element.
- [ ] Every `View` >100 lines has been examined for redraw scope; subviews extracted where appropriate.
- [ ] All listed perf fixes from §5 are in place.
- [ ] `MainApp.swift` line count reduced (target ≤ 800 lines after Wave 2; the rest moved to focused files).
- [ ] Tab navigation works end-to-end (tabs, NavigationStacks, sheets all wired correctly).
- [ ] No orphaned types or unused imports.

### After Wave 3
- [ ] Every entry in `ExerciseDatabase.all` resolves to a `.named(.kind)` (no fallback inference for catalog exercises). Run `grep` to confirm coverage.
- [ ] Visual consistency: every illustration uses the §3.3 stroke width, line cap, proportions, view direction conventions. Audit agent compares each new illustration against the Wave 1 reference using the §3.3 table.
- [ ] All `ExerciseIllustrationKind` cases are exhaustively switch-mapped (compiler verifies).
- [ ] Each new illustration has an `accessibilityLabel` matching the exercise name.

### After Wave 4
- [ ] Top-level `MainApp.swift` line count ≤ 400 (just `App`, `ContentView`, root wiring).
- [ ] Frame profiler heuristic check: every screen's body computation is O(few-cells), not O(all-data) per render. Reviewed via diff inspection.
- [ ] No regression of existing features: all previously-working flows still work. Tester checklist:
    - [ ] Today: Up Next swap, Steps card, Progress, Daily Actions, Completed Today
    - [ ] History: calendar navigation, session detail, activity logging
    - [ ] Routines: list, edit, add custom exercise, exercise picker
    - [ ] Profile: settings, body weight log, protection rules
    - [ ] Workout Logging: start, log sets, finish, discard, summary
- [ ] Light + dark mode walkthrough of every screen.
- [ ] All Wave 1–3 audit findings have been resolved.

---

## 8. Out of Scope (explicit non-goals)

- New features. This is a polish pass. No new exercises, charts, integrations.
- Localization changes. English-only stays English-only.
- HealthKit changes. Existing HealthKit wiring is untouched.
- Onboarding flow. Untouched.
- Watch app. None exists, none being added.
- Data model changes. `ExerciseDatabase`, `WorkoutSession`, etc. are read-only. The illustration system is additive.

---

## 9. Risks & Mitigations

| Risk | Mitigation |
|---|---|
| Parallel illustration agents drift in style | Wave 1 reference illustrations + §3.3 numeric standards + Wave 3 audit explicitly compares against references |
| Wave 2 agents conflict on `MainApp.swift` edits | Strict ownership (§6). Program manager merges sequentially, applying one agent's changes at a time |
| New files not picked up by Xcode build | Project uses `PBXFileSystemSynchronizedRootGroup` for `Fitness tracker/` folder; new files there are auto-included |
| Color contrast fails AA | Audit agent computes contrast ratios in §7 checklist using the actual palette |
| User can't compile (Windows machine) | Spec defines correctness via grep + diff review checks. User builds on Mac after handoff |

---

## 10. Definition of Done

The overhaul is done when:

1. All four audit gates pass.
2. `MainApp.swift` is ≤ 400 lines with the rest of the views in focused files.
3. Every exercise in `ExerciseDatabase.all` renders with a custom illustration (not SF Symbol fallback) at every UI surface.
4. All seven muscle-group archetype illustrations exist and render for unknown custom exercises.
5. Both light and dark mode are visually correct on every screen.
6. The §5 perf fixes are in place.
7. A final report describes what shipped, what's flagged for follow-up, and any audit findings the program manager chose not to act on (with reasoning).
