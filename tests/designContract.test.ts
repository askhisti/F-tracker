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

/**
 * Same, with comments blanked out — for scans whose pattern would otherwise
 * match prose. The widened weight-arithmetic pattern needs this: a JSDoc line
 * like `* bodyweight-only session` matches "`*` followed by a name ending in
 * weight" perfectly well, and that is a sentence, not a multiplication.
 *
 * Block comments are replaced space-for-space so reported line numbers still
 * point at the right line. The `[^:]` guard on the line-comment pattern keeps
 * it from eating a `https://` URL.
 */
function codeLines(path: string): { n: number; text: string }[] {
  const withoutBlocks = readFileSync(path, 'utf-8')
    .replace(/\/\*[\s\S]*?\*\//g, (block) => block.replace(/[^\n]/g, ' '))
  return withoutBlocks.split(/\r?\n/).map((text, i) => ({
    n: i + 1,
    text: text.replace(/(^|[^:])\/\/.*$/, '$1'),
  }))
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

  /**
   * KNOWN DEFERRED VIOLATION — do not quietly widen this list.
   *
   * `src/components/SetRow.module.css` paints a *completed* set with
   * `--success`, which `tokens.css` defines as `var(--load-10)`. So a completed
   * set reads in the 10 kg tier colour whatever it actually weighed: a
   * bodyweight Russian Twists set (RULING C) completes green while its own load
   * spine correctly reads `--load-none` grey — two colours on one row meaning
   * two different things.
   *
   * Left in place deliberately. It is pre-existing (byte-identical at this
   * branch's start point, `c29a541`) and outside Plan 2a's surfaces, and the
   * resolution is a **spec clarification to contract §3**, not a code change an
   * audit gate should pick unilaterally. §2's operative rule — "a load tint
   * applies only to a weight that could physically sit on a bar" — already
   * settles that a completion state may not carry one; §3 introduces
   * `--success`/`--pr`/`--danger` without ever saying *where* they may be used,
   * and that is the gap to close.
   *
   * Recorded as an exception rather than by narrowing the pattern, so the scan
   * still fails on any *new* violation. See the Task 8 report, finding F2.
   */
  const KNOWN_ALIAS_EXCEPTIONS = ['src/components/SetRow.module.css']

  it('names a load colour — or one of its aliases — only in the tinting engine', () => {
    // §2: colour means load, and `loadTier`/`loadTierVar` are the only things
    // allowed to decide which load colour applies. A component that reaches for
    // `var(--load-20)` directly has made that decision somewhere the engine's
    // tests cannot see.
    //
    // `--success`, `--pr` and `--danger` are scanned too: `tokens.css` defines
    // all three as aliases of load colours ("reuses load colours so nothing new
    // is introduced"), so banning only `--load-*` let the same five colours in
    // through a second door — which is exactly how the SetRow case above went
    // unnoticed through a whole design pass.
    const LOAD_COLOUR_RE = /--load-|--success\b|--pr\b|--danger\b/
    const offenders: string[] = []
    for (const path of [...CSS_FILES, ...CODE_FILES]) {
      if (path.endsWith('styles/tokens.css') || path.endsWith('engines/load.ts')) continue
      if (KNOWN_ALIAS_EXCEPTIONS.includes(path)) continue
      for (const { n, text } of lines(path)) {
        if (LOAD_COLOUR_RE.test(text)) offenders.push(`${path}:${n}: ${text.trim()}`)
      }
    }
    expect(offenders).toEqual([])
  })

  it('confines the deferred alias violation to SetRow, and fails if it is ever fixed', () => {
    // Pins the exemption itself, so the known violation cannot silently spread
    // to a second file under cover of the list, and so that fixing SetRow makes
    // this fail loudly rather than leaving a stale exemption behind. A raw
    // `--load-*` token must still appear nowhere, exception or not.
    const offenders: string[] = []
    for (const path of KNOWN_ALIAS_EXCEPTIONS) {
      for (const { n, text } of lines(path)) {
        if (/--load-/.test(text)) offenders.push(`${path}:${n}: raw load token, not just an alias`)
      }
    }
    expect(offenders).toEqual([])

    expect(
      readFileSync('src/components/SetRow.module.css', 'utf-8'),
      'the exemption is stale — SetRow no longer names --success, so delete it from KNOWN_ALIAS_EXCEPTIONS',
    ).toMatch(/--success\b/)
  })
})

describe('engine boundaries — no screen recomputes what an engine owns', () => {
  it('does no arithmetic on a weight outside src/engines', () => {
    // Two screens once hand-rolled `weight * reps`, losing `setVolumeKg`'s
    // sign and NaN guards along with it. `setVolumeKg` is the only place a
    // weight may be multiplied.
    //
    // Matches the aggregate names too, not just a bare `weight`:
    // `heaviestWeight * n` and `weightKg * n` are the same defect, and
    // `heaviestWeight` is precisely the value contract §2 forbids aggregating
    // ("never to an aggregate, a total, or a count").
    const WEIGHT_MULTIPLY_RE = /[\w.]*[Ww]eight(?:Kg)?\b\s*\*|\*\s*[\w.]*[Ww]eight(?:Kg)?\b/
    const offenders: string[] = []
    for (const path of CODE_FILES) {
      if (path.startsWith('src/engines/')) continue
      for (const { n, text } of codeLines(path)) {
        if (WEIGHT_MULTIPLY_RE.test(text)) offenders.push(`${path}:${n}: ${text.trim()}`)
      }
    }
    expect(offenders).toEqual([])
  })

  it('keeps tracksFor unreachable from any screen or component', () => {
    // `tracksFor` throws on an unknown exercise id, which blanks the screen
    // mid-render. Every screen must resolve through `exerciseById` (which
    // returns `undefined` for an unknown id) and read `.tracks` off the entry.
    //
    // This asserts *reachability*, not co-occurrence. An earlier version
    // flagged a file only if it contained `tracksFor(` AND lacked
    // `exerciseById(` anywhere — which permanently exempted every screen that
    // could have the defect, since Today, History and Progress all already call
    // `exerciseById`. An author could add a bare `tracksFor(id)` to any of them
    // and the test stayed green. Banning the *import* cannot be defeated that
    // way: outside `src/lib` and `src/engines` there is no way to name the
    // function at all without one.
    //
    // Comments are unaffected — three screens mention `tracksFor` in prose
    // explaining exactly this rule, and none of those are imports or member
    // accesses. `src/engines/volume.ts` takes it as a *parameter* rather than
    // importing it, which is the correct shape and equally unaffected (and was
    // invisible to the old `tracksFor(` pattern, which never matched
    // `tracksFor)`).
    const NAMED_IMPORT_RE = /import\s+(?:type\s+)?\{([^}]*)\}\s*from/g
    const offenders: string[] = []

    for (const path of CODE_FILES) {
      if (path.startsWith('src/lib/') || path.startsWith('src/engines/')) continue
      const text = readFileSync(path, 'utf-8')

      for (const m of text.matchAll(NAMED_IMPORT_RE)) {
        const bindings = m[1]!.split(',').map((b) => b.trim().split(/\s+as\s+/)[0]!.trim())
        if (bindings.includes('tracksFor')) offenders.push(`${path}: named import of tracksFor`)
      }
      // …and the namespace-import route round it (`import * as ex from
      // '../lib/exercises'`, then `ex.tracksFor(id)`).
      if (/\.\s*tracksFor\b/.test(text)) offenders.push(`${path}: member access .tracksFor`)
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

describe('iOS Safari zoom floor — no input/textarea font-size below 16px', () => {
  // Plan 2c Task 1, closing PLAN2B-COMPLETE.md follow-up 1: iOS Safari zooms
  // the whole page in when a focused text input is under 16px, and never
  // zooms back out. `--text-input` (tokens.css) is the 16px floor every such
  // input must use instead of `--text-m` (15px) or anything smaller. This is
  // the static half of the guarantee — mirrors this file's own header note
  // that a layout defect needs both a source scan AND a rendered-geometry
  // check; there is none of the latter here because font-size, unlike a
  // spine height, never depends on layout to resolve.
  const MODULE_CSS_FILES = CSS_FILES.filter((path) => path.endsWith('.module.css'))

  it('scans a non-empty list of *.module.css files', () => {
    // The lesson this file's own header already states: a scan whose file
    // list silently goes empty passes vacuously, which is worse than no
    // test at all — it reads as coverage that was never actually run.
    expect(MODULE_CSS_FILES.length).toBeGreaterThan(0)
  })

  /** Comments replaced space-for-space (newlines kept, so reported line
   *  numbers still point at the right line) — the same trick `codeLines`
   *  above uses for `.ts`/`.tsx`, needed here too: a CSS comment can contain
   *  prose mentioning "input" without being a rule at all. */
  function stripCssComments(text: string): string {
    return text.replace(/\/\*[\s\S]*?\*\//g, (block) => block.replace(/[^\n]/g, ' '))
  }

  /** Resolves a `font-size` declaration's value to a px number: a bare
   *  `var(--text-*)` token (looked up in `tokens.css`), a literal `rem`
   *  (× 16, the un-overridden root font size), or a literal `px`. Returns
   *  `null` for anything else, which the caller treats as its own failure —
   *  an unresolvable font-size on an input is exactly the kind of thing this
   *  scan exists to catch, not to shrug past.
   */
  function resolvePx(rawValue: string, tokens: ReadonlyMap<string, string>): number | null {
    const value = rawValue.trim()
    const varMatch = value.match(/^var\((--[\w-]+)\)$/)
    if (varMatch) {
      const resolved = tokens.get(varMatch[1]!)
      return resolved === undefined ? null : resolvePx(resolved, tokens)
    }
    const remMatch = value.match(/^([\d.]+)rem$/)
    if (remMatch) return parseFloat(remMatch[1]!) * 16
    const pxMatch = value.match(/^([\d.]+)px$/)
    if (pxMatch) return parseFloat(pxMatch[1]!)
    return null
  }

  it('never lets an input/textarea/search selector resolve below 16px', () => {
    const tokensText = readFileSync('src/styles/tokens.css', 'utf-8')
    const tokens = new Map<string, string>()
    for (const m of tokensText.matchAll(/(--text-[\w-]+):\s*([^;]+);/g)) {
      tokens.set(m[1]!, m[2]!.trim())
    }
    // Sanity check on the map itself: if tokens.css's own format ever
    // changes shape, this scan must fail loudly (no tokens resolved) rather
    // than silently pass every file because every `var(...)` fails to
    // resolve and gets reported as its own offender by accident, or —
    // worse — because a bug elsewhere made `tokens` empty by construction.
    expect(tokens.size).toBeGreaterThan(0)

    const offenders: string[] = []
    for (const path of MODULE_CSS_FILES) {
      const text = stripCssComments(readFileSync(path, 'utf-8'))
      for (const m of text.matchAll(/font-size:\s*([^;]+);/g)) {
        const declIndex = m.index!
        const openBrace = text.lastIndexOf('{', declIndex)
        if (openBrace === -1) continue
        // The selector immediately enclosing this declaration — not
        // necessarily the whole rule text back to the top of the file, and
        // not confused by an outer `@media` wrapper, since that only adds
        // an earlier `{` that `lastIndexOf` from `declIndex` never reaches.
        const prevClose = text.lastIndexOf('}', openBrace)
        const selector = text.slice(prevClose + 1, openBrace).trim()
        if (!/input|textarea|search/i.test(selector)) continue

        const lineNumber = text.slice(0, declIndex).split(/\r?\n/).length
        const px = resolvePx(m[1]!, tokens)
        if (px === null) {
          offenders.push(`${path}:${lineNumber}: unresolvable font-size "${m[1]!.trim()}" on selector "${selector}"`)
        } else if (px < 16) {
          offenders.push(`${path}:${lineNumber}: "${selector}" resolves to ${px}px, below the 16px floor`)
        }
      }
    }
    expect(offenders).toEqual([])
  })
})
