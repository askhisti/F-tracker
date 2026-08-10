import { describe, it, expect } from 'vitest'
import { readdirSync, readFileSync } from 'node:fs'

/**
 * The parts of `docs/superpowers/specs/2026-08-05-design-contract.md` and the
 * engine boundaries that were being checked by hand, once per audit, with a
 * grep. Task 8 turned them into tests so they hold for every later plan
 * instead of only on the day someone remembered to look.
 *
 * These are static-source checks by nature — the browser-side halves (rendered
 * geometry, real computed colours, touch targets) live in
 * `e2e/integration.spec.ts`, because a design defect that only exists at
 * layout time cannot be caught by reading files. Both halves are needed: this
 * project once shipped a load spine at zero height past a clean static review.
 */

function sourceFiles(dir: string, extensions: string[]): string[] {
  return readdirSync(dir, { recursive: true })
    .map((entry) => `${dir}/${entry.split('\\').join('/')}`)
    .filter((path) => extensions.some((ext) => path.endsWith(ext)))
}

const CSS_FILES = sourceFiles('src', ['.css'])
const CODE_FILES = sourceFiles('src', ['.ts', '.tsx'])

/** `path` -> its text, with the line numbers a failure message needs. */
function lines(path: string): { n: number; text: string }[] {
  return readFileSync(path, 'utf-8').split(/\r?\n/).map((text, i) => ({ n: i + 1, text }))
}

describe('design contract §3 — every colour comes from tokens.css', () => {
  it('has no raw hex colour anywhere in src outside tokens.css', () => {
    const offenders: string[] = []
    for (const path of [...CSS_FILES, ...CODE_FILES]) {
      if (path.endsWith('styles/tokens.css')) continue
      for (const { n, text } of lines(path)) {
        if (/#[0-9a-fA-F]{3,8}\b/.test(text)) offenders.push(`${path}:${n}: ${text.trim()}`)
      }
    }
    expect(offenders).toEqual([])
  })

  it('names a load-tier colour only in the tinting engine, never in a component', () => {
    // §2: colour means load, and `loadTier`/`loadTierVar` are the only things
    // allowed to decide which load colour applies. A component that reaches
    // for `var(--load-20)` directly has made that decision somewhere the
    // engine's tests cannot see.
    const offenders: string[] = []
    for (const path of [...CSS_FILES, ...CODE_FILES]) {
      if (path.endsWith('styles/tokens.css') || path.endsWith('engines/load.ts')) continue
      for (const { n, text } of lines(path)) {
        if (/--load-/.test(text)) offenders.push(`${path}:${n}: ${text.trim()}`)
      }
    }
    expect(offenders).toEqual([])
  })
})

describe('engine boundaries — no screen recomputes what an engine owns', () => {
  it('does no arithmetic on a weight outside src/engines', () => {
    // Two screens once hand-rolled `weight * reps`, losing `setVolumeKg`'s
    // sign and NaN guards along with it. `setVolumeKg` is the only place a
    // weight may be multiplied.
    const offenders: string[] = []
    for (const path of CODE_FILES) {
      if (path.startsWith('src/engines/')) continue
      for (const { n, text } of lines(path)) {
        if (/\bweight\b\s*\*|\*\s*[\w.]*\bweight\b/.test(text)) {
          offenders.push(`${path}:${n}: ${text.trim()}`)
        }
      }
    }
    expect(offenders).toEqual([])
  })

  it('never calls tracksFor without first resolving the exercise', () => {
    // `tracksFor` throws on an unknown id, which blanks the screen mid-render.
    // Every call site must go through `exerciseById` (or an already-resolved
    // catalog entry's own `tracks`) first.
    //
    // Stated honestly: **no screen calls `tracksFor` today** — History,
    // Progress and Today all resolve via `exerciseById` and read `.tracks` off
    // the entry, which is why the audit found nothing to fix. So this passes
    // with nothing to check, and is a guard against the next author reaching
    // for the convenient one-liner, not evidence of present coverage.
    const offenders: string[] = []
    for (const path of CODE_FILES) {
      if (path.startsWith('src/lib/') || path.startsWith('src/engines/')) continue
      const text = readFileSync(path, 'utf-8')
      if (/\btracksFor\s*\(/.test(text) && !/\bexerciseById\s*\(/.test(text)) {
        offenders.push(path)
      }
    }
    expect(offenders).toEqual([])
  })
})

describe('data-testid hygiene', () => {
  /**
   * A testid written at two different places in `src/` is either a list item
   * (fine — the e2e suite scopes those) or two unrelated pieces of UI that
   * have collided on one name (not fine: `getByTestId` then resolves to
   * whichever renders first and the test silently checks the wrong thing).
   *
   * The two entries below are the same logical control rendered by mutually
   * exclusive branches of one ternary, so only one is ever in the DOM. The
   * runtime counterpart of this check — that nothing collides in a live DOM on
   * any screen — is in `e2e/integration.spec.ts`.
   */
  const KNOWN_BRANCHED_TESTIDS = ['progress-screen', 'start-workout']

  it('declares every duplicated static testid deliberately', () => {
    const counts = new Map<string, string[]>()
    for (const path of CODE_FILES) {
      for (const { n, text } of lines(path)) {
        for (const m of text.matchAll(/(?:data-testid|testId)=["']([^"']+)["']/g)) {
          const id = m[1]!
          counts.set(id, [...(counts.get(id) ?? []), `${path}:${n}`])
        }
      }
    }

    const duplicated = [...counts.entries()]
      .filter(([, sites]) => sites.length > 1)
      .map(([id, sites]) => `${id} (${sites.join(', ')})`)
      .sort()

    expect(duplicated.map((d) => d.split(' ')[0])).toEqual(KNOWN_BRANCHED_TESTIDS)
  })
})
