/**
 * Hand-authored `equipment` value for every one of the 130 catalog entries
 * (118 generated in `src/data/exercises.json` + 12 hand-authored in
 * `src/data/customCatalog.ts`), for Plan 2b Task 3 (picker equipment filter).
 *
 * This is NOT written into `exercises.json` because that file is generated
 * by `scripts/extract-exercises.mjs`, and regenerating it would silently
 * destroy hand-authored equipment calls. `src/lib/exercises.ts` merges this
 * module into `ALL_EXERCISES`, throwing at import if any catalog id is
 * missing an entry here (a silent `undefined` would make an exercise
 * invisible to every equipment filter).
 *
 * Rules followed while authoring:
 *  - Where the exercise name states the implement (`Barbell Deadlift`,
 *    `Cable Face Pulls`, `Machine Leg Press`, `Dumbbell Row`), that value is
 *    used directly — no comment needed, these are mechanical.
 *  - `legacy-ios/WorkoutModels.swift`'s `systemImage` field is used as
 *    supporting evidence ONLY when it is literally `"dumbbell"` or
 *    `"dumbbell.fill"` — every other glyph (`figure.gymnastics`,
 *    `figure.strengthtraining.traditional`, `figure.step.training`, …) is an
 *    activity icon, not equipment evidence, and is ignored. Citations below
 *    give the line number in WorkoutModels.swift.
 *  - `tracks` (already authored in exercises.json / customCatalog.ts) is used
 *    as a secondary signal: `repsWeight`/`timeWeight` mean the set requires a
 *    logged weight, so that entry cannot be `bodyweight` or `band`; `repsOnly`
 *    /`time` mean weight is optional, consistent with (but not proof of)
 *    `bodyweight`/`band`.
 *  - An unloaded movement is `bodyweight` (`Forearm Plank`, `Dips`,
 *    `Pull-Ups`).
 *  - Every genuinely ambiguous call (movement admits two defensible
 *    implements, or no listed value fits cleanly) is commented at its entry
 *    and listed in full in task-3-report.md for the audit gate. Nothing here
 *    is invented — every non-mechanical entry has one line of reasoning.
 */
import type { Equipment } from '../types'

export const EQUIPMENT_BY_ID: Record<string, Equipment> = {
  // --- Chest ---
  'barbell-bench-press': 'barbell',
  'dumbbell-bench-press': 'dumbbell',
  'incline-barbell-press': 'barbell',
  'incline-dumbbell-press': 'dumbbell',
  'decline-dumbbell-press': 'dumbbell',
  'machine-chest-press': 'machine',
  'cable-crossover-fly': 'cable',
  'machine-chest-fly': 'machine',
  'dumbbell-flyes': 'dumbbell',
  // Unloaded push-up variants — tracks: repsOnly, no equipment implied.
  'standard-push-up': 'bodyweight',
  'decline-push-up': 'bodyweight',
  'diamond-push-up': 'bodyweight',
  'archer-push-up': 'bodyweight',
  // Unweighted dip — tracks: repsOnly.
  'chest-dips': 'bodyweight',
  // Self-resistance palm press, no external implement — tracks: time.
  'isometric-chest-squeeze': 'bodyweight',
  // Isometric hold at the bottom of a push-up — tracks: time.
  'static-hold-push-up': 'bodyweight',

  // --- Legs (barbell-deadlift sits standalone in the generated ordering) ---
  'barbell-deadlift': 'barbell',

  // --- Back ---
  'bent-over-barbell-row': 'barbell',
  // AMBIGUOUS: machine vs. a barbell landmine attachment. Picking machine —
  // "T-Bar Row" in ordinary commercial-gym usage names the dedicated
  // chest-supported, plate-loaded T-bar row machine.
  't-bar-row': 'machine',
  // Pendlay Row is a strict dead-stop barbell row; Seal Row is the same
  // movement performed prone on a raised bench — both barbell.
  'seal-row-pendlay-row': 'barbell',
  'dumbbell-row': 'dumbbell',
  'cable-lat-pulldown': 'cable',
  'seated-cable-row': 'cable',
  'machine-row': 'machine',
  'pull-ups': 'bodyweight',
  'chin-ups': 'bodyweight',
  'inverted-bodyweight-row': 'bodyweight',
  // Base hyperextension — tracks: repsOnly, no external load implied.
  'back-extensions': 'bodyweight',
  'superman-hold': 'bodyweight',
  // Hangs from a bar under own bodyweight only.
  'dead-hang': 'bodyweight',
  'flexed-arm-hang': 'bodyweight',
  // tracks: timeWeight (a logged weight is required), so this cannot be
  // bodyweight. "Batwing" is the isometric hold at the top of a bent-over
  // row, classically performed holding two dumbbells static.
  'batwing-hold': 'dumbbell',

  // --- Legs ---
  'barbell-high-bar-squat': 'barbell',
  // AMBIGUOUS: dumbbell vs. kettlebell — both are common for this movement.
  // WorkoutModels.swift:330 systemImage is "dumbbell.fill" (real evidence,
  // not an activity glyph), so dumbbell is the pick.
  'goblet-squat': 'dumbbell',
  'machine-leg-press': 'machine',
  // AMBIGUOUS, and not a clean fit for any single value: this is a barbell
  // box squat with accommodating-resistance bands attached to the bar/rack
  // for reverse-band tension. The tracked "weight" is the barbell load; the
  // band is an accessory, not itself a loggable value, so barbell (not
  // band) is the pick. Known gap: this is the one catalog name that
  // literally contains "Band" but is NOT filed as `band` — a user filtering
  // for `band` equipment will not see it here, by design, not omission.
  'reverse-band-box-squat': 'barbell',
  // AMBIGUOUS: dumbbell vs. barbell. Most commonly loaded by holding a
  // dumbbell in each hand; tracks: repsWeight confirms it is loaded.
  'bulgarian-split-squat': 'dumbbell',
  // AMBIGUOUS: dumbbell vs. barbell. Most commonly loaded with dumbbells at
  // the sides; tracks: repsWeight confirms it is loaded.
  'walking-lunges': 'dumbbell',
  'machine-leg-extension': 'machine',
  // AMBIGUOUS: barbell vs. dumbbell — the addendum's own worked example.
  // Picking barbell: it sits alongside Barbell Deadlift and Barbell Hip
  // Thrust as this user's barbell posterior-chain work.
  'romanian-deadlift-rdl': 'barbell',
  'barbell-hip-thrust': 'barbell',
  // "Lying Hamstring Curl" in ordinary gym usage names the lying leg-curl
  // machine (the seated/lying leg-curl station), not a free-weight variant.
  'lying-hamstring-curl': 'machine',
  'cable-pull-through': 'cable',
  // AMBIGUOUS: machine vs. barbell/dumbbell — the standing calf-raise
  // machine (or plate-loaded calf block) is the standard commercial-gym
  // implement for the standing variant.
  'standing-calf-raise': 'machine',
  // The seated calf-raise machine is the standard implement for this named
  // variant (distinct from a dumbbell-on-knees improvisation).
  'seated-calf-raise': 'machine',
  'pistol-squat': 'bodyweight',
  'bodyweight-jump-squat': 'bodyweight',
  // Anchored bodyweight eccentric — no external load.
  'nordic-hamstring-curl': 'bodyweight',
  'single-leg-glute-bridge': 'bodyweight',
  'bodyweight-edge-raise': 'bodyweight',
  'wall-sit': 'bodyweight',
  'low-squat-hold': 'bodyweight',
  // tracks: timeWeight (a logged weight is required), so this cannot be
  // bodyweight. Pairs with Machine Leg Extension as an isometric hold of
  // the same machine movement.
  'isometric-leg-extension': 'machine',
  'glute-bridge-hold': 'bodyweight',
  'static-lunge-hold': 'bodyweight',
  'calf-raise-hold': 'bodyweight',

  // --- Shoulders ---
  'barbell-overhead-press': 'barbell',
  'seated-dumbbell-press': 'dumbbell',
  // WorkoutModels.swift:357 systemImage "dumbbell.fill" — a floor-seated
  // press typically performed with dumbbells.
  'z-press': 'dumbbell',
  // Arnold Press is definitionally a dumbbell press (the rotating grip is
  // only possible with dumbbells); WorkoutModels.swift:358 confirms
  // "dumbbell.fill".
  'arnold-press': 'dumbbell',
  'machine-shoulder-press': 'machine',
  // WorkoutModels.swift:360 systemImage "dumbbell" — the standard default
  // for a bare "Lateral Raises" is the dumbbell lateral raise.
  'lateral-raises': 'dumbbell',
  'cable-lateral-raise': 'cable',
  // WorkoutModels.swift:362 systemImage "dumbbell.fill".
  'front-raises': 'dumbbell',
  // AMBIGUOUS: barbell vs. cable/dumbbell. Picking barbell — the classic
  // default upright row in general hypertrophy programming.
  'upright-row': 'barbell',
  'cable-face-pulls': 'cable',
  // "Pec Deck" names a specific machine.
  'reverse-pec-deck': 'machine',
  // AMBIGUOUS: dumbbell vs. barbell. WorkoutModels.swift:366 systemImage
  // "dumbbell.fill" is the deciding evidence.
  'shrugs': 'dumbbell',
  'pike-push-up': 'bodyweight',
  'handstand-push-up': 'bodyweight',
  // tracks: timeWeight (a logged weight is required). Isometric hold of the
  // Lateral Raises position — same equipment as that entry.
  'lateral-raise-hold': 'dumbbell',
  // AMBIGUOUS: dumbbell vs. barbell/kettlebell. tracks: timeWeight confirms
  // it is loaded; a dumbbell is the most accessible load for a static
  // overhead lockout hold.
  'overhead-hold': 'dumbbell',

  // --- Arms ---
  // Name states barbell; WorkoutModels.swift:373 systemImage is (inconsistently)
  // "dumbbell.fill" — ignored, because the name is the stronger, explicit
  // signal and this exact contradiction is why systemImage is evidence only
  // where the NAME is silent, never an override of an explicit name.
  'barbell-bicep-curls': 'barbell',
  'dumbbell-alternating-curl': 'dumbbell',
  'cable-bicep-curl': 'cable',
  // WorkoutModels.swift:376 systemImage "dumbbell" — the neutral-grip curl
  // standard is performed with dumbbells.
  'hammer-curls': 'dumbbell',
  // AMBIGUOUS: barbell vs. dumbbell. Picking barbell — the classic gym
  // default is an EZ-curl bar on a preacher bench.
  'preacher-curls': 'barbell',
  // Definitionally a single-arm dumbbell exercise; WorkoutModels.swift:378
  // systemImage "dumbbell.fill" confirms.
  'concentration-curls': 'dumbbell',
  // A "pushdown" is definitionally performed at a cable stack.
  'tricep-pushdown': 'cable',
  'cable-triceps-pushdown': 'cable',
  'barbell-skullcrushers': 'barbell',
  // A bench-press grip variant — barbell by definition.
  'close-grip-bench-press': 'barbell',
  'cable-tricep-extension': 'cable',
  // WorkoutModels.swift:384 systemImage "dumbbell" — the standard kickback
  // is single-arm dumbbell.
  'tricep-kickbacks': 'dumbbell',
  'dips': 'bodyweight',
  'bench-dips': 'bodyweight',
  'bodyweight-pelican-curl': 'bodyweight',
  'tiger-bend-hold': 'bodyweight',
  // AMBIGUOUS: dumbbell vs. barbell. tracks: timeWeight confirms it is
  // loaded; dumbbell is the more common single-arm accessory load for an
  // isometric curl hold.
  'isometric-bicep-curl': 'dumbbell',
  // tracks: timeWeight confirms it is loaded. Pairs with the custom
  // Overhead Tricep Extension entry below, itself dumbbell.
  'triceps-extension-hold': 'dumbbell',
  // tracks: time (NOT timeWeight) — unloaded, a fingertip push-up position hold.
  'fingertip-push-up-hold': 'bodyweight',

  // --- Core ---
  // "Weighted Cable" names the cable-crunch attachment; "weighted" refers to
  // the stack load, not a separate implement.
  'weighted-cable-crunch': 'cable',
  'cable-woodchop': 'cable',
  // AMBIGUOUS, no clean name match: "Bar Press" read as holding a loaded
  // bar/plate overhead during a decline sit-up; tracks: repsWeight confirms
  // a tracked load exists.
  'decline-bar-press-sit-up': 'barbell',
  // Matches the reasoning already on record for this id's TRACKS_OVERRIDES
  // entry in customCatalog.ts: "Source prescribes bodyweight -- '20 total',
  // 'Feet off floor.'"
  'russian-twists': 'bodyweight',
  // Hangs under own bodyweight from a bar.
  'hanging-leg-raise': 'bodyweight',
  'lying-leg-raises': 'bodyweight',
  // AMBIGUOUS / vocabulary gap: an ab wheel is a load-free roller, not a
  // clean match for any of the seven equipment values (same kind of gap
  // customCatalog.ts documents for "hip-abductor" — no key exists).
  // bodyweight is the closest fit: the wheel adds no adjustable load, the
  // resistance is entirely the user's own extended-lever bodyweight.
  'ab-wheel-rollout': 'bodyweight',
  'v-ups': 'bodyweight',
  'v-sit-cross-jab': 'bodyweight',
  'bicycle-crunches': 'bodyweight',
  'crunches': 'bodyweight',
  'straight-arm-plank': 'bodyweight',
  'forearm-plank': 'bodyweight',
  'side-plank': 'bodyweight',
  'hollow-body-hold': 'bodyweight',
  // Known gap, not an oversight: the programme prescription itself permits
  // either ("Cable or band" — WorkoutPlan.swift:102), but the catalog name
  // states "Cable" and the name-agreement rule forces `cable` here — `band`
  // is not reachable for this id even though the user may sometimes use one.
  'cable-pallof-press': 'cable',

  // --- Full Body ---
  'burpees': 'bodyweight',
  // Jumps onto a box under own bodyweight — no external load.
  'box-jumps': 'bodyweight',
  'kettlebell-swings': 'kettlebell',
  // AMBIGUOUS: barbell vs. kettlebell/dumbbell. A bare "Snatch" in general
  // lifting/Olympic-lifting parlance defaults to the barbell snatch;
  // WorkoutModels.swift:415 systemImage "figure.strengthtraining.traditional"
  // is at least consistent (though not itself dumbbell/machine evidence).
  'snatch': 'barbell',
  // A bare "Clean and Jerk" is the barbell Olympic lift by convention.
  'clean-and-jerk': 'barbell',
  'kettlebell-windmill': 'kettlebell',
  // AMBIGUOUS: dumbbell vs. kettlebell/trap-bar/dedicated handles. Dumbbells
  // are the most commonly available loaded-carry implement without
  // dedicated farmer's-walk handles.
  'farmers-walk': 'dumbbell',
  // AMBIGUOUS: dumbbell vs. kettlebell. A single-arm loaded carry; dumbbell
  // is the more accessible default load.
  'suitcase-carry': 'dumbbell',
  'bottoms-up-kettlebell-walk': 'kettlebell',
  'mountain-climbers': 'bodyweight',
  'rowing-machine': 'machine',

  // --- Hand-authored (src/data/customCatalog.ts) ---
  // WorkoutModels.swift:466 ExerciseVisualMetadata: .bodyweight.
  'eccentric-step-down': 'bodyweight',
  // Programme band movement — required by spec (see src/types.ts doc
  // comment on `Equipment`). WorkoutPlan.swift prescribes "Band behind knee".
  'terminal-knee-extension': 'band',
  'clamshells-with-band': 'band',
  // WorkoutModels.swift:469 ExerciseVisualMetadata: .bodyweight.
  'dead-bug': 'bodyweight',
  // AMBIGUOUS: bodyweight vs. dumbbell. Counter-signal: legacy
  // WorkoutModels.swift:473 ExerciseVisualMetadata marks this `.weight`, the
  // opposite of the pick below. customCatalog.ts's own tracks comment on
  // this id already documents overriding that same legacy `.weight` type for
  // completion-blocking reasons ("'12 each leg' on a 40-50cm box ... is
  // commonly unloaded" — an explicit DEVIATION from `.weight`), and this
  // module follows that same documented call for `equipment` too, for
  // consistency, over the legacy signal.
  'step-ups': 'bodyweight',
  // AMBIGUOUS: bodyweight vs. dumbbell. Counter-signal: legacy
  // WorkoutModels.swift:475 ExerciseVisualMetadata also marks this `.weight`
  // — same situation as Step-Ups above, and the same "commonly unloaded"
  // override reasoning customCatalog.ts documents, applied here for
  // consistency rather than re-deriving it.
  'calf-raise-single-leg': 'bodyweight',
  // Seated toe raise off a bench edge — ordinarily unloaded.
  'tibialis-anterior-raise': 'bodyweight',
  'lateral-band-walk': 'band',
  // WorkoutModels.swift:479 ExerciseVisualMetadata: .bodyweight.
  'bird-dog': 'bodyweight',
  // WorkoutModels.swift:480 ExerciseVisualMetadata: .bodyweight.
  'hanging-knee-raise': 'bodyweight',
  // customCatalog.ts's own tracks comment: '"Hinged over." (WorkoutPlan.swift:98)
  // -- a dumbbell movement meaningless without load'.
  'rear-delt-fly': 'dumbbell',
  // customCatalog.ts's own tracks comment: 'systemImage "dumbbell"'.
  'overhead-tricep-extension': 'dumbbell',
}
