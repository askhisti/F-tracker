import { test, expect, type Page } from '@playwright/test'

test.beforeEach(async ({ page }) => {
  // Fresh IndexedDB per test (new browser context) — Task 4's seeder runs
  // on this very first load, so every test starts with the six-routine
  // programme already present.
  await page.goto('/')
  await page.getByTestId('tab-routines').click()
  await expect(page.getByTestId('routines-screen')).toBeVisible()
})

function routineRow(page: Page, name: string) {
  return page.getByTestId('routine-item').filter({ hasText: name })
}

/** Same helper shape as e2e/navigation.spec.ts — logs one completed working
 *  set through the real UI so a routine's spine has genuine history behind it. */
async function logAndFinishSession(page: Page, exerciseQuery: string, exerciseId: string, weightKg: number) {
  await page.getByTestId('tab-today').click()
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await page.getByTestId('exercise-search').fill(exerciseQuery)
  await page.getByTestId(`exercise-option-${exerciseId}`).click()

  await expect(page.getByTestId('set-row')).toHaveCount(1)
  const row = page.getByTestId('set-row').first()
  await row.getByTestId('set-weight').fill(String(weightKg))
  await row.getByTestId('set-reps').fill('3')
  await row.getByTestId('complete-set').click()
  await expect(row.getByTestId('complete-set')).toBeDisabled()

  await page.getByTestId('finish-workout').click()
  await expect(page.getByTestId('tab-today')).toHaveCount(1)
  await page.getByTestId('tab-routines').click()
}

test('the seeded six-day programme is visible, with rest days marked distinct and unstartable-looking', async ({ page }) => {
  await expect(page.getByTestId('routine-item')).toHaveCount(6)
  await expect(page.getByTestId('routines-screen')).toContainText('Lower A')
  await expect(page.getByTestId('routines-screen')).toContainText('Upper A')
  await expect(page.getByTestId('routines-screen')).toContainText('Lower B')
  await expect(page.getByTestId('routines-screen')).toContainText('Upper B')

  // Two rest days, each carrying the monochrome "Rest" label rather than any
  // colour-coding — colour means load and nothing else in this app.
  await expect(page.getByTestId('rest-label')).toHaveCount(2)

  // A rest routine has no exercises, so it can never have a spine — assert
  // there is no load-spine element (aria-hidden) inside either rest row.
  await expect(page.getByTestId('routine-item')).toHaveCount(6)
  const restRows = page.getByTestId('routine-item').filter({ has: page.getByTestId('rest-label') })
  await expect(restRows).toHaveCount(2)
  await expect(restRows.first().locator('[aria-hidden="true"]')).toHaveCount(0)
  await expect(restRows.last().locator('[aria-hidden="true"]')).toHaveCount(0)
})

test('a routine with no logged history renders no spine at all — not a grey stub', async ({ page }) => {
  const upperA = routineRow(page, 'Upper A')
  await expect(upperA).toHaveCount(1)
  await expect(upperA.locator('[aria-hidden="true"]')).toHaveCount(0)
})

test('the load spine renders with real geometry once history exists, and only on the matching routine', async ({ page }) => {
  // Back Squat (Lower A) resolves to barbell-high-bar-squat.
  await logAndFinishSession(page, 'squat', 'barbell-high-bar-squat', 140)

  await expect(page.getByTestId('routine-item')).toHaveCount(6)
  const lowerA = routineRow(page, 'Lower A')
  await expect(lowerA).toHaveCount(1)
  const spine = lowerA.locator('[aria-hidden="true"]')
  await expect(spine).toBeVisible()

  // Regression guard, same technique as e2e/navigation.spec.ts:111 — a
  // visual-looking DOM node is not evidence; only real rendered geometry is.
  let measured: { height: number; leftDelta: number } | undefined
  await expect
    .poll(async () => {
      const spineBox = await spine.boundingBox()
      const rowBox = await lowerA.boundingBox()
      if (!spineBox || !rowBox) return false
      measured = { height: spineBox.height, leftDelta: spineBox.x - rowBox.x }
      return spineBox.height > 0 && Math.abs(measured.leftDelta) <= 1
    })
    .toBe(true)

  expect(measured?.height).toBeGreaterThan(0)
  expect(Math.abs(measured?.leftDelta ?? Infinity)).toBeLessThanOrEqual(1)

  // Upper A shares no exercises with Lower A, so logging a squat must not
  // give it a spine too.
  const upperA = routineRow(page, 'Upper A')
  await expect(upperA.locator('[aria-hidden="true"]')).toHaveCount(0)
})

test('creating a routine opens the edit screen and the saved routine appears in the list', async ({ page }) => {
  await page.getByTestId('new-routine').click()
  await expect(page.getByTestId('routine-edit-screen')).toBeVisible()
  await expect(page.getByTestId('routine-name')).toHaveValue('')

  await page.getByTestId('routine-name').fill('Custom Day')
  await page.getByTestId('add-routine-exercise').click()
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()

  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(1)
  const item = page.getByTestId('routine-exercise-item').first()
  await item.getByTestId('routine-exercise-sets').fill('4')
  await item.getByTestId('routine-exercise-reps').fill('8-10')

  await page.getByTestId('save-routine').click()

  await expect(page.getByTestId('routines-screen')).toBeVisible()
  await expect(page.getByTestId('routine-item')).toHaveCount(7)
  await expect(routineRow(page, 'Custom Day')).toHaveCount(1)
})

test('cancelling a new-routine draft discards it without writing anything', async ({ page }) => {
  await page.getByTestId('new-routine').click()
  await page.getByTestId('routine-name').fill('Never Saved')
  await page.getByTestId('cancel-routine-edit').click()

  await expect(page.getByTestId('routines-screen')).toBeVisible()
  await expect(page.getByTestId('routine-item')).toHaveCount(6)
  await expect(routineRow(page, 'Never Saved')).toHaveCount(0)
})

test('editing an existing routine loads its real fields, and the rep-target field shows the exact authored text', async ({ page }) => {
  await routineRow(page, 'Lower A').click()
  await expect(page.getByTestId('routine-edit-screen')).toBeVisible()
  await expect(page.getByTestId('routine-name')).toHaveValue('Lower A')

  // 9 exercise slots authored for Lower A in legacy-ios/WorkoutPlan.swift.
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(9)

  // The rep-target field must display exactly what was authored — never a
  // parsed number — for both a plain range and a per-side count.
  const first = page.getByTestId('routine-exercise-item').first()
  await expect(first.getByTestId('routine-exercise-reps')).toHaveValue('6-8')

  const second = page.getByTestId('routine-exercise-item').nth(1)
  await expect(second.getByTestId('routine-exercise-reps')).toHaveValue('10 each leg')
})

test('move-down reorders an exercise, and the new order persists after save', async ({ page }) => {
  await routineRow(page, 'Lower A').click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(9)

  const firstBefore = page.getByTestId('routine-exercise-item').first()
  await expect(firstBefore.getByTestId('routine-exercise-reps')).toHaveValue('6-8')

  await firstBefore.getByTestId('move-down').click()

  // After the swap, the row now in first position carries what was
  // previously the second row's rep target.
  const firstAfter = page.getByTestId('routine-exercise-item').first()
  await expect(firstAfter.getByTestId('routine-exercise-reps')).toHaveValue('10 each leg')
  const secondAfter = page.getByTestId('routine-exercise-item').nth(1)
  await expect(secondAfter.getByTestId('routine-exercise-reps')).toHaveValue('6-8')

  await page.getByTestId('save-routine').click()
  await expect(page.getByTestId('routines-screen')).toBeVisible()

  // Re-open and confirm the swap was actually written, not just held in
  // local draft state.
  await routineRow(page, 'Lower A').click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(9)
  const reopened = page.getByTestId('routine-exercise-item').first()
  await expect(reopened.getByTestId('routine-exercise-reps')).toHaveValue('10 each leg')
})

test('the first exercise cannot move up and the last cannot move down', async ({ page }) => {
  await routineRow(page, 'Lower A').click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(9)

  const first = page.getByTestId('routine-exercise-item').first()
  const last = page.getByTestId('routine-exercise-item').last()
  await expect(first.getByTestId('move-up')).toBeDisabled()
  await expect(last.getByTestId('move-down')).toBeDisabled()
})

test('deleting a routine requires two steps and cancel backs out of it', async ({ page }) => {
  // Create a throwaway routine rather than deleting seeded content, so this
  // test doesn't entangle with the seed's fixed six-routine invariant.
  await page.getByTestId('new-routine').click()
  await page.getByTestId('routine-name').fill('Temp Routine')
  await page.getByTestId('save-routine').click()
  await expect(page.getByTestId('routine-item')).toHaveCount(7)

  await routineRow(page, 'Temp Routine').click()
  await expect(page.getByTestId('routine-edit-screen')).toBeVisible()
  await expect(page.getByTestId('delete-routine')).toBeVisible()

  await page.getByTestId('delete-routine').click()
  await expect(page.getByTestId('confirm-delete-routine')).toBeVisible()
  await expect(page.getByTestId('cancel-delete-routine')).toBeVisible()

  await page.getByTestId('cancel-delete-routine').click()
  await expect(page.getByTestId('delete-routine')).toBeVisible()
  await expect(page.getByTestId('confirm-delete-routine')).toHaveCount(0)

  await page.getByTestId('delete-routine').click()
  await page.getByTestId('confirm-delete-routine').click()

  await expect(page.getByTestId('routines-screen')).toBeVisible()
  await expect(page.getByTestId('routine-item')).toHaveCount(6)
  await expect(routineRow(page, 'Temp Routine')).toHaveCount(0)
})

test('a routine with no name cannot be saved', async ({ page }) => {
  await page.getByTestId('new-routine').click()
  await expect(page.getByTestId('save-routine')).toBeDisabled()
  await page.getByTestId('routine-name').fill('   ')
  await expect(page.getByTestId('save-routine')).toBeDisabled()
  await page.getByTestId('routine-name').fill('Real Name')
  await expect(page.getByTestId('save-routine')).toBeEnabled()
})

test('the routine edit screen has no horizontal scroll at 320px, even with an exercise added', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 720 })
  const fitsViewport = () =>
    page.evaluate(() => {
      const el = document.documentElement
      return el.scrollWidth <= el.clientWidth
    })

  await page.getByTestId('new-routine').click()
  await expect(page.getByTestId('routine-edit-screen')).toBeVisible()
  await expect.poll(fitsViewport).toBe(true)

  await page.getByTestId('add-routine-exercise').click()
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(1)
  await expect.poll(fitsViewport).toBe(true)
})

test('the tab bar unmounts while editing a routine and returns after save', async ({ page }) => {
  await expect(page.getByTestId('tab-routines')).toHaveCount(1)
  await page.getByTestId('new-routine').click()
  await expect(page.getByTestId('tab-routines')).toHaveCount(0)

  await page.getByTestId('routine-name').fill('Tab Bar Check')
  await page.getByTestId('save-routine').click()
  await expect(page.getByTestId('tab-routines')).toHaveCount(1)
})
