import { test, expect } from '@playwright/test'

test.beforeEach(async ({ page }) => {
  // Fresh browser context per test, so IndexedDB starts empty — no manual
  // wipe needed (see e2e/logging-loop.spec.ts's own comment on this).
  await page.goto('/')
})

test('pre-fills a set from the last completed session and shows the "last time" reference, leaving it uncompleted', async ({ page }) => {
  test.setTimeout(45_000)

  // First-ever bench session: no history yet, so nothing pre-fills and no
  // last-time reference renders.
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()

  await expect(page.getByTestId('set-row')).toHaveCount(1)
  const first = page.getByTestId('set-row').first()
  await expect(first.getByTestId('set-weight')).toHaveValue('')
  await expect(first.getByTestId('set-reps')).toHaveValue('')
  await expect(first.getByTestId('last-time')).toHaveCount(0)

  await first.getByTestId('set-weight').fill('100')
  await first.getByTestId('set-reps').fill('5')
  await first.getByTestId('complete-set').click()
  await expect(first.getByTestId('complete-set')).toBeDisabled()

  await page.getByTestId('finish-workout').click()
  await expect(page.getByTestId('session-item')).toHaveCount(1)

  // A second bench session: the new row pre-fills from the finished one
  // above, and shows it as the muted "last time" reference.
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()

  await expect(page.getByTestId('set-row')).toHaveCount(1)
  const second = page.getByTestId('set-row').first()
  await expect(second.getByTestId('set-weight')).toHaveValue('100')
  await expect(second.getByTestId('set-reps')).toHaveValue('5')
  await expect(second.getByTestId('last-time')).toHaveText('Last time 100 kg × 5')

  // Pre-fill is a starting point, not a claim the set already happened:
  // the row stays uncompleted and fully editable, not locked like a
  // completed row would be.
  await expect(second.getByTestId('set-weight')).toBeEnabled()
  await expect(second.getByTestId('set-reps')).toBeEnabled()
  await expect(second.getByTestId('complete-set')).toBeEnabled()

  // A different, first-ever exercise in the same workout pre-fills nothing
  // and shows no last-time reference of its own — absence, not a
  // placeholder, and no bleed-through from the bench block above.
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('squat')
  await page.getByTestId('exercise-option-barbell-high-bar-squat').click()

  await expect(page.getByTestId('set-row')).toHaveCount(2)
  const squat = page.getByTestId('set-row').last()
  await expect(squat.getByTestId('set-weight')).toHaveValue('')
  await expect(squat.getByTestId('set-reps')).toHaveValue('')
  await expect(squat.getByTestId('last-time')).toHaveCount(0)
})

test('a timed exercise pre-fills its duration and shows the last-time reference in seconds', async ({ page }) => {
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('plank')
  await page.getByTestId('exercise-option-forearm-plank').click()

  await expect(page.getByTestId('set-row')).toHaveCount(1)
  const first = page.getByTestId('set-row').first()
  await expect(first.getByTestId('last-time')).toHaveCount(0)
  await first.getByTestId('set-duration').fill('60')
  await first.getByTestId('complete-set').click()
  await expect(first.getByTestId('complete-set')).toBeDisabled()

  await page.getByTestId('finish-workout').click()
  await expect(page.getByTestId('session-item')).toHaveCount(1)

  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('plank')
  await page.getByTestId('exercise-option-forearm-plank').click()

  await expect(page.getByTestId('set-row')).toHaveCount(1)
  const second = page.getByTestId('set-row').first()
  await expect(second.getByTestId('set-duration')).toHaveValue('60')
  await expect(second.getByTestId('last-time')).toHaveText('Last time 60s')
  await expect(second.getByTestId('complete-set')).toBeEnabled()
})
