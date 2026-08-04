# Illustration Catalog (Wave 3 contract)

This is the authoritative mapping from every exercise name in `ExerciseDatabase.all` to its target `ExerciseIllustrationKind`. Wave 3 agents draw the kinds; the program manager updates `IllustrationCatalog.nameToKind` and `ExerciseIllustrationKind.draw(in:tint:)` during integration.

Each section is one Wave 3 agent's deliverable. The agent writes one Swift file containing one `func drawXxx(ctx: inout GraphicsContext, tint: Color)` per kind, following the §3.3 standards from the main spec and copying the visual style of the Wave 1 reference illustrations.

## Conventions

- Kind name is `lowerCamelCase` Swift identifier (matches enum case).
- "Profile" or "Front" denotes the canonical pose direction per spec §3.3.
- Names with `*` already exist as Wave 1 references — do NOT redraw, just register the alias.

---

## Chest (`ChestIllustrations.swift`) — 16 exercises

| Exercise name | Illustration kind | Pose |
|---|---|---|
| Barbell Bench Press | `benchPressBarbell` * | Profile |
| Dumbbell Bench Press | `benchPressDumbbell` | Profile (dumbbells in each hand replacing bar) |
| Incline Barbell Press | `inclinePressBarbell` | Profile (bench inclined ~30°) |
| Incline Dumbbell Press | `inclinePressDumbbell` | Profile (bench inclined, dumbbells) |
| Decline Dumbbell Press | `declinePressDumbbell` | Profile (bench inclined opposite direction) |
| Machine Chest Press | `machineChestPress` | Front (seated, machine handles) |
| Cable Crossover / Fly | `cableCrossover` | Front (figure pulling cables across body) |
| Machine Chest Fly | `machineChestFly` | Front (seated, pec deck) |
| Dumbbell Flyes | `dumbbellFlyes` | Profile (lying on bench, arms wide) |
| Standard Push-Up | `pushUpStandard` | Profile (top of pushup) |
| Decline Push-Up | `pushUpDecline` | Profile (feet elevated) |
| Diamond Push-Up | `pushUpDiamond` | Profile (hands close together) |
| Archer Push-Up | `pushUpArcher` | Profile (one arm extended sideways) |
| Chest Dips | `chestDips` | Front (figure on parallel bars, leaning forward) |
| Isometric Chest Squeeze | `isometricChestSqueeze` | Front (standing, hands together at chest) |
| Static Hold Push-Up | `staticHoldPushUp` | Profile (pushup mid-position with timer overlay) |

## Back (`BackIllustrations.swift`) — 16 exercises

| Exercise name | Illustration kind | Pose |
|---|---|---|
| Barbell Deadlift | `deadliftBarbell` | Profile (lockout position with bar at hip) |
| Bent-Over Barbell Row | `rowBarbellBentOver` | Profile (torso bent forward, bar pulled to belly) |
| T-Bar Row | `rowTBar` | Profile (one end of bar on floor, pulling) |
| Seal Row / Pendlay Row | `rowSeal` | Profile (lying chest-down on bench, pulling bar) |
| Dumbbell Row | `rowDumbbell` | Profile (one knee on bench, pulling dumbbell) |
| Cable Lat Pulldown | `latPulldown` | Front (seated, arms reaching up to bar) |
| Seated Cable Row | `rowCableSeated` | Profile (seated, arms pulling cable to belly) |
| Machine Row | `rowMachine` | Profile (seated at row machine) |
| Pull-Ups | `pullUpsBodyweight` * | Front |
| Chin-Ups | `chinUpsBodyweight` | Front (underhand grip, similar to pull-ups) |
| Inverted Bodyweight Row | `rowInverted` | Profile (lying under bar, pulling chest up) |
| Back Extensions | `backExtensions` | Profile (on hyperextension bench, body lifted) |
| Superman Hold | `supermanHold` | Profile (lying face-down, arms+legs lifted) |
| Dead Hang | `deadHang` | Front (hanging from bar, arms straight) |
| Flexed-Arm Hang | `flexedArmHang` | Front (chin-over-bar hold) |
| Batwing Hold | `batwingHold` | Profile (rowing position held) |

## Legs (`LegsIllustrations.swift`) — 24 exercises

| Exercise name | Illustration kind | Pose |
|---|---|---|
| Barbell High-Bar Squat | `squatBarbellHighBar` * | Profile |
| Goblet Squat | `squatGoblet` | Profile (dumbbell held at chest) |
| Machine Leg Press | `legPress` | Profile (seated, legs pushing platform) |
| Reverse Band Box Squat | `squatBoxReverseBand` | Profile (squat onto box) |
| Bulgarian Split Squat | `splitSquatBulgarian` | Profile (rear foot elevated) |
| Walking Lunges | `walkingLunge` | Profile (mid-lunge step) |
| Machine Leg Extension | `legExtension` | Profile (seated, legs extended) |
| Romanian Deadlift (RDL) | `rdlBarbell` | Profile (hinge position, bar at knees) |
| Barbell Hip Thrust | `hipThrustBarbell` | Profile (bridge with bar across hips) |
| Lying Hamstring Curl | `hamstringCurl` | Profile (face-down on machine, legs curled) |
| Cable Pull-Through | `cablePullThrough` | Profile (hinge with cable between legs) |
| Standing Calf Raise | `calfRaiseStanding` | Profile (on toes) |
| Seated Calf Raise | `calfRaiseSeated` | Profile (seated, machine on knees) |
| Pistol Squat | `pistolSquat` | Profile (one-leg squat, other leg extended) |
| Bodyweight Jump Squat | `jumpSquat` | Profile (mid-air, knees bent) |
| Nordic Hamstring Curl | `nordicHamCurl` | Profile (kneeling, body falling forward) |
| Single-Leg Glute Bridge | `gluteBridgeSingleLeg` | Profile (one leg lifted in bridge) |
| Bodyweight Edge Raise | `edgeRaise` | Profile (standing on edge, calves) |
| Wall Sit | `wallSit` | Profile (seated against wall) |
| Low Squat Hold | `lowSquatHold` | Profile (deep squat, no weight) |
| Isometric Leg Extension | `legExtensionIso` | Profile (seated, leg extended hold) |
| Glute Bridge Hold | `gluteBridgeHold` | Profile (hips lifted hold) |
| Static Lunge Hold | `staticLungeHold` | Profile (lunge hold) |
| Calf Raise Hold | `calfRaiseHold` | Profile (on toes hold) |

## Shoulders (`ShoulderIllustrations.swift`) — 16 exercises

| Exercise name | Illustration kind | Pose |
|---|---|---|
| Barbell Overhead Press | `overheadPressBarbell` | Front (standing, bar pressed overhead) |
| Seated Dumbbell Press | `overheadPressDumbbellSeated` | Front (seated, dumbbells overhead) |
| Z Press | `zPress` | Profile (seated on floor, dumbbells overhead) |
| Arnold Press | `arnoldPress` | Front (rotating dumbbell press) |
| Machine Shoulder Press | `shoulderPressMachine` | Front (seated machine) |
| Lateral Raises | `dumbbellLateralRaise` * | Front |
| Cable Lateral Raise | `cableLateralRaise` | Front (cable to one hand at side) |
| Front Raises | `frontRaises` | Profile (arm raised in front) |
| Upright Row | `uprightRow` | Front (bar pulled to chin) |
| Cable Face Pulls | `facePulls` | Front (cables pulled to face) |
| Reverse Pec Deck | `reversePecDeck` | Front (machine, arms swept back) |
| Shrugs | `shrugs` | Front (shoulders elevated holding weights) |
| Pike Push-Up | `pikePushUp` | Profile (downward dog into push-up) |
| Handstand Push-Up | `handstandPushUp` | Front (inverted, hands on floor) |
| Lateral Raise Hold | `lateralRaiseHold` | Front (lateral raise iso) |
| Overhead Hold | `overheadHold` | Front (arms extended overhead hold) |

## Arms (`ArmIllustrations.swift`) — 19 exercises

| Exercise name | Illustration kind | Pose |
|---|---|---|
| Barbell Bicep Curls | `bicepCurlBarbell` | Front (curl up, supinated) |
| Dumbbell Alternating Curl | `bicepCurlDumbbellAlt` | Front (one curled, one down) |
| Cable Bicep Curl | `bicepCurlCable` | Front (cable from low pulley) |
| Hammer Curls | `hammerCurl` | Front (neutral grip dumbbells) |
| Preacher Curls | `preacherCurl` | Profile (arm on preacher bench) |
| Concentration Curls | `concentrationCurl` | Profile (seated, elbow on knee) |
| Tricep Pushdown | `tricepPushdown` | Profile (cable pushed down) |
| Cable Triceps Pushdown | `tricepPushdownCable` | Profile (similar — alias accepted) |
| Barbell Skullcrushers | `skullcrushers` | Profile (lying, lowering bar to forehead) |
| Close-Grip Bench Press | `closeGripBench` | Profile (bench press with narrow grip) |
| Cable Tricep Extension | `tricepExtensionCable` | Profile (overhead extension) |
| Tricep Kickbacks | `tricepKickback` | Profile (bent over, arm extending back) |
| Dips | `dips` | Front (parallel bars, body lowering) |
| Bench Dips | `benchDips` | Profile (hands on bench behind, body lowering) |
| Bodyweight Pelican Curl | `pelicanCurl` | Front (rings/bar curl variation) |
| Tiger Bend Hold | `tigerBendHold` | Profile (forearm support hold) |
| Isometric Bicep Curl | `bicepCurlIso` | Front (curl mid-position hold) |
| Triceps Extension Hold | `tricepExtensionIso` | Profile (overhead hold) |
| Fingertip Push-Up Hold | `fingertipPushUpHold` | Profile (push-up on fingertips) |

## Core (`CoreIllustrations.swift`) — 16 exercises

| Exercise name | Illustration kind | Pose |
|---|---|---|
| Weighted Cable Crunch | `cableCrunch` | Profile (kneeling, cable pulled overhead) |
| Cable Woodchop | `woodchop` | Front (rotating diagonal pull) |
| Decline Bar Press Sit-Up | `declineSitUp` | Profile (decline bench, holding plate) |
| Russian Twists | `russianTwist` | Profile (seated, twisting torso) |
| Hanging Leg Raise | `hangingLegRaise` | Front (hanging from bar, legs lifted) |
| Lying Leg Raises | `lyingLegRaise` | Profile (lying, legs lifted) |
| Ab Wheel Rollout | `abWheelRollout` | Profile (kneeling, rolling forward) |
| V-Ups | `vUp` | Profile (lying to V position) |
| V-Sit Cross Jab | `vSitJab` | Profile (V position with arm punch) |
| Bicycle Crunches | `bicycleCrunch` | Profile (lying, alternating knee-elbow) |
| Crunches | `crunch` | Profile (lying, partial sit-up) |
| Forearm Plank | `forearmPlank` * | Profile |
| Straight Arm Plank | `straightArmPlank` | Profile (top of pushup, hold) |
| Side Plank | `sidePlank` | Profile (on side, one elbow down) |
| Hollow Body Hold | `hollowBodyHold` | Profile (lying, arms+legs lifted off floor) |
| Cable Pallof Press | `pallofPress` | Front (standing, cable pressed out from chest) |

## Full Body (`FullBodyIllustrations.swift`) — 11 exercises

| Exercise name | Illustration kind | Pose |
|---|---|---|
| Burpees | `burpee` | Profile (mid-jump or down phase) |
| Box Jumps | `boxJump` | Profile (jumping onto box) |
| Kettlebell Swings | `kettlebellSwing` | Profile (kettlebell at chest level mid-swing) |
| Snatch | `snatch` | Profile (overhead lockout with bar) |
| Clean and Jerk | `cleanAndJerk` | Profile (overhead lockout, split stance) |
| Kettlebell Windmill | `kettlebellWindmill` | Front (one arm overhead, other touching floor) |
| Farmer's Walk | `farmersWalk` | Front (walking with weight in each hand) |
| Suitcase Carry | `suitcaseCarry` | Front (one hand carrying weight at side) |
| Bottoms-Up Kettlebell Walk | `bottomsUpKBWalk` | Front (kettlebell inverted overhead) |
| Mountain Climbers | `mountainClimber` | Profile (plank position with knee driving up) |
| Rowing Machine | `rowingMachine` | Profile (seated rower) |

## Aliases (already in `IllustrationCatalog.nameToKind`)

The framework's `IllustrationCatalog` already accepts these as aliases pointing to the Wave 1 reference kinds:

- "Bench Press" → `benchPressBarbell`
- "Pull-Up" / "Pull-Ups" → `pullUpsBodyweight`
- "Back Squat" → `squatBarbellHighBar`
- "DB Lateral Raise" → `dumbbellLateralRaise`
- "Plank" → `forearmPlank`

Wave 3 integration step: PM extends the alias list to cover the remaining `ExerciseMetadataResolver.aliases` entries that don't already match a `nameToKind` key.
