import { test, expect } from '@playwright/test'

test.beforeEach(async ({ page }) => {
  await page.goto('./')
})

test('a workout started from a routine shows the authored rep target and note verbatim', async ({ page }) => {
  await page.getByTestId('start-routine').click()
  await expect(page.getByTestId('exercise-note')).toHaveCount(9)
  await expect(page.getByTestId('exercise-rep-target').first()).toHaveText('6-8')
  await expect(page.getByTestId('exercise-note').first())
    .toHaveText('Heavy. Full depth. 3 min rest.')
})

test('a per-side rep target renders as authored, not as a parsed number', async ({ page }) => {
  await page.getByTestId('start-routine').click()
  const targets = page.getByTestId('exercise-rep-target')
  await expect(targets).toHaveCount(9)
  await expect(targets.nth(4)).toHaveText('12 each leg')
  await expect(targets.nth(4)).not.toHaveText('12')
})

test('a free-lift workout shows no rep targets or notes', async ({ page }) => {
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()
  await expect(page.getByTestId('set-row')).toHaveCount(1)
  await expect(page.getByTestId('exercise-rep-target')).toHaveCount(0)
  await expect(page.getByTestId('exercise-note')).toHaveCount(0)
})
