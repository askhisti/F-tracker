/**
 * Exercises typed `.time` in the legacy Swift source that also carry external
 * load, so a set must capture BOTH duration and weight.
 *
 * Everything else typed `.time` records duration only.
 * Reviewed against the full 27-item `.time` list — see the audit gate on Task 3.
 */
export const TIME_WEIGHT_OVERRIDES: readonly string[] = [
  "Farmer's Walk",
  'Suitcase Carry',
  'Bottoms-Up Kettlebell Walk',
  'Overhead Hold',
  'Batwing Hold',
  'Lateral Raise Hold',
  'Triceps Extension Hold',
  'Isometric Leg Extension',
  // Superseded at merge time: src/data/customCatalog.ts TRACKS_OVERRIDES forces
  // cable-pallof-press back to 'repsOnly' — the programme prescribes reps
  // ("12 each side"), not a duration — and that merge-time override wins.
  // Removing this entry will NOT restore timeWeight.
  'Cable Pallof Press',
  'Isometric Bicep Curl',
] as const
