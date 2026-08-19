import { test, expect } from '@playwright/test'

test.beforeEach(async ({ page }) => {
  // Fresh IndexedDB per test — the seeder runs on this very first load and
  // anchors cycleStartDate to today, so "today" always resolves to cycleDay
  // 1 (Lower A) with no further setup.
  await page.goto('./')
})

test('changing the cycle start date changes what Today says to train', async ({ page }) => {
  // Measured at 21.3s under default-worker contention (2026-08-14 run) —
  // over the 20s global line. Own per-test headroom rather than raising the
  // global, so contention elsewhere in the suite stays visible.
  test.setTimeout(45_000)
  await expect(page.getByTestId('todays-routine')).toContainText('Lower A')
  await page.getByTestId('tab-settings').click()

  const today = new Date()
  const shifted = new Date(today.getTime() - 86_400_000)
  const shiftedIso = `${shifted.getFullYear()}-${String(shifted.getMonth() + 1).padStart(2, '0')}-${String(shifted.getDate()).padStart(2, '0')}`

  await page.getByTestId('cycle-start-date').fill(shiftedIso)
  await expect(page.getByTestId('cycle-today-name')).toContainText('Upper A')

  await page.getByTestId('tab-today').click()
  await expect(page.getByTestId('todays-routine')).toContainText('Upper A')
  await expect(page.getByTestId('start-routine')).toHaveText('Start Upper A')
})

test('the anchor survives a reload', async ({ page }) => {
  await page.getByTestId('tab-settings').click()
  await page.getByTestId('cycle-start-date').fill('2026-01-02')
  // Must actually resolve a routine, not just render non-empty text — the
  // element's other possible state ("No routine scheduled for today.") is
  // itself non-empty, so `not.toHaveText('')` could never fail here. This
  // waits for the write to land before the reload below.
  await expect(page.getByTestId('cycle-today-name')).toContainText('Today:')

  await page.reload()
  await page.getByTestId('tab-settings').click()
  await expect(page.getByTestId('cycle-start-date')).toHaveValue('2026-01-02')
})
