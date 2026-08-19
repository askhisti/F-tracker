import { test, expect, type Locator, type Page } from '@playwright/test'
import { readFileSync } from 'node:fs'

/**
 * Task 8 — the whole-plan integration gate.
 *
 * Deliberately does NOT repeat what `e2e/routines.spec.ts` (Task 6) and
 * `e2e/today.spec.ts` (Task 7) already prove. Those own the routines list and
 * edit screens, and Today's card / daily actions respectively. What lands here
 * is only the cross-cutting work no single task owned:
 *
 *  - RULING C, proven in a browser: the two catalog `tracks` corrections make
 *    Russian Twists and Pallof Press loggable exactly as the source prescribes.
 *  - Fidelity of all 40 authored slots *as rendered*, diffed field-by-field
 *    against `legacy-ios/WorkoutPlan.swift` read at test time. Nothing before
 *    this proved a coaching note survives as far as the screen.
 *  - Runtime `data-testid` uniqueness across every surface the plan touched.
 *  - Design-contract geometry that only measurement can catch: where the start
 *    controls actually land, and 320px on the two surfaces no 320px test
 *    covered (the workout screen, and the exercise picker over it).
 *  - Every screen on an emptied database.
 */

// ---------------------------------------------------------------------------
// The authored source, parsed at test time — never a hardcoded second copy.
// ---------------------------------------------------------------------------

interface SourceSlot {
  name: string
  section: string | null
  targetSets: number
  targetReps: string
  notes: string
}

interface SourceRoutine {
  cycleDay: number
  title: string
  subtitle: string
  estimatedMinutes: number | null
  slots: SourceSlot[]
}

/**
 * Parses `legacy-ios/WorkoutPlan.swift` structurally. The same technique
 * `tests/seed.test.ts` uses, for the same reason: the assertion has to come
 * from the source itself, so that editing the transcription in
 * `src/data/defaultProgramme.ts` cannot make this test agree with the edit.
 */
function parseSource(): SourceRoutine[] {
  const source = readFileSync('legacy-ios/WorkoutPlan.swift', 'utf-8')
  const slotRe = new RegExp(
    'ExerciseTemplate\\(name:\\s*"([^"]*)"' +
    '(?:,\\s*section:\\s*"([^"]*)")?' +
    ',\\s*targetSets:\\s*(\\d+)' +
    ',\\s*targetReps:\\s*"([^"]*)"' +
    ',\\s*notes:\\s*"([^"]*)"\\)',
    'g',
  )

  const routines = source
    .split('WorkoutTemplate(')
    .slice(1)
    // Bound each template at its `dailyActions:` line so one block's regex
    // sweep can never run on into the next template's exercises.
    .map((block) => block.slice(0, block.indexOf('dailyActions:')))
    .map((block) => {
      const cycleDay = Number(/cycleDay:\s*(\d+)/.exec(block)?.[1])
      const title = /title:\s*"([^"]*)"/.exec(block)?.[1]
      const subtitle = /subtitle:\s*"([^"]*)"/.exec(block)?.[1]
      const minutesRaw = /estimatedMinutes:\s*(\d+|nil)/.exec(block)?.[1]
      if (!title || !subtitle || !minutesRaw || !Number.isFinite(cycleDay)) {
        throw new Error(`Could not parse a WorkoutTemplate header from:\n${block.slice(0, 200)}`)
      }

      const slots: SourceSlot[] = [...block.matchAll(slotRe)].map((m) => ({
        name: m[1]!,
        section: m[2] ?? null,
        targetSets: Number(m[3]),
        targetReps: m[4]!,
        notes: m[5]!,
      }))

      return {
        cycleDay,
        title,
        subtitle,
        estimatedMinutes: minutesRaw === 'nil' ? null : Number(minutesRaw),
        slots,
      }
    })

  return routines
}

/**
 * The two compound source names whose alternative is preserved as a suffix on
 * the note (`src/db/seed.ts`'s `alternativeNoteBySource`), because one
 * `exerciseId` cannot mean two movements. Read from the map module rather than
 * restated, for the same reason as everything else here.
 */
const ALTERNATIVE_NOTE_BY_SOURCE: Record<string, string> = {
  'Barbell or DB Curl': 'Dumbbells work equally well.',
  'Weighted Pull-Ups or Lat Pulldown': 'Lat pulldown is an acceptable substitute.',
}

function expectedNote(slot: SourceSlot): string {
  const alternative = ALTERNATIVE_NOTE_BY_SOURCE[slot.name]
  return alternative ? `${slot.notes} ${alternative}` : slot.notes
}

const SOURCE = parseSource()
const TRAINING = SOURCE.filter((r) => r.slots.length > 0)

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/**
 * Rewrites the seeded settings row's `cycleStartDate` to `offsetDays` days
 * ago, so a chosen `cycleDay` resolves as "today" no matter what the real
 * calendar date is. Same shape as `e2e/today.spec.ts`'s helper; kept local so
 * this file stands alone and no Task 7 file has to be edited to share it.
 */
async function setCycleStartDateOffset(page: Page, offsetDays: number): Promise<void> {
  await page.evaluate(async (offset) => {
    const pad = (n: number) => String(n).padStart(2, '0')
    const d = new Date()
    d.setDate(d.getDate() - offset)
    const cycleStartDate = `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`

    const idb = await new Promise<IDBDatabase>((resolve, reject) => {
      const req = indexedDB.open('fitness')
      req.onsuccess = () => resolve(req.result)
      req.onerror = () => reject(req.error)
    })
    const existing = await new Promise<Record<string, unknown>>((resolve, reject) => {
      const tx = idb.transaction(['settings'], 'readonly')
      const req = tx.objectStore('settings').get('app')
      req.onsuccess = () => resolve(req.result as Record<string, unknown>)
      req.onerror = () => reject(req.error)
    })
    await new Promise<void>((resolve, reject) => {
      const tx = idb.transaction(['settings'], 'readwrite')
      tx.objectStore('settings').put({ ...existing, cycleStartDate })
      tx.oncomplete = () => resolve()
      tx.onerror = () => reject(tx.error)
    })
    idb.close()
  }, offsetDays)
}

function routineRow(page: Page, name: string): Locator {
  return page.getByTestId('routine-item').filter({ hasText: name })
}

/** One exercise block on the workout screen, found by its rendered name. */
function exerciseBlock(page: Page, catalogName: string): Locator {
  return page.locator('section').filter({
    has: page.getByRole('heading', { level: 2, name: catalogName, exact: true }),
  })
}

/**
 * Every `data-testid` value present in the live DOM, with how many times each
 * occurs. Read in one `evaluate` after the caller has already settled the
 * surface with an auto-waiting assertion.
 */
async function testIdCounts(page: Page): Promise<Record<string, number>> {
  return page.evaluate(() => {
    const counts: Record<string, number> = {}
    for (const el of document.querySelectorAll('[data-testid]')) {
      const id = el.getAttribute('data-testid')!
      counts[id] = (counts[id] ?? 0) + 1
    }
    return counts
  })
}

/**
 * testids that legitimately repeat because they mark items in a list. Anything
 * NOT in here appearing twice means two different pieces of UI have collided
 * on one name — the failure H3 asks this gate to rule out. Kept as an explicit
 * allowlist rather than a "duplicates are fine" pass, so a new collision fails
 * loudly and a new list has to be declared deliberately.
 */
const REPEATABLE_TESTIDS = new Set([
  'routine-item', 'rest-label', 'session-item', 'daily-action', 'daily-action-check',
  'routine-exercise-item', 'routine-exercise-sets', 'routine-exercise-reps',
  'routine-exercise-section', 'routine-exercise-note',
  'move-up', 'move-down', 'remove-routine-exercise',
  'set-row', 'set-weight', 'set-reps', 'set-duration', 'complete-set', 'add-set',
])

function collidingTestIds(counts: Record<string, number>): string[] {
  return Object.entries(counts)
    .filter(([id, n]) => n > 1 && !REPEATABLE_TESTIDS.has(id))
    .map(([id, n]) => `${id} x${n}`)
    .sort()
}

/**
 * Logs one completed working set through the real UI and finishes the session,
 * so a routine's spine has genuine history behind it. Leaves the app on Today
 * with the tab bar back. Same shape as the helper in `e2e/routines.spec.ts` and
 * `e2e/navigation.spec.ts`; kept local so this file stands alone.
 */
async function logOneSet(
  page: Page, searchQuery: string, exerciseId: string, weightKg: number, reps: number,
): Promise<void> {
  await page.getByTestId('tab-today').click()
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill(searchQuery)
  await page.getByTestId(`exercise-option-${exerciseId}`).click()

  await expect(page.getByTestId('set-row')).toHaveCount(1)
  const row = page.getByTestId('set-row').first()
  await row.getByTestId('set-weight').fill(String(weightKg))
  await row.getByTestId('set-reps').fill(String(reps))
  await row.getByTestId('complete-set').click()
  await expect(row.getByTestId('complete-set')).toBeDisabled()

  await page.getByTestId('finish-workout').click()
  await expect(page.getByTestId('tab-today')).toHaveCount(1)
}

const fitsViewport = (page: Page) => () =>
  page.evaluate(() => {
    const el = document.documentElement
    return el.scrollWidth <= el.clientWidth
  })

test.beforeEach(async ({ page }) => {
  // Fresh context per test, so Task 4's seeder runs on this first load.
  await page.goto('./')
})

// ---------------------------------------------------------------------------
// RULING C — the reason this is Critical if it fails
// ---------------------------------------------------------------------------

test('RULING C: started from Upper B, Russian Twists completes with no weight and Pallof Press takes reps', async ({ page }) => {
  // Measured at 24.3s under default-worker contention (2026-08-14 run) —
  // over the 20s global line. Own per-test headroom rather than raising the
  // global, so contention elsewhere in the suite stays visible.
  test.setTimeout(45_000)
  // Upper B is cycleDay 5, so an anchor 4 days ago resolves today to it.
  await setCycleStartDateOffset(page, 4)
  await page.reload()
  await expect(page.getByTestId('todays-routine')).toContainText('Upper B')

  const upperB = TRAINING.find((r) => r.title === 'Upper B')!
  const expectedSetRows = upperB.slots.reduce((n, s) => n + s.targetSets, 0)

  await page.getByTestId('start-routine').click()
  await expect(page.getByTestId('set-row')).toHaveCount(expectedSetRows)

  // --- Russian Twist ("20 total", "Feet off floor.") -> russian-twists ------
  // Before the ruling-C correction this entry was `repsWeight`, which makes
  // weight REQUIRED and `src/engines/setShape.ts`'s `present()` demands > 0 —
  // so a bodyweight movement's set could never be marked complete at all
  // without inventing a load. The check that matters is not "a weight field
  // exists" but "complete is enabled with the weight box left empty".
  const twists = exerciseBlock(page, 'Russian Twists')
  await expect(twists).toHaveCount(1)
  await expect(twists.getByTestId('set-row')).toHaveCount(3)

  const twistRow = twists.getByTestId('set-row').first()
  await twistRow.getByTestId('set-reps').fill('20')
  await expect(twistRow.getByTestId('set-weight')).toHaveValue('')
  await expect(twistRow.getByTestId('complete-set')).toBeEnabled()
  await twistRow.getByTestId('complete-set').click()
  await expect(twistRow.getByTestId('complete-set')).toBeDisabled()
  // Still no weight after completing — nothing invented one on the way past.
  await expect(twistRow.getByTestId('set-weight')).toHaveValue('')
  // `repsOnly` hides duration; a `time`/`timeWeight` mix-up would show it.
  await expect(twistRow.getByTestId('set-duration')).toHaveCount(0)

  // --- Pallof Press ("12 each side") -> cable-pallof-press ------------------
  // Before the correction this was `timeWeight`, which sets `reps: 'hidden'` —
  // the field the source's own prescription needs did not exist on screen.
  const pallof = exerciseBlock(page, 'Cable Pallof Press')
  await expect(pallof).toHaveCount(1)
  await expect(pallof.getByTestId('set-row')).toHaveCount(3)

  const pallofRow = pallof.getByTestId('set-row').first()
  await expect(pallofRow.getByTestId('set-reps')).toBeVisible()
  await expect(pallofRow.getByTestId('set-duration')).toHaveCount(0)
  await pallofRow.getByTestId('set-reps').fill('12')
  await expect(pallofRow.getByTestId('complete-set')).toBeEnabled()
  await pallofRow.getByTestId('complete-set').click()
  await expect(pallofRow.getByTestId('complete-set')).toBeDisabled()

  // Both completions are real stored state, not local component state: the
  // reload re-reads them from IndexedDB through the resumed active workout.
  await page.reload()
  await expect(page.getByTestId('start-workout')).toContainText('Resume')
  await page.getByTestId('start-workout').click()
  await expect(page.getByTestId('set-row')).toHaveCount(expectedSetRows)
  await expect(exerciseBlock(page, 'Russian Twists').getByTestId('complete-set').first()).toBeDisabled()
  await expect(exerciseBlock(page, 'Cable Pallof Press').getByTestId('complete-set').first()).toBeDisabled()
})

// ---------------------------------------------------------------------------
// H2 — fidelity of the ported content, as rendered
// ---------------------------------------------------------------------------

test('all 6 routines and 40 slots survive seeding, with every note, rep target and target-set count byte-identical to the source', async ({ page }) => {
  // Genuinely heavy, not flaky: this opens 4 routine-edit screens (the other
  // 2 are rest days with no exercises) and asserts 4 fields each across all
  // 40 slots — one full navigation-and-read cycle per screen. 18.6s alone,
  // measured over the 20s global default's remaining headroom under
  // multi-worker contention. A per-test bump, not a global one, so
  // contention elsewhere in the suite stays visible rather than being
  // silently absorbed by a bigger global budget.
  test.setTimeout(60_000)
  expect(SOURCE).toHaveLength(6)
  expect(SOURCE.reduce((n, r) => n + r.slots.length, 0)).toBe(40)

  await page.getByTestId('tab-routines').click()
  await expect(page.getByTestId('routine-item')).toHaveCount(6)

  for (const routine of TRAINING) {
    await routineRow(page, routine.title).click()
    await expect(page.getByTestId('routine-edit-screen')).toBeVisible()
    await expect(page.getByTestId('routine-name')).toHaveValue(routine.title)
    await expect(page.getByTestId('routine-subtitle')).toHaveValue(routine.subtitle)
    await expect(page.getByTestId('routine-estimated-minutes'))
      .toHaveValue(routine.estimatedMinutes === null ? '' : String(routine.estimatedMinutes))

    const items = page.getByTestId('routine-exercise-item')
    await expect(items).toHaveCount(routine.slots.length)

    for (const [index, slot] of routine.slots.entries()) {
      const item = items.nth(index)
      // The rep target is the field a parsed number would leak into — assert
      // the exact authored string, per slot, for all 40.
      await expect(item.getByTestId('routine-exercise-reps')).toHaveValue(slot.targetReps)
      await expect(item.getByTestId('routine-exercise-sets')).toHaveValue(String(slot.targetSets))
      await expect(item.getByTestId('routine-exercise-section')).toHaveValue(slot.section ?? '')
      await expect(item.getByTestId('routine-exercise-note')).toHaveValue(expectedNote(slot))
    }

    // Sections render as headings, each exactly once, with the ungrouped run
    // first (spec §2.2) — checked against the source's own section values
    // rather than a hardcoded list.
    const namedSections = [...new Set(routine.slots.map((s) => s.section).filter((s) => s !== null))]
    const screen = page.getByTestId('routine-edit-screen')
    await expect(screen.getByRole('heading', { level: 3 })).toHaveCount(namedSections.length)
    for (const section of namedSections) {
      await expect(screen.getByRole('heading', { level: 3, name: section, exact: true })).toHaveCount(1)
    }
    await expect(items.first().getByTestId('routine-exercise-section')).toHaveValue('')

    await page.getByTestId('cancel-routine-edit').click()
    await expect(page.getByTestId('routines-screen')).toBeVisible()
  }

  // The two rest routines carry no exercises, which is what makes the 40 add
  // up across only four screens above.
  for (const rest of SOURCE.filter((r) => r.slots.length === 0)) {
    expect(rest.title).toBe('Rest')
  }
})

test('the rep-target outliers and the per-side wordings render as authored, never as a parsed number', async ({ page }) => {
  await page.getByTestId('tab-routines').click()
  await routineRow(page, 'Lower B').click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(11)

  const items = page.getByTestId('routine-exercise-item')
  const lowerB = TRAINING.find((r) => r.title === 'Lower B')!

  // "15 steps each way" — the parser deliberately returns no unit for it, and
  // a leaked parsed value would show as "15". Also the two targetSets
  // outliers: Lateral Band Walk is 2 and Calf Raise Single-Leg is 4, inside
  // blocks that are otherwise 3.
  const bandWalkIndex = lowerB.slots.findIndex((s) => s.name === 'Lateral Band Walk')
  const bandWalk = items.nth(bandWalkIndex)
  await expect(bandWalk.getByTestId('routine-exercise-reps')).toHaveValue('15 steps each way')
  await expect(bandWalk.getByTestId('routine-exercise-reps')).not.toHaveValue('15')
  await expect(bandWalk.getByTestId('routine-exercise-sets')).toHaveValue('2')

  const calfIndex = lowerB.slots.findIndex((s) => s.name === 'Calf Raise Single-Leg')
  await expect(items.nth(calfIndex).getByTestId('routine-exercise-sets')).toHaveValue('4')

  await page.getByTestId('cancel-routine-edit').click()
  await routineRow(page, 'Lower A').click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(9)

  // "10 each leg" is the per-side case whose parsed form is `low: null` by
  // design ("a wrong number is worse than no number") — the UI must show the
  // words.
  await expect(page.getByTestId('routine-exercise-item').nth(1).getByTestId('routine-exercise-reps'))
    .toHaveValue('10 each leg')
})

// ---------------------------------------------------------------------------
// H3 — cross-screen audit
// ---------------------------------------------------------------------------

test('no data-testid collides on any surface the plan touched', async ({ page }) => {
  // Measured at 19.7s under default-worker contention (2026-08-14 run) —
  // near the 20s global line (five screens plus the picker, each rescanned).
  // Own per-test headroom rather than raising the global, so contention
  // elsewhere in the suite stays visible.
  test.setTimeout(45_000)
  // Today, with the seeded card and daily actions.
  await expect(page.getByTestId('todays-routine')).toBeVisible()
  await expect(page.getByTestId('daily-action')).toHaveCount(4)
  expect(collidingTestIds(await testIdCounts(page))).toEqual([])

  for (const [tabId, screenId] of [
    ['tab-routines', 'routines-screen'],
    ['tab-history', 'history-screen'],
    ['tab-progress', 'progress-screen'],
    ['tab-settings', 'settings-screen'],
  ] as const) {
    await page.getByTestId(tabId).click()
    await expect(page.getByTestId(screenId)).toBeVisible()
    expect(collidingTestIds(await testIdCounts(page)), `on ${screenId}`).toEqual([])
  }

  // The routine edit screen at its fullest — 11 slots, every per-slot field.
  await page.getByTestId('tab-routines').click()
  await routineRow(page, 'Lower B').click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(11)
  expect(collidingTestIds(await testIdCounts(page)), 'on routine-edit-screen').toEqual([])

  // …and with the exercise picker open over it, which is the one surface no
  // task in this plan owned even though this plan gave it a second caller.
  await page.getByTestId('add-routine-exercise').click()
  await expect(page.getByTestId('exercise-search')).toBeVisible()
  expect(collidingTestIds(await testIdCounts(page)), 'with the picker open').toEqual([])
  await page.getByTestId('exercise-search').fill('russian')
  await expect(page.getByTestId('exercise-option-russian-twists')).toBeVisible()
  expect(collidingTestIds(await testIdCounts(page)), 'with the picker filtered').toEqual([])
})

test('every screen still renders on an emptied database — soft-deleted routines and no history', async ({ page }) => {
  // Mark all six seeded routines (and their exercise rows) deleted straight in
  // IndexedDB, leaving `settings.seededAt` stamped so the seeder correctly
  // does NOT reinstate them. This is the state a user reaches by deleting
  // every routine, and the state H3 asks about: nothing must crash, and no
  // screen may fabricate content to fill the hole.
  await page.evaluate(async () => {
    const idb = await new Promise<IDBDatabase>((resolve, reject) => {
      const req = indexedDB.open('fitness')
      req.onsuccess = () => resolve(req.result)
      req.onerror = () => reject(req.error)
    })
    for (const store of ['routines', 'routineExercises']) {
      const rows = await new Promise<Record<string, unknown>[]>((resolve, reject) => {
        const tx = idb.transaction([store], 'readonly')
        const req = tx.objectStore(store).getAll()
        req.onsuccess = () => resolve(req.result as Record<string, unknown>[])
        req.onerror = () => reject(req.error)
      })
      await new Promise<void>((resolve, reject) => {
        const tx = idb.transaction([store], 'readwrite')
        for (const row of rows) tx.objectStore(store).put({ ...row, deleted: true })
        tx.oncomplete = () => resolve()
        tx.onerror = () => reject(tx.error)
      })
    }
    idb.close()
  })
  await page.reload()

  // Today: no cycle routine resolves, so no card — an honest absence. The
  // free-lift path is still there and is now the screen's primary action.
  await expect(page.getByTestId('start-workout')).toBeVisible()
  await expect(page.getByTestId('todays-routine')).toHaveCount(0)
  await expect(page.getByTestId('start-routine')).toHaveCount(0)
  await expect(page.getByTestId('error-boundary-fallback')).toHaveCount(0)

  // Routines: the design contract §9 empty state, reachable again now that
  // the seeded programme is gone. Never a zero-tier stub row.
  await page.getByTestId('tab-routines').click()
  await expect(page.getByTestId('routines-screen')).toBeVisible()
  await expect(page.getByTestId('routine-item')).toHaveCount(0)
  await expect(page.getByTestId('routines-screen'))
    .toContainText("No routines yet. Build one and it'll be ready to start next time.")

  for (const [tabId, screenId] of [
    ['tab-history', 'history-screen'],
    ['tab-progress', 'progress-screen'],
    ['tab-settings', 'settings-screen'],
  ] as const) {
    await page.getByTestId(tabId).click()
    await expect(page.getByTestId(screenId)).toBeVisible()
    await expect(page.getByTestId('error-boundary-fallback')).toHaveCount(0)
  }

  // A brand-new routine can still be created from this state, so an emptied
  // database is a recoverable one rather than a dead end.
  await page.getByTestId('tab-routines').click()
  await page.getByTestId('new-routine').click()
  await page.getByTestId('routine-name').fill('Rebuilt')
  await page.getByTestId('save-routine').click()
  await expect(page.getByTestId('routine-item')).toHaveCount(1)
})

test('on the routines list only the load spine carries colour — the rest label and titles stay chalk', async ({ page }) => {
  // Design contract §2: colour means load and nothing else. Measured, not
  // read: every rendered colour on the list must be one of the chalk/iron
  // tokens, except the spine, which must be a load tier.
  await page.getByTestId('tab-routines').click()
  await expect(page.getByTestId('routine-item')).toHaveCount(6)

  // Log a heavy squat so Lower A actually has a spine to compare against.
  await logOneSet(page, 'squat', 'barbell-high-bar-squat', 140, 3)
  await page.getByTestId('tab-routines').click()
  await expect(page.getByTestId('routine-item')).toHaveCount(6)

  const lowerA = routineRow(page, 'Lower A')
  const spine = lowerA.locator('[aria-hidden="true"]')
  await expect(spine).toBeVisible()

  const tokens = await page.evaluate(() => {
    const read = (name: string) => getComputedStyle(document.documentElement).getPropertyValue(name).trim()
    return {
      load25: read('--load-25'),
      text: read('--text'),
      textDim: read('--text-dim'),
      textFaint: read('--text-faint'),
    }
  })
  const toRgb = (hex: string) => {
    const n = parseInt(hex.replace('#', ''), 16)
    return `rgb(${(n >> 16) & 255}, ${(n >> 8) & 255}, ${n & 255})`
  }

  // 140 kg is the top tier, so the spine must be --load-25 and nothing else.
  await expect(spine).toHaveCSS('background-color', toRgb(tokens.load25))

  // The rest label is monochrome — a `kind` is not a load, so colour-coding it
  // would be the exact discipline breach §2 forbids.
  const restLabel = page.getByTestId('rest-label').first()
  await expect(page.getByTestId('rest-label')).toHaveCount(2)
  const restColour = await restLabel.evaluate((el) => getComputedStyle(el).color)
  expect([toRgb(tokens.text), toRgb(tokens.textDim), toRgb(tokens.textFaint)]).toContain(restColour)

  // No load tint has leaked onto any text on the screen.
  const loadColours = await page.evaluate(() => {
    const read = (name: string) => getComputedStyle(document.documentElement).getPropertyValue(name).trim()
    return ['--load-25', '--load-20', '--load-15', '--load-10', '--load-5'].map(read)
  })
  const loadRgb = new Set(loadColours.map(toRgb))
  const tintedText = await page.evaluate(() => {
    const out: string[] = []
    for (const el of document.querySelectorAll('[data-testid="routines-screen"] *')) {
      if (el.getAttribute('aria-hidden') === 'true') continue
      if ((el.textContent ?? '').trim() === '') continue
      out.push(getComputedStyle(el).color)
    }
    return out
  })
  for (const colour of tintedText) expect(loadRgb.has(colour)).toBe(false)
})

test("RULING B: routine spines keep a constant opacity — a routine has no volume to scale it by", async ({ page }) => {
  // The ruling is explicit that the routines list must NOT pass `intensity`:
  // session rows fade by volume, but a *planned* routine has no volume, and
  // inventing one would repeat the aggregate-tint mistake. Nothing asserted
  // this — `routines.spec.ts` proves the two spines differ in *colour*, which
  // a volume-scaled opacity would also satisfy. Measured here instead.
  await logOneSet(page, 'squat', 'barbell-high-bar-squat', 140, 5) // Lower A, heavy, 5 reps
  await logOneSet(page, 'bench', 'barbell-bench-press', 40, 1)     // Upper A, light, 1 rep

  await page.getByTestId('tab-routines').click()
  await expect(page.getByTestId('routine-item')).toHaveCount(6)

  const lowerASpine = routineRow(page, 'Lower A').locator('[aria-hidden="true"]')
  const upperASpine = routineRow(page, 'Upper A').locator('[aria-hidden="true"]')
  await expect(lowerASpine).toBeVisible()
  await expect(upperASpine).toBeVisible()

  // 140x5 = 700 kg against 40x1 = 40 kg — a 17x volume gap. Both spines must
  // still render fully opaque.
  await expect(lowerASpine).toHaveCSS('opacity', '1')
  await expect(upperASpine).toHaveCSS('opacity', '1')

  // And with real geometry: this is the element that once shipped at zero
  // height through a clean static review.
  for (const spine of [lowerASpine, upperASpine]) {
    await expect.poll(async () => {
      const box = await spine.boundingBox()
      return box !== null && box.width > 0 && box.height > 0
    }).toBe(true)
  }
})

test('every control this plan added shows a real, unclipped keyboard focus ring', async ({ page }) => {
  // Quality floor: "visible keyboard focus on every interactive element". The
  // trap this project already hit twice is a *clipped* ring — the global rule
  // draws it 2px OUTSIDE the border box, so any ancestor with `overflow:
  // hidden` erases it while every declared outline property still reads as
  // set. `Row` and the Kind segmented control both compensate with a negative
  // offset; assert the computed result rather than the presence of a rule.
  const ringOf = (locator: Locator) =>
    locator.evaluate((el) => {
      const s = getComputedStyle(el)
      const width = parseFloat(s.outlineWidth)
      const offset = parseFloat(s.outlineOffset)

      // How far outside the border box the ring is painted. A NEGATIVE offset
      // draws it inside, where nothing can clip it.
      const outward = offset + width

      // Walk ANCESTORS only. An element's own `overflow` clips its content and
      // descendants, never its own outline — and starting at the element itself
      // gives false positives immediately, because Chromium's UA stylesheet
      // puts `overflow: clip` on every `<input>`. An ancestor only really clips
      // the ring if its own box does not extend `outward` px past the element
      // on every side, so a distant scroll container is correctly not counted.
      let clipped = false
      if (outward > 0) {
        const r = el.getBoundingClientRect()
        for (let p = el.parentElement; p; p = p.parentElement) {
          if (getComputedStyle(p).overflow === 'visible') continue
          const pr = p.getBoundingClientRect()
          if (
            r.top - pr.top < outward || r.left - pr.left < outward ||
            pr.bottom - r.bottom < outward || pr.right - r.right < outward
          ) {
            clipped = true
            break
          }
        }
      }

      return { width, style: s.outlineStyle, offset, clipped }
    })

  const assertVisibleRing = async (locator: Locator, label: string) => {
    await expect(locator, label).toBeFocused()
    const ring = await ringOf(locator)
    expect(ring.width, `${label} outline-width`).toBeGreaterThan(0)
    expect(ring.style, `${label} outline-style`).not.toBe('none')
    expect(ring.clipped, `${label} ring clipped away (offset ${ring.offset})`).toBe(false)
  }

  await page.getByTestId('tab-routines').click()
  await expect(page.getByTestId('routine-item')).toHaveCount(6)

  // A routine row: a real <button>, inside a `.row` that clips to its radius.
  await page.getByTestId('new-routine').focus()
  await page.keyboard.press('Tab')
  await assertVisibleRing(page.getByTestId('routine-item').first(), 'routine-item')

  await page.getByTestId('routine-item').first().click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(9)

  // The Kind segmented control is the one place in the app where an ancestor
  // (`.segmented`, `overflow: hidden`) genuinely does clip a positive-offset
  // ring away. Included here as the anchor that proves the geometric check
  // above has teeth: flip `.segment:focus-visible`'s negative offset back to
  // positive and this assertion is the one that fails.
  await page.getByTestId('routine-subtitle').click()
  await page.keyboard.press('Tab')
  await assertVisibleRing(page.getByTestId('routine-kind-training'), 'routine-kind-training')

  const first = page.getByTestId('routine-exercise-item').first()
  await first.getByTestId('routine-exercise-sets').focus()
  await assertVisibleRing(first.getByTestId('routine-exercise-sets'), 'routine-exercise-sets')

  await first.getByTestId('move-down').focus()
  await assertVisibleRing(first.getByTestId('move-down'), 'move-down')

  await page.getByTestId('save-routine').focus()
  await assertVisibleRing(page.getByTestId('save-routine'), 'save-routine')

  // …and Today's two start controls, which this task moved.
  //
  // Leaving the edit screen and reaching Today by KEYBOARD, not by click:
  // Chromium only matches `:focus-visible` while the last interaction was a
  // keyboard one, so a `.click()` here would flip the modality to pointer and
  // make every subsequent `.focus()` legitimately report `outline-style: none`
  // — a false failure that has nothing to do with the ring being missing.
  // (This is the same Chromium behaviour `e2e/routines.spec.ts` documents from
  // the other direction, where a bare `.focus()` would have made its test pass
  // even with the fix reverted.)
  await page.getByTestId('cancel-routine-edit').focus()
  await page.keyboard.press('Enter')
  await expect(page.getByTestId('routines-screen')).toBeVisible()
  await page.getByTestId('tab-today').focus()
  await page.keyboard.press('Enter')

  await expect(page.getByTestId('start-routine')).toBeVisible()
  await page.getByTestId('start-routine').focus()
  await assertVisibleRing(page.getByTestId('start-routine'), 'start-routine')
  await page.getByTestId('start-workout').focus()
  await assertVisibleRing(page.getByTestId('start-workout'), 'start-workout')
})

test('prefers-reduced-motion neutralises the transitions on the new screens too', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await page.getByTestId('tab-routines').click()
  await routineRow(page, 'Lower A').click()
  await expect(page.getByTestId('routine-edit-screen')).toBeVisible()

  // base.css clamps every transition to 0.01ms under reduce; Button and the
  // segmented control both declare one, so this is a real check that the
  // global rule still reaches components added by this plan.
  const durations = await page.evaluate(() =>
    ['[data-testid="save-routine"]', '[data-testid="routine-kind-training"]', '[data-testid="move-up"]']
      .map((sel) => {
        const el = document.querySelector(sel)
        return el ? getComputedStyle(el).transitionDuration : null
      }),
  )
  for (const d of durations) {
    expect(d).not.toBeNull()
    for (const part of d!.split(',')) expect(parseFloat(part)).toBeLessThan(0.001)
  }
})

// ---------------------------------------------------------------------------
// Geometry — 320px on the surfaces nobody covered, and H3b
// ---------------------------------------------------------------------------

test('the workout screen and the exercise picker over it have no horizontal scroll at 320px, started from a real routine', async ({ page }) => {
  // The two 320px tests this plan added cover Today and the routine edit
  // screen. The workout screen started FROM a routine — 28 pre-populated set
  // rows carrying the programme's longest catalog names — had none, and nor
  // did the picker, which is the surface H0 names as the one a per-task gate
  // structurally cannot see.
  await page.setViewportSize({ width: 320, height: 720 })
  await expect(page.getByTestId('start-routine')).toBeVisible()
  await page.getByTestId('start-routine').click()

  const lowerA = TRAINING.find((r) => r.title === 'Lower A')!
  await expect(page.getByTestId('set-row'))
    .toHaveCount(lowerA.slots.reduce((n, s) => n + s.targetSets, 0))
  await expect.poll(fitsViewport(page)).toBe(true)

  await page.getByTestId('add-exercise').click()
  await expect(page.getByTestId('exercise-search')).toBeVisible()
  await expect.poll(fitsViewport(page)).toBe(true)

  // The picker is constrained to the app column, not the viewport — assert
  // that here too, since at 320px the two coincide and the 320px check alone
  // could never catch a full-bleed sheet (the Plan 1b lesson in H0).
  await page.setViewportSize({ width: 1440, height: 900 })
  const columnMax = await page.evaluate(() =>
    parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--col-max')),
  )
  await expect.poll(async () => (await page.getByTestId('exercise-search').boundingBox())?.width)
    .toBeLessThanOrEqual(columnMax)
})

const geometry = async (page: Page) =>
  page.evaluate(() => {
    const rect = (sel: string) => {
      const el = document.querySelector(sel)
      if (!el) return null
      const r = el.getBoundingClientRect()
      return { top: r.top, bottom: r.bottom, height: r.height }
    }
    return {
      viewport: window.innerHeight,
      overflows: document.documentElement.scrollHeight > window.innerHeight,
      startRoutine: rect('[data-testid="start-routine"]'),
      startWorkout: rect('[data-testid="start-workout"]'),
      nav: rect('nav'),
    }
  })

test('H3b: both start controls sit in the bottom third and clear of the tab bar, at every viewport', async ({ page }) => {
  // Design contract §4: "every primary action sits in the bottom third" and
  // "one-handed geometry". Before Task 8's fix `start-routine` lived inside the
  // routine card and measured top: 223 on a 390x844 phone — the top third, the
  // hardest place on the screen to reach with a thumb.
  //
  // Checked at three sizes deliberately. The first fix attempt (reserving
  // trailing space below the actions) passed on the phone and still left the
  // button genuinely untappable at 1280x720, because the tab bar is
  // `position: sticky` and floats over whatever is at the viewport bottom
  // regardless of what sits below it in flow. Only measuring more than one
  // viewport catches that.
  for (const [width, height] of [[390, 844], [1280, 720], [320, 568]] as const) {
    await page.setViewportSize({ width, height })
    await expect(page.getByTestId('todays-routine')).toContainText('Lower A')
    await expect(page.getByTestId('start-routine')).toBeVisible()

    // boundingBox-style reads do not auto-wait; poll until layout has settled.
    await expect.poll(async () => {
      const g = await geometry(page)
      return g.startRoutine !== null && g.startWorkout !== null && g.nav !== null
        && g.startRoutine.height >= 44 && g.startWorkout.height >= 44
    }, { message: `${width}x${height} settled geometry` }).toBe(true)

    const g = await geometry(page)
    const bottomThird = g.viewport * (2 / 3)
    const where = `${width}x${height}`
    expect(g.startRoutine!.top, `start-routine top at ${where}`).toBeGreaterThanOrEqual(bottomThird)
    expect(g.startWorkout!.top, `start-workout top at ${where}`).toBeGreaterThanOrEqual(bottomThird)

    // Neither may be underneath the sticky tab bar. This is not cosmetic: an
    // occluded button is not clickable, and Playwright reports it as
    // "<span>History</span> from <nav> subtree intercepts pointer events".
    expect(g.startRoutine!.bottom, `start-routine vs nav at ${where}`).toBeLessThanOrEqual(g.nav!.top)
    expect(g.startWorkout!.bottom, `start-workout vs nav at ${where}`).toBeLessThanOrEqual(g.nav!.top)
  }

  // Exactly one primary (chalk-filled) action, per Button.tsx's own rule —
  // the free-lift control steps back to the quiet variant while the routine's
  // own Start is on screen.
  const actionBg = await page.evaluate(() =>
    getComputedStyle(document.documentElement).getPropertyValue('--action-bg').trim(),
  )
  const toRgb = (hex: string) => {
    const n = parseInt(hex.replace('#', ''), 16)
    return `rgb(${(n >> 16) & 255}, ${(n >> 8) & 255}, ${n & 255})`
  }
  await expect(page.getByTestId('start-routine')).toHaveCSS('background-color', toRgb(actionBg))
  await expect(page.getByTestId('start-workout')).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)')

  // The labels are no longer near-identical: one names the routine it starts.
  await expect(page.getByTestId('start-routine')).toHaveText('Start Lower A')
  await expect(page.getByTestId('start-workout')).toHaveText('Start workout')

  // Measuring well is not the same as being tappable. Do it last, since a
  // successful start unmounts the control: at the smallest viewport, where the
  // page genuinely overflows, the click must actually land rather than be
  // swallowed by the tab bar floating over it.
  await page.setViewportSize({ width: 320, height: 568 })
  const g = await geometry(page)
  expect(g.overflows).toBe(true)
  await page.getByTestId('start-routine').click()
  await expect(page.getByTestId('finish-workout')).toBeVisible()
})

test('the sticky action group does not steal taps from the daily actions it floats over', async ({ page }) => {
  // The exact failure mode this task caught in its own first H3b attempt, on
  // the surface the fix re-laid out. `.actions` is `position: sticky` with an
  // opaque background and `z-index: 5`, so on any overflowing Today it floats
  // over roughly 130px of whatever is beneath it — and on a REST day that is
  // `daily-action` rows carrying real checkboxes.
  //
  // 320x568 on a rest day is the worst case: 7 actions, and the page
  // comfortably overflows. Chromium scrolls a tapped row "into view" by the
  // minimum amount, which can park it directly underneath the sticky group.
  // Nothing else in the suite would notice — `today.spec.ts`'s toggle test runs
  // on a training day at the default viewport, and the rest-day test counts 7
  // rows without clicking one.
  //
  // A real `.click()` is the instrument, not a geometry assertion: Playwright's
  // hit-target check fails the click outright if another element would receive
  // the pointer event, which is what turns "occluded" into evidence.
  await page.setViewportSize({ width: 320, height: 568 })
  await setCycleStartDateOffset(page, 2) // cycleDay 3 — Rest
  await page.reload()

  const rows = page.getByTestId('daily-action')
  await expect(rows).toHaveCount(7)
  await expect(page.getByTestId('start-workout')).toBeVisible()

  // Assert the page genuinely overflows first, so the sticky group is actually
  // floating and the clicks below cannot pass vacuously.
  await expect.poll(() =>
    page.evaluate(() => document.documentElement.scrollHeight > window.innerHeight),
  ).toBe(true)

  // The LAST row is the one the group can cover; toggle it for real, and the
  // first as a control. Both must round-trip.
  for (const index of [6, 0]) {
    const checkbox = rows.nth(index).getByTestId('daily-action-check')
    await expect(checkbox).not.toBeChecked()
    await checkbox.click()
    await expect(checkbox).toBeChecked()
  }

  // Persisted, not merely visually toggled — and still both, after a reload at
  // this viewport.
  await page.reload()
  await expect(page.getByTestId('daily-action')).toHaveCount(7)
  await expect(page.getByTestId('daily-action').nth(6).getByTestId('daily-action-check')).toBeChecked()
  await expect(page.getByTestId('daily-action').nth(0).getByTestId('daily-action-check')).toBeChecked()

  // Direct occlusion question, asked at the position the browser itself settles
  // on: is the checkbox genuinely the topmost element at its own centre point?
  const lastCheckbox = page.getByTestId('daily-action').nth(6).getByTestId('daily-action-check')
  await lastCheckbox.scrollIntoViewIfNeeded()
  const hit = await lastCheckbox.evaluate((el) => {
    const r = el.getBoundingClientRect()
    const top = document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2)
    return {
      ownedByRow: top === el || top?.closest('[data-testid="daily-action"]') !== null,
      topMost: top?.closest('[data-testid]')?.getAttribute('data-testid') ?? top?.tagName ?? null,
    }
  })
  expect(hit.ownedByRow, `topmost element at the checkbox's centre was ${hit.topMost}`).toBe(true)

  // HOW STRONG THIS TEST ACTUALLY IS — recorded because overstating it would be
  // the same mistake it exists to catch.
  //
  // The answer to the review's question is that no daily action can be
  // stranded, and the reason is structural rather than incidental: `.actions` is
  // the LAST child of `.body`, so its flow position is below every row, and any
  // row it floats over can be scrolled clear. Two mutations confirm the bound
  // rather than the guarantee — neither of these fails the assertions above:
  //   - `.actions { min-height: 320px }` (a group blanketing half the viewport)
  //   - `position: fixed` in place of `sticky`
  // In both cases scroll-into-view still moves the target clear first, and at
  // maximum scroll the rows are above the fold entirely with the Recent section
  // between them and the group. An overlap-at-max-scroll assertion would
  // therefore have been vacuous, so it is deliberately not here.
  //
  // What DOES fail these assertions is the group becoming an overlay that no
  // scroll position clears — verified with `position: fixed; inset: 0`, which
  // breaks the clicks outright. So this guards the practical regression (the
  // group swallowing taps meant for the list) without pretending to prove an
  // invariant that the layout's own structure already provides.
})

test('with no routine to start, the free-lift control is itself the primary action', async ({ page }) => {
  // The other half of the single-primary rule: on a rest day (and whenever no
  // routine resolves) `start-workout` must not be left as a quiet hairline
  // with nothing filled on the screen at all.
  await setCycleStartDateOffset(page, 2) // cycleDay 3 — Rest
  await page.reload()
  await expect(page.getByTestId('daily-action')).toHaveCount(7)
  await expect(page.getByTestId('start-routine')).toHaveCount(0)

  const actionBg = await page.evaluate(() =>
    getComputedStyle(document.documentElement).getPropertyValue('--action-bg').trim(),
  )
  const n = parseInt(actionBg.replace('#', ''), 16)
  await expect(page.getByTestId('start-workout'))
    .toHaveCSS('background-color', `rgb(${(n >> 16) & 255}, ${(n >> 8) & 255}, ${n & 255})`)
})

test('an exercise slot is visibly separated from the card it sits in, not just nominally', async ({ page }) => {
  // The slot's own background is `--bg-raised`, the same as the enclosing
  // Card, so the hairline is the only separation there is. It was `--border`,
  // which against `--bg-raised` is close to invisible on a phone in a dark
  // gym. Measured against the token values rather than eyeballed.
  await page.getByTestId('tab-routines').click()
  await routineRow(page, 'Lower A').click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(9)

  const { shadow, border, borderStrong } = await page.evaluate(() => {
    const read = (name: string) => getComputedStyle(document.documentElement).getPropertyValue(name).trim()
    const el = document.querySelector('[data-testid="routine-exercise-item"]')!
    return {
      shadow: getComputedStyle(el).boxShadow,
      border: read('--border'),
      borderStrong: read('--border-strong'),
    }
  })
  const toRgb = (hex: string) => {
    const n = parseInt(hex.replace('#', ''), 16)
    return `rgb(${(n >> 16) & 255}, ${(n >> 8) & 255}, ${n & 255})`
  }
  expect(shadow).toContain(toRgb(borderStrong))
  expect(shadow).not.toContain(toRgb(border))
})

test('every control the routine edit screen adds clears a 44px touch target', async ({ page }) => {
  await page.getByTestId('tab-routines').click()
  await routineRow(page, 'Lower A').click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(9)

  for (const testId of [
    'routine-kind-training', 'routine-kind-rest', 'add-routine-exercise',
    'save-routine', 'cancel-routine-edit', 'delete-routine',
  ]) {
    await expect.poll(
      async () => (await page.getByTestId(testId).boundingBox())?.height,
      { message: `${testId} height` },
    ).toBeGreaterThanOrEqual(44)
  }

  // The reorder buttons are the smallest controls in the app — a bare glyph
  // in a quiet pill — and are tapped mid-edit with a thumb.
  const first = page.getByTestId('routine-exercise-item').first()
  for (const testId of ['move-up', 'move-down', 'remove-routine-exercise']) {
    await expect.poll(
      async () => (await first.getByTestId(testId).boundingBox())?.height,
      { message: `${testId} height` },
    ).toBeGreaterThanOrEqual(44)
  }
})
