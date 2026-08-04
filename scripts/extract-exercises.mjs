import { readFileSync, writeFileSync } from 'node:fs'
import { TIME_WEIGHT_OVERRIDES } from '../src/data/timeWeightOverrides.ts'

const SRC = 'legacy-ios/WorkoutModels.swift'
const OUT = 'src/data/exercises.json'

const swift = readFileSync(SRC, 'utf8')

// 1. Catalog entries: name, muscleGroup, type
const defRe =
  /ExerciseDefinition\(name:\s*"([^"]+)",\s*muscleGroup:\s*\.(\w+),\s*type:\s*\.(\w+)/g
const defs = [...swift.matchAll(defRe)].map(([, name, muscleGroup, type]) => ({
  name, muscleGroup, type,
}))

// 2. Muscle activation, keyed by exercise name
const actRe =
  /"([^"]+)":\s*MuscleActivation\(primary:\s*\[([^\]]*)\],\s*secondary:\s*\[([^\]]*)\]\)/g
const muscles = new Map()
for (const [, name, primary, secondary] of swift.matchAll(actRe)) {
  const split = (s) =>
    s.split(',').map((m) => m.trim().replace(/^\./, '')).filter(Boolean)
  muscles.set(name, { primary: split(primary), secondary: split(secondary) })
}

const slug = (name) =>
  name.toLowerCase()
      .replace(/'/g, '')
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/^-|-$/g, '')

const overrides = new Set(TIME_WEIGHT_OVERRIDES)

const tracksFor = ({ name, type }) => {
  if (type === 'weight') return 'repsWeight'
  if (type === 'bodyweight') return 'repsOnly'
  if (type === 'time') return overrides.has(name) ? 'timeWeight' : 'time'
  throw new Error(`Unknown ExerciseType "${type}" for "${name}"`)
}

const exercises = defs.map((d) => {
  const m = muscles.get(d.name)
  if (!m) throw new Error(`No MuscleActivation entry for "${d.name}"`)
  return {
    id: slug(d.name),
    name: d.name,
    muscleGroup: d.muscleGroup,
    primaryMuscles: m.primary,
    secondaryMuscles: m.secondary,
    tracks: tracksFor(d),
  }
})

// Fail loudly rather than emitting a bad catalog
if (exercises.length !== 118) {
  throw new Error(`Expected 118 exercises, extracted ${exercises.length}`)
}
const ids = new Set(exercises.map((e) => e.id))
if (ids.size !== 118) throw new Error(`Slug collision: ${118 - ids.size} duplicate id(s)`)

for (const name of overrides) {
  if (!exercises.some((e) => e.name === name)) {
    throw new Error(`Override "${name}" matches no catalog exercise — typo?`)
  }
}

writeFileSync(OUT, JSON.stringify(exercises, null, 2) + '\n')
console.log(`Wrote ${exercises.length} exercises to ${OUT}`)
