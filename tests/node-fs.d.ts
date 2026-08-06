// Minimal ambient shim for the one Node built-in used in tests
// (`readFileSync`, to read legacy-ios/WorkoutPlan.swift in repTarget.test.ts).
//
// There is no `@types/node` anywhere in this project's dependency tree, and
// the task brief forbids adding new dependencies just for this one type. At
// runtime `node:fs` resolves fine under vitest's `environment: 'node'`; this
// shim exists purely to satisfy `tsc --noEmit`.
declare module 'node:fs' {
  export function readFileSync(path: string, encoding: 'utf-8' | 'utf8'): string
}
