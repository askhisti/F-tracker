import { test, expect } from '@playwright/test'

test.beforeEach(async ({ page }) => {
  await page.goto('./')
  await page.getByTestId('tab-settings').click()
  await expect(page.getByTestId('settings-screen')).toBeVisible()
})

test('bar weight, default rest and available plates round-trip across a reload', async ({ page }) => {
  const barWeight = page.getByTestId('bar-weight')
  const defaultRest = page.getByTestId('default-rest')
  const availablePlates = page.getByTestId('available-plates')

  // Sanity: the hardcoded-defaults hint no longer mentions bar weight — it
  // moved into an editable field.
  await expect(barWeight).toHaveValue('20')
  await expect(defaultRest).toHaveValue('120')
  await expect(availablePlates).toHaveValue('25, 20, 15, 10, 5, 2.5, 1.25')

  await barWeight.fill('25')
  await barWeight.blur()
  await expect(barWeight).toHaveValue('25')

  await defaultRest.fill('90')
  await defaultRest.blur()
  await expect(defaultRest).toHaveValue('90')

  // Deliberately unsorted input — commit re-sorts descending, so the field
  // should reflect the sorted order once the write round-trips back in.
  await availablePlates.fill('5, 20, 10')
  await availablePlates.blur()
  await expect(availablePlates).toHaveValue('20, 10, 5')

  await page.reload()
  await page.getByTestId('tab-settings').click()

  await expect(page.getByTestId('bar-weight')).toHaveValue('25')
  await expect(page.getByTestId('default-rest')).toHaveValue('90')
  await expect(page.getByTestId('available-plates')).toHaveValue('20, 10, 5')
})

test('an invalid bar weight shows the error copy and does not persist', async ({ page }) => {
  const barWeight = page.getByTestId('bar-weight')
  await expect(barWeight).toHaveValue('20')

  await barWeight.fill('0')
  await barWeight.blur()
  await expect(page.getByText('Bar weight must be greater than 0. Not saved.')).toBeVisible()

  await page.reload()
  await page.getByTestId('tab-settings').click()
  // The bad write never landed — the default is exactly what a fresh
  // profile still reads back after the rejected edit.
  await expect(page.getByTestId('bar-weight')).toHaveValue('20')
})

test('an invalid default rest and an invalid plates list also show their own error copy and do not persist', async ({ page }) => {
  const defaultRest = page.getByTestId('default-rest')
  await defaultRest.fill('-30')
  await defaultRest.blur()
  await expect(page.getByText('Default rest must be greater than 0. Not saved.')).toBeVisible()

  const availablePlates = page.getByTestId('available-plates')
  await availablePlates.fill('20, 0, 5')
  await availablePlates.blur()
  await expect(page.getByText('Plates must be a list of numbers greater than 0. Not saved.')).toBeVisible()

  await page.reload()
  await page.getByTestId('tab-settings').click()
  await expect(page.getByTestId('default-rest')).toHaveValue('120')
  await expect(page.getByTestId('available-plates')).toHaveValue('25, 20, 15, 10, 5, 2.5, 1.25')
})
