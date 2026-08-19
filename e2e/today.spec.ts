import { test, expect, type Page } from '@playwright/test'
import exercisesCatalog from '../src/data/exercises.json' with { type: 'json' }
import { resolveSourceName } from '../src/data/routineExerciseMap'

/**
 * The authored programme (legacy-ios/WorkoutPlan.swift) names exercises
 * differently from the app's catalog for 14 of its 40 entries — e.g. "Back
 * Squat" maps to catalog exercise "Barbell High-Bar Squat" (Task 2's
 * hand-reviewed aliasing, src/data/routineExerciseMap.ts). `RoutineExercise`
 * stores only a catalog `exerciseId`, no authored-name field, so
 * WorkoutScreen (and every other screen) always renders the catalog name.
 * Deriving the expectation through the same map + catalog lookup the app
 * itself uses — rather than hardcoding a second guess at the string — is
 * what keeps this test honest if the mapping ever changes.
 *
 * Imports exercises.json directly with the standard `with { type: 'json' }`
 * import attribute rather than going through `src/lib/exercises.ts`: that
 * module does a bare `import raw from '../data/exercises.json'` (no
 * attribute), which Vite's own JSON plugin accepts at build/dev time but
 * which Node's/Playwright's plain ESM loader rejects with "needs an import
 * attribute of type: json" — a toolchain gap between the app's bundler and
 * the test runner, not a reason to hardcode the expected name instead of
 * reading it from the catalog. This also avoids Node's `fs`/`path`/`url`
 * built-ins, which aren't typed here (no `@types/node`, and this project
 * takes no new dependencies).
 */
const catalogNameById = new Map<string, string>(
  (exercisesCatalog as { id: string; name: string }[]).map((e) => [e.id, e.name]),
)

function catalogNameFor(authoredSourceName: string): string {
  const id = resolveSourceName(authoredSourceName)
  const name = catalogNameById.get(id)
  if (!name) throw new Error(`No catalog exercise found in exercises.json for id "${id}"`)
  return name
}

test.beforeEach(async ({ page }) => {
  // Fresh IndexedDB per test — Task 4's seeder runs on this very first load,
  // and it anchors `cycleStartDate` to today, so "today" always resolves to
  // cycleDay 1 (Lower A) on a freshly seeded database with no further setup.
  await page.goto('./')
})

/**
 * Reads a row straight out of IndexedDB via the raw browser API — the same
 * technique e2e/routines.spec.ts's `seedViolatingRoutine` uses, and for the
 * same reason: proving something about stored data that the app's own
 * queries might mask, without going through Dexie or app code.
 */
async function rawGetAll(page: Page, storeName: string): Promise<Record<string, unknown>[]> {
  return page.evaluate(async (name) => {
    const openDb = () => new Promise<IDBDatabase>((resolve, reject) => {
      const req = indexedDB.open('fitness')
      req.onsuccess = () => resolve(req.result)
      req.onerror = () => reject(req.error)
    })
    const idb = await openDb()
    const rows = await new Promise<Record<string, unknown>[]>((resolve, reject) => {
      const tx = idb.transaction([name], 'readonly')
      const req = tx.objectStore(name).getAll()
      req.onsuccess = () => resolve(req.result as Record<string, unknown>[])
      req.onerror = () => reject(req.error)
    })
    idb.close()
    return rows
  }, storeName)
}

async function countActiveWorkouts(page: Page): Promise<number> {
  const rows = await rawGetAll(page, 'workouts')
  return rows.filter((w) => w.status === 'active' && w.deleted === false).length
}

/**
 * Rewrites the seeded singleton settings row's `cycleStartDate` to
 * `offsetDays` days before today (local calendar date, computed in the
 * browser exactly like `todayLocal()` does — never `toISOString()`, which
 * is UTC and would shift the day). With a 6-day cycle
 * (`Lower A, Upper A, Rest, Lower B, Upper B, Rest`), `offsetDays: 2` lands
 * on cycleDay 3 — the first "Rest" — deterministically, regardless of what
 * today's real calendar date happens to be when the test runs.
 */
async function setCycleStartDateOffset(page: Page, offsetDays: number): Promise<void> {
  await page.evaluate(async (offset) => {
    const pad = (n: number) => String(n).padStart(2, '0')
    const d = new Date()
    d.setDate(d.getDate() - offset)
    const cycleStartDate = `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`

    const openDb = () => new Promise<IDBDatabase>((resolve, reject) => {
      const req = indexedDB.open('fitness')
      req.onsuccess = () => resolve(req.result)
      req.onerror = () => reject(req.error)
    })
    const idb = await openDb()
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

async function setCycleStartDateNull(page: Page): Promise<void> {
  await page.evaluate(async () => {
    const openDb = () => new Promise<IDBDatabase>((resolve, reject) => {
      const req = indexedDB.open('fitness')
      req.onsuccess = () => resolve(req.result)
      req.onerror = () => reject(req.error)
    })
    const idb = await openDb()
    const existing = await new Promise<Record<string, unknown>>((resolve, reject) => {
      const tx = idb.transaction(['settings'], 'readonly')
      const req = tx.objectStore('settings').get('app')
      req.onsuccess = () => resolve(req.result as Record<string, unknown>)
      req.onerror = () => reject(req.error)
    })
    await new Promise<void>((resolve, reject) => {
      const tx = idb.transaction(['settings'], 'readwrite')
      tx.objectStore('settings').put({ ...existing, cycleStartDate: null })
      tx.oncomplete = () => resolve()
      tx.onerror = () => reject(tx.error)
    })
    idb.close()
  })
}

test('a freshly seeded database resolves today to cycleDay 1 (Lower A) and shows its title, subtitle and minutes', async ({ page }) => {
  const card = page.getByTestId('todays-routine')
  await expect(card).toBeVisible()
  await expect(card).toContainText('Lower A')
  await expect(card).toContainText('Squat focus')
  await expect(card).toContainText('55 min')
  // `start-routine` moved out of the card and into the screen's bottom action
  // group in Task 8 (H3b) — inside the card it measured at y=223 on a 390x844
  // phone, the top third, against design contract §4's "every primary action
  // sits in the bottom third". Scoped to the screen rather than to the card,
  // and it now names the routine it starts.
  await expect(page.getByTestId('start-routine')).toBeVisible()
  await expect(page.getByTestId('start-routine')).toHaveText('Start Lower A')

  // G0: start-workout must be untouched and still present alongside the new card.
  await expect(page.getByTestId('start-workout')).toBeVisible()
})

test('starting from the routine pre-populates one row per targetSets, per exercise, in the displayed order', async ({ page }) => {
  await page.getByTestId('start-routine').click()

  // Lower A: 4+3+3+3+3+3+3+3+3 = 28 target sets across 9 exercises.
  await expect(page.getByTestId('set-row')).toHaveCount(28)
  await expect(page.getByTestId('finish-workout')).toBeVisible()

  // The workout is named after the routine.
  await expect(page.locator('h1')).toHaveText('Lower A')

  // Order matches the array position the user saw, not a shuffled one:
  // Back Squat (targetSets 4) is exerciseOrder 0, so its rows are first.
  // The screen renders the CATALOG name (RoutineExercise stores only an
  // exerciseId, no authored-name field) — derive the expectation through
  // the same source-name -> catalog mapping the app itself uses, rather
  // than hardcoding a second guess at the string.
  const headings = page.locator('h2')
  await expect(headings.first()).toHaveText(catalogNameFor('Back Squat'))
  await expect(headings.last()).toHaveText(catalogNameFor('Plank')) // Lower A's last slot

  // Every set row starts empty — awaiting entry, never pre-filled.
  const firstRow = page.getByTestId('set-row').first()
  await expect(firstRow.getByTestId('set-weight')).toHaveValue('')
  await expect(firstRow.getByTestId('set-reps')).toHaveValue('')
})

test('the pre-populated sets follow the repaired (displayed) order, not the raw stored sortOrder (G2b)', async ({ page }) => {
  // A dedicated 2-exercise fixture routine, written directly to IndexedDB
  // with a sortOrder that violates the section-grouping invariant — the
  // exact structure and technique e2e/routines.spec.ts's
  // seedViolatingRoutine uses (bench stored FIRST under a named "Warm-up"
  // section, the blank-section squat stored SECOND — an order the app
  // itself can never produce, but a future writer such as Plan 4's Sheets
  // sync might). A fresh fixture, rather than perturbing the real 9-slot
  // Lower A, avoids ambiguity: Lower A has other blank-section neighbours
  // (Leg Press, Walking Lunge) that would also get pulled into the front
  // of the repaired blank run, making "which one lands second" depend on
  // regroupBySection's internal tie-break rather than on this invariant.
  //
  // Lower A's own cycleDay is vacated so this fixture (cycleDay 1)
  // unambiguously becomes today's routine in its place.
  await page.evaluate(async () => {
    const openDb = () => new Promise<IDBDatabase>((resolve, reject) => {
      const req = indexedDB.open('fitness')
      req.onsuccess = () => resolve(req.result)
      req.onerror = () => reject(req.error)
    })
    const idb = await openDb()
    const now = Date.now()
    const routineId = 'e2e-today-g2b-violating-routine'

    const routines = await new Promise<Record<string, unknown>[]>((resolve, reject) => {
      const tx = idb.transaction(['routines'], 'readonly')
      const req = tx.objectStore('routines').getAll()
      req.onsuccess = () => resolve(req.result as Record<string, unknown>[])
      req.onerror = () => reject(req.error)
    })
    const lowerA = routines.find((r) => r.name === 'Lower A')!

    await new Promise<void>((resolve, reject) => {
      const tx = idb.transaction(['routines', 'routineExercises'], 'readwrite')
      tx.objectStore('routines').put({ ...lowerA, cycleDay: null }) // vacate cycleDay 1
      tx.objectStore('routines').put({
        id: routineId, name: 'G2B Violating Routine', subtitle: null, kind: 'training',
        estimatedMinutes: null, cycleDay: 1, sortOrder: 999, updatedAt: now, deleted: false,
      })
      const exercises = tx.objectStore('routineExercises')
      exercises.put({
        id: 'e2e-g2b-ex-1', routineId, exerciseId: 'barbell-bench-press', sortOrder: 0,
        targetSets: 2, repTarget: { text: '8-10', low: 8, high: 10, unit: 'reps', perSide: false },
        section: 'Warm-up', note: '', updatedAt: now, deleted: false,
      })
      exercises.put({
        id: 'e2e-g2b-ex-2', routineId, exerciseId: 'barbell-high-bar-squat', sortOrder: 1,
        targetSets: 2, repTarget: { text: '6-8', low: 6, high: 8, unit: 'reps', perSide: false },
        section: null, note: '', updatedAt: now, deleted: false,
      })
      tx.oncomplete = () => resolve()
      tx.onerror = () => reject(tx.error)
    })
    idb.close()
  })
  await page.reload()

  const card = page.getByTestId('todays-routine')
  await expect(card).toContainText('G2B Violating Routine')
  await page.getByTestId('start-routine').click()
  await expect(page.getByTestId('finish-workout')).toBeVisible()

  // listRoutineExercises repairs the order on read: the blank-section squat
  // sorts AHEAD of the named "Warm-up" bench entry it was stored after —
  // that repaired array position is what must drive exerciseOrder, so the
  // squat's block renders first, not the bench's.
  const headings = page.locator('h2')
  await expect(headings).toHaveCount(2)
  await expect(headings.first()).toHaveText(catalogNameFor('Back Squat'))
  await expect(headings.nth(1)).toHaveText(catalogNameFor('Barbell Bench Press'))
})

test('a rest day offers no start-routine control, but still shows its own title and rest-day actions', async ({ page }) => {
  await setCycleStartDateOffset(page, 2) // -> cycleDay 3, "Rest"
  await page.reload()

  const card = page.getByTestId('todays-routine')
  await expect(card).toBeVisible()
  await expect(card).toContainText('Rest')
  // Screen-scoped, not card-scoped: since Task 8's H3b fix `start-routine`
  // lives in the bottom action group, so "not in the card" would now pass
  // vacuously. It must be absent from the whole screen.
  await expect(page.getByTestId('start-routine')).toHaveCount(0)

  // start-workout (the free-lift path) is unaffected — still there.
  await expect(page.getByTestId('start-workout')).toBeVisible()

  // Daily actions (4) plus the rest-day extras (3) = 7, as additions, not a replacement.
  await expect(page.getByTestId('daily-action')).toHaveCount(7)
  const list = page.locator('body')
  await expect(list).toContainText('Steps') // a restDay-scoped action
  await expect(list).toContainText('Evening walk') // a daily-scoped action
})

test('a training day shows only the daily actions, not the rest-day extras', async ({ page }) => {
  // Fresh seed resolves to Lower A (cycleDay 1, training).
  await expect(page.getByTestId('todays-routine')).toContainText('Lower A')
  await expect(page.getByTestId('daily-action')).toHaveCount(4)
  await expect(page.locator('body')).not.toContainText('Steps')
})

test('no cycleStartDate means no todays-routine card at all — an honest absence, and Recent is untouched', async ({ page }) => {
  await setCycleStartDateNull(page)
  await page.reload()

  await expect(page.getByTestId('todays-routine')).toHaveCount(0)
  await expect(page.getByTestId('start-workout')).toBeVisible()
  // Daily (non-cycle) actions still render — they don't depend on the cycle resolving.
  await expect(page.getByTestId('daily-action')).toHaveCount(4)
})

test('start-routine is hidden once a workout is active, and resuming is the correct path back in', async ({ page }) => {
  await page.getByTestId('start-workout').click()
  await expect(page.getByTestId('finish-workout')).toBeVisible()

  // Reload: App's own `workoutActive` flag resets to false on mount, but
  // the active workout persisted in IndexedDB is picked back up by
  // useActiveWorkout — landing back on Today with `workout` truthy. This is
  // the one real scenario in which Today renders with a workout already
  // active (see e2e/logging-loop.spec.ts's "resumes an interrupted
  // workout"): the tab bar is otherwise hidden for the whole time a
  // workout is active, so Today can't normally be seen mid-workout at all.
  await page.reload()
  await expect(page.getByTestId('start-workout')).toContainText('Resume')

  const card = page.getByTestId('todays-routine')
  await expect(card).toBeVisible()
  await expect(card).toContainText('Lower A')
  // Screen-scoped since Task 8's H3b fix moved `start-routine` out of the
  // card — see the rest-day test above for why card-scoping would now pass
  // vacuously.
  await expect(page.getByTestId('start-routine')).toHaveCount(0)
})

test('a genuinely overlapping double-tap on start-routine cannot create two active workouts', async ({ page }) => {
  const startBtn = page.getByTestId('start-routine')
  await expect(startBtn).toBeVisible()

  // Two overlapping clicks, not sequential awaits — dispatched together via
  // Promise.all so both handlers can genuinely race, the same shape of bug
  // this project shipped once (see src/db/repo.ts's createWorkout doc
  // comment) whose sequential-await test passed while the real race did not.
  await Promise.all([startBtn.click(), startBtn.click()])

  await expect(page.getByTestId('finish-workout')).toBeVisible()
  await expect.poll(() => countActiveWorkouts(page)).toBe(1)
})

test('toggling a daily action persists across reload, and toggling twice returns it to unchecked (upsert, not append)', async ({ page }) => {
  const rows = page.getByTestId('daily-action')
  await expect(rows).toHaveCount(4)
  const first = rows.first()
  const checkbox = first.getByTestId('daily-action-check')
  await expect(checkbox).not.toBeChecked()

  await checkbox.click()
  await expect(checkbox).toBeChecked()

  await page.reload()
  const reloadedFirst = page.getByTestId('daily-action').first()
  const reloadedCheckbox = reloadedFirst.getByTestId('daily-action-check')
  await expect(reloadedCheckbox).toBeChecked()

  await reloadedCheckbox.click()
  await expect(reloadedCheckbox).not.toBeChecked()

  // Exactly one log row for this action/date pair regardless of how many
  // times it was toggled — not a streak, not a score, just one row.
  const logs = await rawGetAll(page, 'dailyActionLogs')
  expect(logs).toHaveLength(1)
})

test('a checkbox is a real, keyboard-reachable control with a correct checked state', async ({ page }) => {
  const checkbox = page.getByTestId('daily-action').first().getByTestId('daily-action-check')
  await expect(checkbox).toHaveAttribute('type', 'checkbox')
  await checkbox.focus()
  await expect(checkbox).toBeFocused()
  await page.keyboard.press('Space')
  await expect(checkbox).toBeChecked()
})

test('there is no horizontal scroll at 320px against the real seeded Lower A day, with the routine card and daily actions both showing', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 720 })
  const fitsViewport = () =>
    page.evaluate(() => {
      const el = document.documentElement
      return el.scrollWidth <= el.clientWidth
    })

  await expect(page.getByTestId('todays-routine')).toBeVisible()
  await expect(page.getByTestId('daily-action')).toHaveCount(4)
  await expect.poll(fitsViewport).toBe(true)
})

test('every touch target on the daily actions and routine card clears 44px', async ({ page }) => {
  // `boundingBox()` only waits for attachment, not for layout to settle —
  // a bare read can return a mid-layout box (or null) on a slow worker.
  // `expect.poll` retries until the real, settled geometry is available.
  const startBtn = page.getByTestId('start-routine')
  await expect.poll(async () => (await startBtn.boundingBox())?.height).toBeGreaterThanOrEqual(44)

  const actionRow = page.getByTestId('daily-action').first()
  await expect.poll(async () => (await actionRow.boundingBox())?.height).toBeGreaterThanOrEqual(44)
})

test('a screen-specific render throw shows the fallback, and tapping another tab is a genuine recovery, not a re-shown fallback', async ({ page }) => {
  // Corrupt `settings.cycleStartDate` to a number directly in IndexedDB —
  // plausible data from a future writer that bypasses the app's own types
  // (Plan 4's Sheets sync is the concrete example this suite already uses
  // elsewhere for the same reasoning), not a contrived fixture.
  // `todaysRoutine`'s `utcMidnight()` calls `dateStr.split('-')`, which
  // throws a TypeError given a number — synchronously inside
  // `loadTodayCycleData`'s async body, which becomes a rejected promise
  // that `useLiveQuery` re-throws during TodayScreen's render. Crucially,
  // this corrupts ONLY the field Today's cycle resolution reads —
  // History/Progress/Settings never touch `cycleStartDate` at all — so the
  // throw is screen-specific, not storage-wide. A storage-wide failure
  // (e.g. indexedDB.open itself failing) would crash every useLiveQuery
  // screen identically and wouldn't distinguish "the tab bar is visible"
  // from "tapping it actually shows real content" — this does.
  await page.evaluate(async () => {
    const openDb = () => new Promise<IDBDatabase>((resolve, reject) => {
      const req = indexedDB.open('fitness')
      req.onsuccess = () => resolve(req.result)
      req.onerror = () => reject(req.error)
    })
    const idb = await openDb()
    const existing = await new Promise<Record<string, unknown>>((resolve, reject) => {
      const tx = idb.transaction(['settings'], 'readonly')
      const req = tx.objectStore('settings').get('app')
      req.onsuccess = () => resolve(req.result as Record<string, unknown>)
      req.onerror = () => reject(req.error)
    })
    await new Promise<void>((resolve, reject) => {
      const tx = idb.transaction(['settings'], 'readwrite')
      // A number, not a string — the type AppSettings.cycleStartDate
      // promises but nothing enforces at the storage boundary.
      tx.objectStore('settings').put({ ...existing, cycleStartDate: 20260101 })
      tx.oncomplete = () => resolve()
      tx.onerror = () => reject(tx.error)
    })
    idb.close()
  })
  await page.reload()

  // The ErrorBoundary's fallback renders instead of a blank screen.
  await expect(page.getByTestId('error-boundary-fallback')).toBeVisible()

  // The tab bar survived the crash — it's outside the boundary (AppShell's
  // `nav` slot), not swallowed along with the failing screen.
  await expect(page.getByTestId('tab-settings')).toBeVisible()

  // Tapping another tab is a REAL recovery, not just the same cached
  // fallback re-rendered: Settings never reads cycleStartDate, and
  // AppShell's `resetKey={tab}` remounts a fresh ErrorBoundary on the tab
  // change, giving Settings a genuinely unpoisoned render attempt.
  await page.getByTestId('tab-settings').click()
  await expect(page.getByTestId('settings-screen')).toBeVisible()
  await expect(page.getByTestId('error-boundary-fallback')).toHaveCount(0)
})

test('finding 3 (final review): "Delete all data" recovers from the exact crash above, and re-seeds cleanly on the next reload', async ({ page }) => {
  // The concrete scenario the previous test's own corruption exposes as a
  // real trap: before this fix, "Delete all data" only ever soft-deleted
  // `workouts` and `sets` — it could never touch `settings.cycleStartDate`,
  // the one field actually broken here. A user who hit this crash and used
  // the escape hatch would reload straight back into the same crash,
  // forever, with no recourse short of clearing site storage from the
  // browser's own settings on a phone. This proves the fixed escape hatch
  // actually escapes.
  await page.evaluate(async () => {
    const openDb = () => new Promise<IDBDatabase>((resolve, reject) => {
      const req = indexedDB.open('fitness')
      req.onsuccess = () => resolve(req.result)
      req.onerror = () => reject(req.error)
    })
    const idb = await openDb()
    const existing = await new Promise<Record<string, unknown>>((resolve, reject) => {
      const tx = idb.transaction(['settings'], 'readonly')
      const req = tx.objectStore('settings').get('app')
      req.onsuccess = () => resolve(req.result as Record<string, unknown>)
      req.onerror = () => reject(req.error)
    })
    await new Promise<void>((resolve, reject) => {
      const tx = idb.transaction(['settings'], 'readwrite')
      tx.objectStore('settings').put({ ...existing, cycleStartDate: 20260101 })
      tx.oncomplete = () => resolve()
      tx.onerror = () => reject(tx.error)
    })
    idb.close()
  })
  await page.reload()
  await expect(page.getByTestId('error-boundary-fallback')).toBeVisible()

  // Reachable precisely because nav sits outside the boundary — see
  // AppShell's and ErrorBoundary's own doc comments for why that matters.
  await page.getByTestId('tab-settings').click()
  await expect(page.getByTestId('settings-screen')).toBeVisible()

  await page.getByTestId('delete-all-data').click()
  await page.getByTestId('confirm-delete').click()
  await expect(page.getByTestId('settings-screen')).toContainText('All data deleted.')

  await page.reload()

  // The real proof this is a genuine escape hatch, not a less-broken-
  // looking dead end: Today renders for real (not the fallback), AND the
  // programme has re-seeded — `seedIfEmpty`'s guard allows exactly this
  // once `settings` is reset and every routine is soft-deleted (see that
  // function's own doc comment).
  await expect(page.getByTestId('error-boundary-fallback')).toHaveCount(0)
  await expect(page.getByTestId('start-workout')).toBeVisible()
  await expect(page.getByTestId('todays-routine')).toBeVisible()
  await expect(page.getByTestId('todays-routine')).toContainText('Lower A')

  await page.getByTestId('tab-routines').click()
  await expect(page.getByTestId('routine-item')).toHaveCount(6)
})
