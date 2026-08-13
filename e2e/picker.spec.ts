import { test, expect } from '@playwright/test'

test.beforeEach(async ({ page }) => {
  // Playwright gives each test a fresh browser context, so IndexedDB starts
  // empty — no manual wipe needed. Do NOT add
  // `indexedDB.deleteDatabase()` here: it returns a request rather than a
  // promise, so it cannot be awaited and races the navigation.
  await page.goto('/')
})

test('shows the whole catalog with no 60-item cap', async ({ page }) => {
  await page.goto('/')
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await expect(page.getByTestId('muscle-chip-all')).toBeVisible()
  await expect(page.locator('[data-testid^="exercise-option-"]')).toHaveCount(130)
})

test('a muscle chip narrows the list and only that chip reads selected', async ({ page }) => {
  await page.goto('/')
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('muscle-chip-legs').click()
  const options = page.locator('[data-testid^="exercise-option-"]')
  await expect(options).not.toHaveCount(130)
  await expect(options.first()).toBeVisible()
  await expect(page.getByTestId('muscle-chip-legs')).toHaveAttribute('aria-pressed', 'true')
  await expect(page.getByTestId('muscle-chip-chest')).toHaveAttribute('aria-pressed', 'false')
})

test('Recent is hidden with no history and appears after a logged set', async ({ page }) => {
  await page.goto('/')
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await expect(page.getByTestId('picker-recent')).toHaveCount(0)
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()
  const row = page.getByTestId('set-row').first()
  await expect(page.getByTestId('set-row')).toHaveCount(1)
  await row.getByTestId('set-weight').fill('100')
  await row.getByTestId('set-reps').fill('5')
  await row.getByTestId('complete-set').click()
  await expect(row.getByTestId('complete-set')).toBeDisabled()
  await page.getByTestId('add-exercise').click()
  await expect(page.getByTestId('picker-recent')).toBeVisible()
  await expect(page.getByTestId('picker-recent')
    .locator('[data-testid="exercise-option-barbell-bench-press"]')).toHaveCount(1)
})

test('no horizontal page scroll at 320px with the chip row present', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 568 })
  await page.goto('/')
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await expect(page.getByTestId('muscle-chip-all')).toBeVisible()
  const overflows = await page.evaluate(() =>
    document.documentElement.scrollWidth > document.documentElement.clientWidth)
  expect(overflows).toBe(false)
})
