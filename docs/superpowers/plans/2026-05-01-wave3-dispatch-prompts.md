# Wave 3 Illustration Agent Dispatch Prompts

These are ready-to-use prompts for the 7 parallel Wave 3 illustration agents. Each agent owns one Swift file. Dispatch all 7 in a single message with `run_in_background: true`.

---

## Common preamble (paste into every agent's prompt)

```
You are a Wave 3 illustration agent for the Fitness Tracker iOS app. Project root: c:/Users/a.khisti/Desktop/Fitness tracker.

## Authoritative documents
- Spec: docs/superpowers/specs/2026-05-01-ui-overhaul-design.md (read §3.3 drawing standards verbatim).
- Catalog: docs/superpowers/specs/2026-05-01-illustration-catalog.md (your batch's table is the contract).
- Framework: Fitness tracker/Illustrations/IllustrationFramework.swift (read first — it defines every helper you must use).

## Wave 1 reference illustrations (your visual templates — match this style)
- Fitness tracker/Illustrations/ChestIllustrations.swift → benchPressBarbell (profile, supine on bench, arms extended, barbell over chest)
- Fitness tracker/Illustrations/BackIllustrations.swift → pullUpsBodyweight (front view, hanging from bar)
- Fitness tracker/Illustrations/LegsIllustrations.swift → squatBarbellHighBar (profile, parallel-depth squat)
- Fitness tracker/Illustrations/ShoulderIllustrations.swift → dumbbellLateralRaise (front view, arms abducted to T)
- Fitness tracker/Illustrations/CoreIllustrations.swift → forearmPlank (profile, body horizontal, forearms on floor)

Read all five before writing your own. They define the visual contract every illustration must follow.

## Drawing standards (NON-NEGOTIABLE — from spec §3.3)
- Canvas: 52×52 working space (the IllustrationCanvas has already pre-translated by inset=6).
- Stroke widths: ExerciseIllustrationKind.Strokes.body (2.4) for figure, .equipment (2.0) for gear, .detail (1.4) for fine details.
- Line cap: .round. Line join: .round.
- Head: filled circle, radius 3 (use Coord.headRadius).
- Joint dots: filled circle, radius 1.6 (use Coord.jointRadius), only at meaningful bends (knee, elbow, shoulder, hip).
- Floor reference: y=49 (use Coord.floor), faint with tint.opacity(0.55) — already handled by ctx.floorLine().
- View direction: profile for sagittal-plane movements (squat, bench, deadlift, curl, hinge); front for coronal-plane movements (lateral raise, lunge facing forward, lat pulldown).
- Color: pass `tint` straight to body shapes (white-on-gradient already pre-resolved by caller). For equipment passes use `tint` directly — the badge background gradient handles contrast.
- No faces, no fingers/toes, no shading, no fills on the body itself (line art only).
- Use the framework helpers (ctx.bodyLine, ctx.bodyPolyline, ctx.head, ctx.joint, ctx.barbell, ctx.dumbbell, ctx.bench, ctx.floorLine, ctx.pullUpBar, ctx.cableHandle) — DO NOT compute paths from scratch. This is what enforces consistency across all 118 illustrations.
- Coordinate helpers: prefer Coord.floor / Coord.leftMargin / Coord.rightMargin / Coord.headRadius / Coord.jointRadius / Coord.center over magic numbers where they apply.

## Function shape

Every illustration is a free function:

    func draw<KindName>(ctx: inout GraphicsContext, tint: Color) {
        // body using ctx extension helpers
    }

Naming: kind = lowerCamelCase from the catalog → function = `draw` + UpperCamelCase. Example: kind `dumbbellRow` → `func drawDumbbellRow(ctx:tint:)`.

## What you write

ONE Swift file at the path specified for your batch, containing one `func draw...` per kind in your catalog batch. File header comment summarising what it covers + which Wave 1 reference it references. Each function may have at most one short doc comment if the pose choice is non-obvious.

## What you do NOT do
- Do not add the kind to ExerciseIllustrationKind enum or to its switch — the program manager does this during integration.
- Do not edit IllustrationCatalog.nameToKind — PM does this.
- Do not edit any other file.
- Do not attempt to compile.
- Do not invent your own helper functions in a way that diverges from the framework primitives. If you genuinely need a new primitive, add it as a fileprivate helper inside your file.

## When done
Report:
1. The file path you wrote.
2. The list of kind names you implemented.
3. Any catalog rows you found ambiguous and how you resolved them.
4. Any framework primitive you wished existed but had to inline (so PM can decide whether to promote it).
```

---

## Per-agent details (append to the preamble)

### Agent 1: Chest batch (15 new illustrations)

```
## Your file
Fitness tracker/Illustrations/ChestIllustrations.swift (already exists with `drawBenchPressBarbell`; APPEND the new functions; do not modify the existing one)

## Your kinds (from illustration-catalog.md "Chest" section)
- benchPressDumbbell — Profile, supine on bench, dumbbell in each hand at lockout
- inclinePressBarbell — Profile, bench inclined ~30°, barbell pressed up
- inclinePressDumbbell — Profile, bench inclined ~30°, dumbbells
- declinePressDumbbell — Profile, bench inclined other direction (head lower), dumbbells
- machineChestPress — Front, seated at machine, handles pushed forward
- cableCrossover — Front, figure pulling cables from high pulleys across body to chest
- machineChestFly — Front, seated at pec deck machine, arms swept together
- dumbbellFlyes — Profile, lying on bench, arms wide in fly position
- pushUpStandard — Profile, top of pushup (straight arm)
- pushUpDecline — Profile, feet elevated on bench, hands on floor
- pushUpDiamond — Profile, hands close together (diamond shape between thumbs)
- pushUpArcher — Profile, one arm extended sideways, other supporting
- chestDips — Front, figure on parallel bars, leaning forward
- isometricChestSqueeze — Front, standing, hands together at chest
- staticHoldPushUp — Profile, pushup mid-position with subtle hold indication

(15 kinds — do not redo benchPressBarbell.)
```

### Agent 2: Back batch (15 new illustrations)

```
## Your file
Fitness tracker/Illustrations/BackIllustrations.swift (already exists with `drawPullUpsBodyweight`; APPEND new)

## Your kinds (from catalog "Back" section)
- deadliftBarbell — Profile, lockout position with bar at hip level
- rowBarbellBentOver — Profile, torso bent forward 45°, bar pulled to belly
- rowTBar — Profile, one end of bar on floor, lifter pulling
- rowSeal — Profile, lying chest-down on bench, arms pulling bar
- rowDumbbell — Profile, one knee on bench, opposite arm pulling dumbbell
- latPulldown — Front, seated, arms reaching up to bar
- rowCableSeated — Profile, seated, arms pulling cable to belly
- rowMachine — Profile, seated at row machine
- chinUpsBodyweight — Front, underhand grip on bar, similar pose to pull-up but palms facing
- rowInverted — Profile, lying under bar, pulling chest up to it (feet on floor)
- backExtensions — Profile, on hyperextension bench, body lifted
- supermanHold — Profile, lying face-down on floor, arms+legs lifted
- deadHang — Front, hanging from bar, arms straight down
- flexedArmHang — Front, chin-over-bar isometric hold
- batwingHold — Profile, mid-row position held statically

(15 kinds — do not redo pullUpsBodyweight.)
```

### Agent 3: Legs batch (23 new illustrations)

```
## Your file
Fitness tracker/Illustrations/LegsIllustrations.swift (already exists with `drawSquatBarbellHighBar`; APPEND new)

## Your kinds (from catalog "Legs" section, except squatBarbellHighBar)
- squatGoblet, legPress, squatBoxReverseBand, splitSquatBulgarian, walkingLunge,
  legExtension, rdlBarbell, hipThrustBarbell, hamstringCurl, cablePullThrough,
  calfRaiseStanding, calfRaiseSeated, pistolSquat, jumpSquat, nordicHamCurl,
  gluteBridgeSingleLeg, edgeRaise, wallSit, lowSquatHold, legExtensionIso,
  gluteBridgeHold, staticLungeHold, calfRaiseHold

(23 kinds — see catalog section for pose direction.)
```

### Agent 4: Shoulders batch (15 new illustrations)

```
## Your file
Fitness tracker/Illustrations/ShoulderIllustrations.swift (already exists with `drawDumbbellLateralRaise`; APPEND new)

## Your kinds
- overheadPressBarbell, overheadPressDumbbellSeated, zPress, arnoldPress,
  shoulderPressMachine, cableLateralRaise, frontRaises, uprightRow,
  facePulls, reversePecDeck, shrugs, pikePushUp, handstandPushUp,
  lateralRaiseHold, overheadHold

(15 kinds.)
```

### Agent 5: Arms batch (19 new illustrations) — NEW FILE

```
## Your file
Fitness tracker/Illustrations/ArmIllustrations.swift (NEW)

## Your kinds
- bicepCurlBarbell, bicepCurlDumbbellAlt, bicepCurlCable, hammerCurl, preacherCurl,
  concentrationCurl, tricepPushdown, tricepPushdownCable, skullcrushers,
  closeGripBench, tricepExtensionCable, tricepKickback, dips, benchDips,
  pelicanCurl, tigerBendHold, bicepCurlIso, tricepExtensionIso, fingertipPushUpHold

(19 kinds.)
```

### Agent 6: Core batch (15 new illustrations)

```
## Your file
Fitness tracker/Illustrations/CoreIllustrations.swift (already exists with `drawForearmPlank`; APPEND new)

## Your kinds
- cableCrunch, woodchop, declineSitUp, russianTwist, hangingLegRaise,
  lyingLegRaise, abWheelRollout, vUp, vSitJab, bicycleCrunch, crunch,
  straightArmPlank, sidePlank, hollowBodyHold, pallofPress

(15 kinds.)
```

### Agent 7: Full body batch (11 new illustrations) — NEW FILE

```
## Your file
Fitness tracker/Illustrations/FullBodyIllustrations.swift (NEW)

## Your kinds
- burpee, boxJump, kettlebellSwing, snatch, cleanAndJerk, kettlebellWindmill,
  farmersWalk, suitcaseCarry, bottomsUpKBWalk, mountainClimber, rowingMachine

(11 kinds.)
```

---

## After all 7 agents finish — PM integration step

1. Open `IllustrationFramework.swift`. Append all new cases to `ExerciseIllustrationKind` enum (alphabetized within each muscle group section).
2. In the `draw(in:tint:)` switch, add one arm per new case dispatching to its draw function.
3. Update `IllustrationCatalog.nameToKind` to map every `ExerciseDatabase.all` name to its kind. Cross-check against the catalog doc for completeness.
4. Run a quick grep to confirm coverage:
   ```
   grep -c "ExerciseDefinition(name: " Fitness\ tracker/WorkoutModels.swift
   ```
   should equal the number of unique mappings in `IllustrationCatalog.nameToKind`.
5. Dispatch the Wave 3 audit (illustration-consistency check). Use the prompt template below.

## Wave 3 audit prompt template

```
You are auditing 110+ exercise illustrations against the §3.3 drawing standards and the Wave 1 reference style.

For each new illustration in:
- Fitness tracker/Illustrations/ChestIllustrations.swift (15 new)
- Fitness tracker/Illustrations/BackIllustrations.swift (15)
- Fitness tracker/Illustrations/LegsIllustrations.swift (23)
- Fitness tracker/Illustrations/ShoulderIllustrations.swift (15)
- Fitness tracker/Illustrations/ArmIllustrations.swift (19)
- Fitness tracker/Illustrations/CoreIllustrations.swift (15)
- Fitness tracker/Illustrations/FullBodyIllustrations.swift (11)

Verify:
1. View direction matches catalog (profile vs front).
2. All coordinates fit in 0..52 working canvas.
3. Stroke width usage matches Strokes.body for figure / Strokes.equipment for gear.
4. Joint dots only at meaningful bends.
5. Head radius = 3 (or Coord.headRadius).
6. Floor reference at Coord.floor (y=49) when figure is upright on ground.
7. No raw stroke widths bypassing ExerciseIllustrationKind.Strokes.
8. Function name matches kind (drawXxx pattern).
9. No SF Symbol referenced inside the function.
10. Equipment uses the framework's barbell/dumbbell/bench helpers, not bespoke shapes (unless impossible).

Output: BLOCKER / MAJOR / MINOR per illustration that fails. Be specific (line numbers, what's wrong, what to fix).
```
