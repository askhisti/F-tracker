import { test, expect } from '@playwright/test'

test.beforeEach(async ({ page }) => {
  // Playwright gives each test a fresh browser context, so IndexedDB starts
  // empty — no manual wipe needed. Do NOT add
  // `indexedDB.deleteDatabase()` here: it returns a request rather than a
  // promise, so it cannot be awaited and races the navigation.
  await page.goto('./')
})

test('logs a barbell lift and a timed hold, then persists across reload', async ({ page }) => {
  // Measured at 17.2s under default-worker contention (2026-08-14 run) —
  // near the 20s global line. Own per-test headroom rather than raising the
  // global, so contention elsewhere in the suite stays visible.
  test.setTimeout(45_000)
  await page.getByTestId('start-workout').click()

  // A reps x weight exercise
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()

  // Settle the list to 1 row before indexing with .first() — .count() and
  // similar reads don't auto-wait, so indexing right after the click above
  // could read the DOM before React has committed the new row.
  await expect(page.getByTestId('set-row')).toHaveCount(1)
  const bench = page.getByTestId('set-row').first()
  await expect(bench.getByTestId('set-weight')).toBeVisible()
  await expect(bench.getByTestId('set-reps')).toBeVisible()
  await expect(bench.getByTestId('set-duration')).toHaveCount(0)

  await bench.getByTestId('set-weight').fill('80')
  await bench.getByTestId('set-reps').fill('8')
  await bench.getByTestId('complete-set').click()
  await expect(bench.getByTestId('complete-set')).toBeDisabled()

  // A time-based exercise — the case the original schema could not log
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('plank')
  await page.getByTestId('exercise-option-forearm-plank').click()

  // Same reasoning: settle to 2 rows before indexing with .last().
  await expect(page.getByTestId('set-row')).toHaveCount(2)
  const plank = page.getByTestId('set-row').last()
  await expect(plank.getByTestId('set-duration')).toBeVisible()
  await expect(plank.getByTestId('set-weight')).toHaveCount(0)
  await expect(plank.getByTestId('set-reps')).toHaveCount(0)

  await plank.getByTestId('set-duration').fill('60')
  await plank.getByTestId('complete-set').click()
  await expect(plank.getByTestId('complete-set')).toBeDisabled()
  await expect(plank.getByTestId('set-duration')).toHaveValue('60')

  await page.getByTestId('finish-workout').click()
  await expect(page.getByTestId('session-item')).toHaveCount(1)

  // Persistence
  await page.reload()
  await expect(page.getByTestId('session-item')).toHaveCount(1)
})

test('resumes an interrupted workout after a reload', async ({ page }) => {
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('squat')
  await page.getByTestId('exercise-option-barbell-high-bar-squat').click()
  await expect(page.getByTestId('set-row')).toHaveCount(1)
  await page.getByTestId('set-row').first().getByTestId('set-weight').fill('120')
  await page.getByTestId('set-row').first().getByTestId('set-reps').fill('3')

  await page.reload()
  await expect(page.getByTestId('start-workout')).toContainText('Resume')

  // The set itself must survive, not just the workout row.
  await page.getByTestId('start-workout').click()
  await expect(page.getByTestId('set-row')).toHaveCount(1)
  const resumed = page.getByTestId('set-row').first()
  await expect(resumed.getByTestId('set-weight')).toHaveValue('120')
  await expect(resumed.getByTestId('set-reps')).toHaveValue('3')
})

test('works in an insecure context, where crypto.randomUUID is unavailable', async ({ page }) => {
  // Simulates being served over plain HTTP to a LAN address — how the app is
  // reached from a phone. randomUUID is secure-context gated; getRandomValues is not.
  await page.addInitScript(() => {
    Object.defineProperty(window.crypto, 'randomUUID', {
      value: undefined, configurable: true, writable: true,
    })
  })
  await page.goto('./')
  await page.getByTestId('start-workout').click()
  await expect(page.getByTestId('add-exercise')).toBeVisible()

  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()
  await expect(page.getByTestId('set-row')).toHaveCount(1)

  const row = page.getByTestId('set-row').first()
  await row.getByTestId('set-weight').fill('80')
  await row.getByTestId('set-reps').fill('8')
  await row.getByTestId('complete-set').click()
  await expect(row.getByTestId('complete-set')).toBeDisabled()

  await page.getByTestId('finish-workout').click()
  await expect(page.getByTestId('session-item')).toHaveCount(1)
})

test('finds an exercise by abbreviation', async ({ page }) => {
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('bnch')
  await expect(page.getByTestId('exercise-option-barbell-bench-press')).toBeVisible()
})

test('a completed set cannot be edited into an invalid state', async ({ page }) => {
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()
  await expect(page.getByTestId('set-row')).toHaveCount(1)

  const row = page.getByTestId('set-row').first()
  await row.getByTestId('set-weight').fill('80')
  await row.getByTestId('set-reps').fill('8')
  await row.getByTestId('complete-set').click()
  await expect(row.getByTestId('complete-set')).toBeDisabled()

  // The inputs must be locked, so a completed set can never lose a required field.
  await expect(row.getByTestId('set-weight')).toBeDisabled()
  await expect(row.getByTestId('set-reps')).toBeDisabled()
  await expect(row.getByTestId('set-weight')).toHaveValue('80')
})
