import { test, expect, type Page } from '@playwright/test'

test.beforeEach(async ({ page }) => {
  // Playwright gives each test a fresh browser context, so IndexedDB starts
  // empty — no manual wipe needed. Do NOT add
  // `indexedDB.deleteDatabase()` here: it returns a request rather than a
  // promise, so it cannot be awaited and races the navigation.
  await page.goto('./')
})

const SECONDARY_TABS = [
  ['tab-routines', 'routines-screen'],
  ['tab-history', 'history-screen'],
  ['tab-progress', 'progress-screen'],
  ['tab-settings', 'settings-screen'],
] as const

/**
 * Logs one working set of barbell bench press through the real UI and
 * finishes the workout, so Progress/History/Today all see a genuine
 * completed session rather than a hand-inserted DB row. Leaves the app back
 * on the Today tab with the tab bar visible.
 */
async function logAndFinishSession(page: Page, weightKg: number, reps = 1) {
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()

  // Settle to 1 row before indexing with .first() — .count() and similar
  // reads don't auto-wait.
  await expect(page.getByTestId('set-row')).toHaveCount(1)
  const row = page.getByTestId('set-row').first()
  await row.getByTestId('set-weight').fill(String(weightKg))
  await row.getByTestId('set-reps').fill(String(reps))
  await row.getByTestId('complete-set').click()
  await expect(row.getByTestId('complete-set')).toBeDisabled()

  await page.getByTestId('finish-workout').click()
  // The tab bar re-mounting is the signal that we're back on the
  // non-workout shell, not merely that the click resolved.
  await expect(page.getByTestId('tab-today')).toHaveCount(1)
}

test('each of the five tabs opens its screen and marks aria-current', async ({ page }) => {
  // Measured at 17.2s under default-worker contention (2026-08-14 run) —
  // near the 20s global line. Own per-test headroom rather than raising the
  // global, so contention elsewhere in the suite stays visible.
  test.setTimeout(45_000)
  // Today has no screen-level testid; it's identified by start-workout.
  await expect(page.getByTestId('start-workout')).toBeVisible()
  await expect(page.getByTestId('tab-today')).toHaveAttribute('aria-current', 'page')

  for (const [tabId, screenId] of SECONDARY_TABS) {
    await page.getByTestId(tabId).click()
    await expect(page.getByTestId(screenId)).toBeVisible()
    await expect(page.getByTestId(tabId)).toHaveAttribute('aria-current', 'page')
  }

  await page.getByTestId('tab-today').click()
  await expect(page.getByTestId('start-workout')).toBeVisible()
  await expect(page.getByTestId('tab-today')).toHaveAttribute('aria-current', 'page')
})

test('the tab bar unmounts during an active workout and returns after finishing', async ({ page }) => {
  await expect(page.getByTestId('tab-today')).toHaveCount(1)

  await page.getByTestId('start-workout').click()
  // Count, not toBeHidden — the tab bar is deliberately unmounted during a
  // workout, not CSS-hidden, and toBeHidden would pass for either.
  await expect(page.getByTestId('tab-today')).toHaveCount(0)
  await expect(page.getByTestId('finish-workout')).toBeVisible()

  await page.getByTestId('finish-workout').click()
  await expect(page.getByTestId('tab-today')).toHaveCount(1)
})

test('every screen renders on an empty database without crashing', async ({ page }) => {
  await expect(page.getByTestId('start-workout')).toBeVisible()

  await page.getByTestId('tab-routines').click()
  await expect(page.getByTestId('routines-screen')).toBeVisible()
  // The database is not actually empty by the time this renders: Task 4's
  // seeder inserts the user's six-routine programme on first run, before
  // this test's very first `page.goto('./')`. So the routines screen shows
  // the seeded programme rather than the old static empty state — see the
  // Task 6 brief's F0 ruling. `toHaveCount` auto-waits.
  await expect(page.getByTestId('routine-item')).toHaveCount(6)
  await expect(page.getByTestId('routines-screen')).toContainText('Lower A')

  await page.getByTestId('tab-history').click()
  await expect(page.getByTestId('history-screen')).toBeVisible()

  await page.getByTestId('tab-progress').click()
  await expect(page.getByTestId('progress-screen')).toBeVisible()
  await expect(page.getByTestId('progress-screen')).toContainText('Log a few sessions')

  await page.getByTestId('tab-settings').click()
  await expect(page.getByTestId('settings-screen')).toBeVisible()

  await page.getByTestId('tab-today').click()
  await expect(page.getByTestId('start-workout')).toBeVisible()
})

test('progress stays honest below three sessions', async ({ page }) => {
  // Measured at 18.3s under default-worker contention (2026-08-14 run) —
  // near the 20s global line. Own per-test headroom rather than raising the
  // global, so contention elsewhere in the suite stays visible.
  test.setTimeout(45_000)
  await logAndFinishSession(page, 100)
  await logAndFinishSession(page, 110)

  await page.getByTestId('tab-progress').click()
  const screen = page.getByTestId('progress-screen')
  await expect(screen).toBeVisible()
  await expect(screen).toContainText('Log a few sessions')

  // The app must never fabricate a trend from fewer than three sessions —
  // the three stat cards must not be present at all.
  await expect(screen.getByText('Sessions', { exact: true })).toHaveCount(0)
  await expect(screen.getByText('Total volume', { exact: true })).toHaveCount(0)
  await expect(screen.getByText('Heaviest lift', { exact: true })).toHaveCount(0)
})

test('the load spine renders visibly on a session row', async ({ page }) => {
  // Measured at 16.7s under default-worker contention (2026-08-14 run) —
  // near the 20s global line. Own per-test headroom rather than raising the
  // global, so contention elsewhere in the suite stays visible.
  test.setTimeout(45_000)
  await logAndFinishSession(page, 140)

  await expect(page.getByTestId('session-item')).toHaveCount(1)
  const item = page.getByTestId('session-item')
  const spine = item.locator('[aria-hidden="true"]')
  await expect(spine).toBeVisible()

  // Regression guard: the spine shipped with `height: 100%` on a flex
  // child, which collapsed to 0 against a row with no definite height.
  // Poll rather than take one reading — boundingBox() does not auto-wait,
  // and the row can still be settling right after the tab switch.
  let measured: { height: number; leftDelta: number } | undefined
  await expect
    .poll(async () => {
      const spineBox = await spine.boundingBox()
      const rowBox = await item.boundingBox()
      if (!spineBox || !rowBox) return false
      measured = { height: spineBox.height, leftDelta: spineBox.x - rowBox.x }
      return spineBox.height > 0 && Math.abs(measured.leftDelta) <= 1
    })
    .toBe(true)

  expect(measured?.height).toBeGreaterThan(0)
  expect(Math.abs(measured?.leftDelta ?? Infinity)).toBeLessThanOrEqual(1)
})

test("settings' delete flow confirms, cancels, and deletes for real", async ({ page }) => {
  await logAndFinishSession(page, 100)

  await page.getByTestId('tab-settings').click()
  await expect(page.getByTestId('settings-screen')).toBeVisible()
  await expect(page.getByTestId('delete-all-data')).toBeVisible()

  await page.getByTestId('delete-all-data').click()
  await expect(page.getByTestId('confirm-delete')).toBeVisible()
  await expect(page.getByTestId('cancel-delete')).toBeVisible()

  await page.getByTestId('cancel-delete').click()
  await expect(page.getByTestId('delete-all-data')).toBeVisible()
  await expect(page.getByTestId('confirm-delete')).toHaveCount(0)
  await expect(page.getByTestId('cancel-delete')).toHaveCount(0)

  await page.getByTestId('delete-all-data').click()
  await page.getByTestId('confirm-delete').click()
  await expect(page.getByTestId('settings-screen')).toContainText('All data deleted.')

  await page.getByTestId('tab-today').click()
  await expect(page.getByTestId('session-item')).toHaveCount(0)
})

test('add set copies the previous row\'s weight and reps forward without completing it', async ({ page }) => {
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()

  // Settle to 1 row before indexing with .first() — .count() and similar
  // reads don't auto-wait.
  await expect(page.getByTestId('set-row')).toHaveCount(1)
  const firstRow = page.getByTestId('set-row').first()
  await firstRow.getByTestId('set-weight').fill('100')
  await firstRow.getByTestId('set-reps').fill('5')

  // Deliberately do not complete the first set — add-set must copy forward
  // from the freshest sibling row regardless of completion state.
  await page.getByTestId('add-set').click()

  await expect(page.getByTestId('set-row')).toHaveCount(2)
  const secondRow = page.getByTestId('set-row').nth(1)
  await expect(secondRow.getByTestId('set-weight')).toHaveValue('100')
  await expect(secondRow.getByTestId('set-reps')).toHaveValue('5')
})

test('there is no horizontal scroll at 320px on any screen', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 720 })

  const fitsViewport = () =>
    page.evaluate(() => {
      const el = document.documentElement
      return el.scrollWidth <= el.clientWidth
    })

  await expect(page.getByTestId('start-workout')).toBeVisible()
  await expect.poll(fitsViewport).toBe(true)

  for (const [tabId, screenId] of SECONDARY_TABS) {
    await page.getByTestId(tabId).click()
    await expect(page.getByTestId(screenId)).toBeVisible()
    await expect.poll(fitsViewport).toBe(true)
  }
})
