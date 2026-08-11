/**
 * Maps the 40 exercise names authored in legacy-ios/WorkoutPlan.swift to the
 * app's exercise catalog: the 118 generated entries in
 * src/data/exercises.json plus the 12 hand-authored entries in
 * src/data/customCatalog.ts that Task 3 wrote for the movements the
 * generated catalog genuinely lacked.
 *
 * A mapping is a same-MOVEMENT match, not a same-NAME match: equipment
 * (dumbbell vs cable vs machine), unilateral vs bilateral, and bent-knee vs
 * straight-leg all count as different movements. Where a judgement call was
 * required, the reasoning is in a `//` comment above that entry — see the
 * task-2 brief, section B4, for the full candidate lists that were weighed.
 * Those comments are the audit trail for an audit-gated decision and are
 * preserved verbatim even though their target ids now point at
 * customCatalog.ts entries rather than the NEW_EXERCISE marker they were
 * originally written against.
 */

export interface RoutineExerciseMapping {
  /** The name exactly as authored in legacy-ios/WorkoutPlan.swift. */
  source: string
  /** A catalog exercise id (src/data/exercises.json or src/data/customCatalog.ts). */
  target: string
  /** Only for the two "… or …" compound names: the alternative that was dropped,
   *  as a sentence Task 4 appends to the routine exercise's note. null otherwise. */
  alternativeNote: string | null
}

export const ROUTINE_EXERCISE_MAP: readonly RoutineExerciseMapping[] = [
  // --- Lower A ---
  { source: 'Back Squat', target: 'barbell-high-bar-squat', alternativeNote: null },
  { source: 'Bulgarian Split Squat', target: 'bulgarian-split-squat', alternativeNote: null },
  { source: 'Leg Press', target: 'machine-leg-press', alternativeNote: null },
  { source: 'Walking Lunge', target: 'walking-lunges', alternativeNote: null },
  // Bodyweight step-down drill with a 4-second eccentric hold on one leg — no such
  // exercise, single-leg or otherwise, exists in the catalog.
  { source: 'Eccentric Step-Down', target: 'eccentric-step-down', alternativeNote: null },
  // Banded VMO-isolation drill (knee extension against band resistance behind the
  // knee) — not the same movement as any machine leg extension in the catalog.
  { source: 'Terminal Knee Extension', target: 'terminal-knee-extension', alternativeNote: null },
  // Side-lying hip abduction with a band around the knees — no equivalent in the catalog.
  { source: 'Clamshells with Band', target: 'clamshells-with-band', alternativeNote: null },
  // Supine anti-extension core drill (opposite-arm/leg reach, low back pinned to floor)
  // — absent from the catalog. NOT "Dead Hang" (a passive bar hang for grip/shoulders);
  // that name-match was explicitly called out as absurd in the task brief.
  { source: 'Dead Bug', target: 'dead-bug', alternativeNote: null },
  { source: 'Plank', target: 'forearm-plank', alternativeNote: null },

  // --- Upper A ---
  { source: 'Barbell Bench Press', target: 'barbell-bench-press', alternativeNote: null },
  { source: 'Barbell Bent-Over Row', target: 'bent-over-barbell-row', alternativeNote: null },
  { source: 'Incline DB Press', target: 'incline-dumbbell-press', alternativeNote: null },
  { source: 'Seated Cable Row', target: 'seated-cable-row', alternativeNote: null },
  // Unqualified equipment in the source name means dumbbell, not cable — the catalog's
  // plain "Lateral Raises" is that unqualified/DB entry (Cable Lateral Raise is a
  // different equipment, Lateral Raise Hold is an isometric hold, not a rep movement).
  { source: 'DB Lateral Raise', target: 'lateral-raises', alternativeNote: null },
  { source: 'Face Pulls', target: 'cable-face-pulls', alternativeNote: null },
  { source: 'Tricep Pushdown', target: 'tricep-pushdown', alternativeNote: null },
  // Compound name: barbell variant is the primary target since it is named first;
  // the dumbbell alternative is recorded in alternativeNote per the source note's
  // "3-second negative" instruction, which applies to either implement.
  {
    source: 'Barbell or DB Curl',
    target: 'barbell-bicep-curls',
    alternativeNote: 'Dumbbells work equally well.',
  },
  { source: 'Ab Wheel Rollout', target: 'ab-wheel-rollout', alternativeNote: null },
  { source: 'Side Plank', target: 'side-plank', alternativeNote: null },

  // --- Lower B ---
  { source: 'Deadlift', target: 'barbell-deadlift', alternativeNote: null },
  { source: 'Romanian Deadlift', target: 'romanian-deadlift-rdl', alternativeNote: null },
  // Weighted box step-up, not a name-match to Pull-Ups (an unrelated upper-body pull) —
  // no step-up exercise of any kind exists in the catalog.
  { source: 'Step-Ups', target: 'step-ups', alternativeNote: null },
  { source: 'Single-Leg Glute Bridge', target: 'single-leg-glute-bridge', alternativeNote: null },
  // Equipment: "Leg Curl" unqualified is the standard weighted machine hamstring curl
  // (Lying Hamstring Curl). Nordic Hamstring Curl is an unweighted, feet-anchored
  // bodyweight eccentric exercise — a different movement, not a Leg Curl variant.
  { source: 'Leg Curl', target: 'lying-hamstring-curl', alternativeNote: null },
  // Unilateral vs bilateral: Standing Calf Raise, Seated Calf Raise, and Calf Raise
  // Hold are all bilateral (or an isometric hold) — no single-leg variant exists.
  { source: 'Calf Raise Single-Leg', target: 'calf-raise-single-leg', alternativeNote: null },
  // Seated dorsiflexion drill for anterior shin/ankle — no such movement in the catalog.
  { source: 'Tibialis Anterior Raise', target: 'tibialis-anterior-raise', alternativeNote: null },
  { source: 'Wall Sit at 45 degrees', target: 'wall-sit', alternativeNote: null },
  // Banded lateral hip-abductor walk — no equivalent in the catalog.
  { source: 'Lateral Band Walk', target: 'lateral-band-walk', alternativeNote: null },
  // Quadruped anti-rotation drill (opposite arm/leg extension) — no equivalent in the catalog.
  { source: 'Bird Dog', target: 'bird-dog', alternativeNote: null },
  // Bent-knee vs straight-leg: the catalog's Hanging Leg Raise is the straight-leg
  // hanging variant, and Lying Leg Raises is a different apparatus (lying, not
  // hanging) — neither is the bent-knee hanging knee raise the source specifies.
  { source: 'Hanging Knee Raise', target: 'hanging-knee-raise', alternativeNote: null },

  // --- Upper B ---
  // Compound name: bodyweight pull-ups is the primary target — the source note
  // ("add weight when bodyweight pull-ups are easy") frames pull-ups as the base
  // movement and lat pulldown as the regression, recorded in alternativeNote.
  {
    source: 'Weighted Pull-Ups or Lat Pulldown',
    target: 'pull-ups',
    alternativeNote: 'Lat pulldown is an acceptable substitute.',
  },
  { source: 'Barbell Overhead Press', target: 'barbell-overhead-press', alternativeNote: null },
  // Single plausible candidate and an exact movement match: Dumbbell Row is the
  // one-arm, bench-supported row the source name describes.
  { source: 'DB Single-Arm Row', target: 'dumbbell-row', alternativeNote: null },
  { source: 'Dips', target: 'dips', alternativeNote: null },
  // Equipment: Reverse Pec Deck is a machine; the catalog has no free-weight or
  // unqualified rear-delt fly. Elsewhere the catalog does split equipment variants
  // when they exist (Lateral Raises vs Cable Lateral Raise), so this absence is
  // real rather than an oversight — a machine substitute is not the same movement.
  { source: 'Rear Delt Fly', target: 'rear-delt-fly', alternativeNote: null },
  { source: 'Hammer Curl', target: 'hammer-curls', alternativeNote: null },
  // The source movement is free-weight overhead — WorkoutModels.swift:490,
  // systemImage "dumbbell". No catalog entry is an overhead (shoulder-flexed)
  // elbow extension: the two cable entries and tricep-pushdown are shoulder-neutral
  // downward movements, tricep-kickbacks is shoulder-extended, and
  // triceps-extension-hold is isometric. Therefore NEW.
  { source: 'Overhead Tricep Extension', target: 'overhead-tricep-extension', alternativeNote: null },
  { source: 'DB Shrugs', target: 'shrugs', alternativeNote: null },
  { source: 'Pallof Press', target: 'cable-pallof-press', alternativeNote: null },
  { source: 'Russian Twist', target: 'russian-twists', alternativeNote: null },
]

const bySource = new Map(ROUTINE_EXERCISE_MAP.map((m) => [m.source, m.target]))

/** Throws on an unknown source name — a silent miss here would drop an exercise from the seed. */
export function resolveSourceName(source: string): string {
  const target = bySource.get(source)
  if (target === undefined) {
    throw new Error(`Unknown routine exercise source name: ${source}`)
  }
  return target
}
