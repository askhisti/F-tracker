/**
 * Hand-authored catalog additions for Plan 2a (routines port).
 *
 * Task 2's frozen map (`routineExerciseMap.ts`) marked 12 of the 40 legacy
 * programme exercise names as absent from the generated catalog
 * (`src/data/exercises.json`). This module authors those 12 entries plus a
 * small set of `tracks` corrections to two existing entries.
 *
 * These are NOT written into `exercises.json` because that file is generated
 * by `scripts/extract-exercises.mjs`, and regenerating it would silently
 * destroy hand-authored additions. `src/lib/exercises.ts` merges this module
 * into `ALL_EXERCISES`.
 *
 * Muscle data is transcribed verbatim from the legacy author's own hand-authored
 * tables in `legacy-ios/WorkoutModels.swift` — NOT invented:
 *   - `MuscleActivation` table, ~L185-227 (primary/secondary muscles)
 *   - `ExerciseVisualMetadata` table (`aliases`), ~L463-493 (muscleGroup)
 * Every line was individually verified against the legacy file before transcription.
 *
 * `tracks` values follow `src/engines/setShape.ts`'s completion rules rather
 * than the legacy `type` field mechanically: `repsWeight` requires a weight
 * `> 0` to mark a set complete, so any movement the user may perform unloaded
 * must be `repsOnly` (weight optional) instead, or its sets could never be
 * completed. See each entry's comment for the source prescription reasoning.
 */
import type { Exercise, Tracks } from '../types'

/**
 * The 12 catalog entries Task 2 marked NEW_EXERCISE. `name` is the source
 * name verbatim (as authored in legacy-ios/WorkoutPlan.swift) so each entry
 * stays traceable to the programme; `id` is its kebab-case slug.
 *
 * `equipment` is intentionally NOT authored here: it lives solely in
 * `src/data/equipment.ts` (Plan 2b Task 3), the one place every catalog id's
 * equipment value is decided, and `src/lib/exercises.ts` attaches it to
 * these entries at merge time — same reason `tracks` corrections below are
 * kept in one place (`TRACKS_OVERRIDES`) rather than duplicated.
 */
export const CUSTOM_EXERCISES: Omit<Exercise, 'equipment'>[] = [
  // --- Lower A / Knee Prehab ---
  {
    id: 'eccentric-step-down',
    name: 'Eccentric Step-Down',
    muscleGroup: 'legs',
    // WorkoutModels.swift L199 (MuscleActivation), L466 (ExerciseVisualMetadata: .bodyweight, .legs)
    primaryMuscles: ['quadRectus', 'quadVastusMed'],
    secondaryMuscles: ['glute', 'hamstring'],
    // Bodyweight, "12 each leg" (WorkoutPlan.swift:30) -> repsOnly, matches legacy .bodyweight type.
    tracks: 'repsOnly',
  },
  {
    id: 'terminal-knee-extension',
    name: 'Terminal Knee Extension',
    muscleGroup: 'legs',
    // WorkoutModels.swift L200 (MuscleActivation), L467 (ExerciseVisualMetadata: .bodyweight, .legs)
    primaryMuscles: ['quadVastusMed'],
    secondaryMuscles: ['quadRectus'],
    // Band, "20 each leg" (WorkoutPlan.swift:31) -> repsOnly; band load is not a kg weight.
    tracks: 'repsOnly',
  },
  {
    id: 'clamshells-with-band',
    name: 'Clamshells with Band',
    muscleGroup: 'legs',
    // WorkoutModels.swift L201 (MuscleActivation), L468 (ExerciseVisualMetadata: .bodyweight, .legs)
    // Known vocabulary gap: this is a hip-abductor movement, but the catalog has
    // no hip-abductor/glute-medius key. The legacy author also used `glute` here.
    primaryMuscles: ['glute'],
    secondaryMuscles: ['hamstring'],
    // Band, "20 each side" (WorkoutPlan.swift:32) -> repsOnly, matches legacy .bodyweight type.
    tracks: 'repsOnly',
  },
  {
    id: 'dead-bug',
    name: 'Dead Bug',
    muscleGroup: 'core',
    // WorkoutModels.swift L202 (MuscleActivation), L469 (ExerciseVisualMetadata: .bodyweight, .core)
    primaryMuscles: ['absLower', 'absUpper'],
    secondaryMuscles: ['oblique', 'hipFlex'],
    // Bodyweight, "10 each side" (WorkoutPlan.swift:33) -> repsOnly, matches legacy .bodyweight type.
    tracks: 'repsOnly',
  },

  // --- Lower B / Knee Prehab ---
  {
    id: 'step-ups',
    name: 'Step-Ups',
    muscleGroup: 'legs',
    // WorkoutModels.swift L206 (MuscleActivation), L473 (ExerciseVisualMetadata: .weight, .legs)
    primaryMuscles: ['quadRectus', 'glute'],
    secondaryMuscles: ['hamstring', 'calf'],
    // DEVIATES from legacy .weight type: legacy says weight, but "12 each leg" on a
    // 40-50cm box (WorkoutPlan.swift:75) is commonly unloaded. repsOnly keeps weight
    // optional (so a loaded step-up still records its load) without blocking completion.
    tracks: 'repsOnly',
  },
  {
    id: 'calf-raise-single-leg',
    name: 'Calf Raise Single-Leg',
    muscleGroup: 'legs',
    // WorkoutModels.swift L208 (MuscleActivation), L475 (ExerciseVisualMetadata: .weight, .legs)
    primaryMuscles: ['calf'],
    secondaryMuscles: ['tibialis'],
    // DEVIATES from legacy .weight type: legacy says weight, but "20" single-leg
    // (WorkoutPlan.swift:78) is commonly unloaded — same reasoning as Step-Ups.
    tracks: 'repsOnly',
  },
  {
    id: 'tibialis-anterior-raise',
    name: 'Tibialis Anterior Raise',
    muscleGroup: 'legs',
    // WorkoutModels.swift L209 (MuscleActivation), L476 (ExerciseVisualMetadata: .weight, .legs)
    primaryMuscles: ['tibialis'],
    secondaryMuscles: [],
    // DEVIATES from legacy .weight type: legacy says weight, but "20" seated on a
    // bench edge (WorkoutPlan.swift:79) is commonly unloaded — same reasoning.
    tracks: 'repsOnly',
  },
  {
    id: 'lateral-band-walk',
    name: 'Lateral Band Walk',
    muscleGroup: 'legs',
    // WorkoutModels.swift L211 (MuscleActivation), L478 (ExerciseVisualMetadata: .bodyweight, .legs)
    // Known vocabulary gap: this is a hip-abductor movement, but the catalog has
    // no hip-abductor/glute-medius key. The legacy author also used `glute` here.
    primaryMuscles: ['glute'],
    secondaryMuscles: ['quadVastusLat'],
    // Prescription is "15 steps each way" (WorkoutPlan.swift:81) -- a count, not a
    // duration -- so repsOnly, not time, despite this being a banded endurance drill.
    tracks: 'repsOnly',
  },
  {
    id: 'bird-dog',
    name: 'Bird Dog',
    muscleGroup: 'core',
    // WorkoutModels.swift L212 (MuscleActivation), L479 (ExerciseVisualMetadata: .bodyweight, .core)
    primaryMuscles: ['erector', 'glute'],
    secondaryMuscles: ['absLower', 'oblique'],
    // Bodyweight, "10 each side" (WorkoutPlan.swift:82) -> repsOnly, matches legacy .bodyweight type.
    tracks: 'repsOnly',
  },
  {
    id: 'hanging-knee-raise',
    name: 'Hanging Knee Raise',
    muscleGroup: 'core',
    // WorkoutModels.swift L213 (MuscleActivation), L480 (ExerciseVisualMetadata: .bodyweight, .core)
    primaryMuscles: ['absLower', 'hipFlex'],
    secondaryMuscles: ['absUpper'],
    // Bodyweight, "12-15" (WorkoutPlan.swift:83) -> repsOnly, matches legacy .bodyweight type.
    tracks: 'repsOnly',
  },

  // --- Upper B ---
  {
    id: 'rear-delt-fly',
    name: 'Rear Delt Fly',
    muscleGroup: 'shoulders',
    // WorkoutModels.swift L222 (MuscleActivation), L488 (ExerciseVisualMetadata: .weight, .shoulders)
    primaryMuscles: ['rearDelt', 'rhomboid'],
    secondaryMuscles: ['trapMid'],
    // "Hinged over." (WorkoutPlan.swift:98) -- a dumbbell movement meaningless
    // without load, so repsWeight (requiring the weight) is correct discipline.
    tracks: 'repsWeight',
  },
  {
    id: 'overhead-tricep-extension',
    name: 'Overhead Tricep Extension',
    muscleGroup: 'arms',
    // WorkoutModels.swift L224 (MuscleActivation), L490 (ExerciseVisualMetadata: .weight, .arms)
    primaryMuscles: ['tricep'],
    secondaryMuscles: [],
    // Free-weight overhead extension (WorkoutModels.swift:490, systemImage "dumbbell")
    // -- meaningless without load, so repsWeight is correct discipline.
    tracks: 'repsWeight',
  },
]

/**
 * `tracks` corrections to two EXISTING generated catalog entries.
 *
 * `src/data/exercises.json` cannot be edited directly (see module doc above),
 * so these overrides are applied during the merge in `src/lib/exercises.ts`.
 * Only `tracks` changes — `id`, `name`, `muscleGroup`, and muscle arrays are
 * left untouched; those mappings were already audited and are correct.
 *
 * `cable-pallof-press` is generated as `timeWeight` because of the
 * `'Cable Pallof Press'` entry in `src/data/timeWeightOverrides.ts`
 * (a generation-time override applied by `scripts/extract-exercises.mjs`).
 * The override below deliberately reverses that generation-time decision —
 * this merge-time override wins.
 */
export const TRACKS_OVERRIDES: ReadonlyArray<{ id: string; tracks: Tracks; reason: string }> = [
  {
    id: 'russian-twists',
    tracks: 'repsOnly',
    // Was repsWeight. Source prescribes bodyweight -- "20 total", "Feet off floor."
    // (WorkoutPlan.swift:103). repsWeight requires weight > 0 to complete a set
    // (setShape.ts), so the set could never be marked complete without inventing a load.
    reason: 'WorkoutPlan.swift:103 prescribes bodyweight ("20 total", "Feet off floor.") — repsWeight would require a fabricated load to ever complete a set',
  },
  {
    id: 'cable-pallof-press',
    tracks: 'repsOnly',
    // Was timeWeight. Source prescribes "12 each side" (WorkoutPlan.swift:102) and
    // permits a band. timeWeight sets reps to 'hidden' (setShape.ts), so the
    // prescribed rep count could never be recorded at all.
    reason: 'WorkoutPlan.swift:102 prescribes "12 each side" reps, not a duration — timeWeight hides the reps field entirely, so the prescription cannot be recorded',
  },
]
