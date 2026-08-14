import { test, expect, type Page } from '@playwright/test'
import exercisesCatalog from '../src/data/exercises.json' with { type: 'json' }
import { EQUIPMENT_BY_ID } from '../src/data/equipment'

// Matches e2e/integration.spec.ts's own helper for the same assertion:
// boundingBox/scrollWidth-style reads do not auto-wait, so a page-level
// overflow check must be polled rather than sampled once.
const fitsViewport = (page: Page) => () =>
  page.evaluate(() => {
    const el = document.documentElement
    return el.scrollWidth <= el.clientWidth
  })

// `.sheet` is `position: fixed; inset: 0`, and a fixed-position box's own
// internal overflow never propagates up to the initial containing block —
// measured directly: forcing both chip rows to `flex-wrap: nowrap` left them
// overflowing their own boxes by 308px and 393px while `fitsViewport` above
// kept reading 320/320 unchanged. So `fitsViewport` alone cannot see a chip
// row that has stopped wrapping; it only catches something escaping the
// fixed sheet entirely (e.g. `.sheet` losing `position: fixed`). This checks
// each `[role="group"]` chip row directly, which the page-level poll cannot
// substitute for. Kept alongside `fitsViewport`, not instead of it — that
// poll still guards page-level regressions outside the sheet.
const chipRowsFitTheirOwnBox = (page: Page) => () =>
  page.evaluate(() =>
    Array.from(document.querySelectorAll<HTMLElement>('[role="group"]'))
      .every((row) => row.scrollWidth <= row.clientWidth),
  )

/**
 * Precomputes the exact expected row counts from the same catalog + equipment
 * data the app itself renders from, so the test can assert `toHaveCount(n)`
 * rather than reading `.count()` off the page and comparing two live numbers
 * (this repo's Playwright discipline: assert a settled count, don't sample
 * one imperatively). Only the 118 generated entries are counted here — none
 * of the 12 hand-authored customCatalog.ts additions are barbell+legs, so
 * they don't affect either figure, but this stays honest by only claiming
 * what it actually reads.
 */
const catalog = exercisesCatalog as { id: string; muscleGroup: string }[]
const barbellCount = catalog.filter((e) => EQUIPMENT_BY_ID[e.id] === 'barbell').length
const barbellLegsCount = catalog
  .filter((e) => EQUIPMENT_BY_ID[e.id] === 'barbell' && e.muscleGroup === 'legs').length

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
  // The catalog list is built straight from the static ALL_EXERCISES
  // import, so it already renders all 130 rows on the very first paint —
  // before the recentExerciseIds query could possibly have resolved. It
  // cannot anchor this assertion. `picker-ready` is the query's own
  // resolution marker (rendered once its useLiveQuery result is no longer
  // undefined), so waiting for it here is what actually rules out "query
  // still in flight" before asserting Recent's absence.
  await expect(page.getByTestId('picker-ready')).toHaveCount(1)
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
  // Recent rows carry their own testid (recent-option-<id>), distinct from
  // exercise-option-<id> used by the full catalog below — the same
  // exercise appears in both sections once it has history, and reusing one
  // testid across both would make it resolve to two nodes.
  await expect(page.getByTestId('picker-recent')
    .locator('[data-testid="recent-option-barbell-bench-press"]')).toHaveCount(1)
})

test('no horizontal page scroll at 320px with both chip rows present', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 568 })
  await page.goto('/')
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()
  await expect(page.getByTestId('muscle-chip-all')).toBeVisible()
  await expect(page.getByTestId('equipment-chip-all')).toBeVisible()
  await expect.poll(fitsViewport(page)).toBe(true)
  // fitsViewport alone can't see inside `.sheet` (position: fixed) — see the
  // comment on chipRowsFitTheirOwnBox above. This is the assertion that
  // actually proves each chip row itself doesn't overflow its own box.
  await expect.poll(chipRowsFitTheirOwnBox(page)).toBe(true)
})

test('an equipment chip narrows the list and combining it with a muscle chip narrows further', async ({ page }) => {
  await page.goto('/')
  await page.getByTestId('start-workout').click()
  await page.getByTestId('add-exercise').click()

  const options = page.locator('[data-testid^="exercise-option-"]')
  await expect(options.first()).toBeVisible()

  await page.getByTestId('equipment-chip-barbell').click()
  await expect(page.getByTestId('equipment-chip-barbell')).toHaveAttribute('aria-pressed', 'true')
  await expect(options).toHaveCount(barbellCount)

  await page.getByTestId('muscle-chip-legs').click()
  await expect(page.getByTestId('muscle-chip-legs')).toHaveAttribute('aria-pressed', 'true')
  await expect(options).toHaveCount(barbellLegsCount)
  expect(barbellLegsCount).toBeLessThan(barbellCount)
  expect(barbellLegsCount).toBeGreaterThan(0)
})
