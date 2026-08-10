// Minimal ambient shim for the one Node built-in used in tests
// (`readFileSync`, to read legacy-ios/WorkoutPlan.swift in repTarget.test.ts).
//
// There is no `@types/node` anywhere in this project's dependency tree, and
// the task brief forbids adding new dependencies just for this one type. At
// runtime `node:fs` resolves fine under vitest's `environment: 'node'`; this
// shim exists purely to satisfy `tsc --noEmit`.
// TODO: delete this file the moment `@types/node` enters the dependency tree.
// It is an ambient `declare module`, so it would then be a duplicate
// declaration of a real one and TypeScript will merge (or conflict with) it
// silently rather than pointing here. Task 1 flagged this; Task 8 recorded it.
declare module 'node:fs' {
  export function readFileSync(path: string, encoding: 'utf-8' | 'utf8'): string
  /** Node >= 20 recursive listing; entries are paths relative to `path`. */
  export function readdirSync(path: string, options: { recursive: true }): string[]
}
