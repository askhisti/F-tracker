import { test, expect, type Page } from '@playwright/test'

test.beforeEach(async ({ page }) => {
  // Fresh IndexedDB per test (new browser context) — Task 4's seeder runs
  // on this very first load, so every test starts with the six-routine
  // programme already present.
  await page.goto('./')
  await page.getByTestId('tab-routines').click()
  await expect(page.getByTestId('routines-screen')).toBeVisible()
})

function routineRow(page: Page, name: string) {
  return page.getByTestId('routine-item').filter({ hasText: name })
}

/**
 * Writes a routine straight into IndexedDB via the raw browser API — no
 * Dexie, no `saveRoutine`, no app code of any kind. This is deliberate:
 * the point of the round-3 review finding is that the app's own guards
 * (the edit screen's in-session checks, `saveRoutine`'s diff) can't
 * protect against data that arrives some other way — which is exactly
 * what a future Google Sheets sync pull would be (Plan 4). The stored
 * `sortOrder` here strands a blank-section exercise after a named one,
 * violating the section-grouping invariant before the screen ever opens.
 */
async function seedViolatingRoutine(page: Page) {
  await page.evaluate(async () => {
    const openDb = () => new Promise<IDBDatabase>((resolve, reject) => {
      const req = indexedDB.open('fitness')
      req.onsuccess = () => resolve(req.result)
      req.onerror = () => reject(req.error)
    })
    const idb = await openDb()
    const now = Date.now()
    const routineId = 'e2e-round3-violating-routine'
    await new Promise<void>((resolve, reject) => {
      const tx = idb.transaction(['routines', 'routineExercises'], 'readwrite')
      tx.objectStore('routines').put({
        id: routineId, name: 'Round 3 Violating Routine', subtitle: null, kind: 'training',
        estimatedMinutes: null, cycleDay: null, sortOrder: 999, updatedAt: now, deleted: false,
      })
      // "Warm-up" (a named section) stored FIRST, the blank-section squat
      // stored SECOND — exactly the order the app itself can never
      // produce, since `saveRoutine`/`listRoutineExercises` both repair it.
      tx.objectStore('routineExercises').put({
        id: 'e2e-round3-ex-1', routineId, exerciseId: 'barbell-bench-press', sortOrder: 0,
        targetSets: 3, repTarget: { text: '8-10', low: 8, high: 10, unit: 'reps', perSide: false },
        section: 'Warm-up', note: '', updatedAt: now, deleted: false,
      })
      tx.objectStore('routineExercises').put({
        id: 'e2e-round3-ex-2', routineId, exerciseId: 'barbell-high-bar-squat', sortOrder: 1,
        targetSets: 3, repTarget: { text: '6-8', low: 6, high: 8, unit: 'reps', perSide: false },
        section: null, note: '', updatedAt: now, deleted: false,
      })
      tx.oncomplete = () => resolve()
      tx.onerror = () => reject(tx.error)
    })
    idb.close()
  })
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
  // Measured at 13.2s under default-worker contention (2026-08-14 run) —
  // near the 20s global line. Own per-test headroom rather than raising the
  // global, so contention elsewhere in the suite stays visible.
  test.setTimeout(45_000)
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

test('the Kind control has a visible, non-clipped focus ring when tabbed to', async ({ page }) => {
  await page.getByTestId('new-routine').click()
  await expect(page.getByTestId('routine-edit-screen')).toBeVisible()

  // Reach it via real keyboard navigation, not `.focus()` — a
  // script-triggered focus does not reliably match `:focus-visible` in
  // Chromium, which would make this test pass even if the fix were
  // reverted (a false negative for the exact regression it's guarding).
  await page.getByTestId('routine-subtitle').click()
  await page.keyboard.press('Tab')
  const training = page.getByTestId('routine-kind-training')
  await expect(training).toBeFocused()

  // `.segmented` clips to its own border radius (`overflow: hidden`), and
  // the global focus ring (base.css) is drawn with a *positive*
  // `outline-offset: 2px` by default — entirely in the clipped-away region,
  // so a segment with no override renders no visible ring at all despite
  // `outline-width`/`outline-color` both being genuinely set. The fix pulls
  // it inside with a negative offset (the same trick `Row.module.css`
  // already uses) — assert that computed value directly, not just that
  // *an* outline rule matched.
  const outline = await training.evaluate((el) => {
    const s = getComputedStyle(el)
    return { width: s.outlineWidth, style: s.outlineStyle, offset: s.outlineOffset }
  })
  expect(outline.width).not.toBe('0px')
  expect(outline.style).not.toBe('none')
  expect(parseFloat(outline.offset)).toBeLessThan(0)
})

test("different routines' spines are tinted by their own heaviest logged weight, not just any weight", async ({ page }) => {
  // Measured at 19.6s under default-worker contention (2026-08-14 run) —
  // near the 20s global line. Own per-test headroom rather than raising the
  // global, so contention elsewhere in the suite stays visible.
  test.setTimeout(45_000)
  // Ruling B (F1): a routine's tier comes from ITS OWN exercises' history
  // only. Logging a much heavier squat (Lower A) than bench (Upper A)
  // should produce two visibly different tiers — a bug that mapped every
  // routine to the same tier (e.g. always returning 'none') would still
  // pass a test that only checks a spine renders, not what colour it is.
  await logAndFinishSession(page, 'squat', 'barbell-high-bar-squat', 140) // -> t25 (heaviest tier)
  await logAndFinishSession(page, 'bench', 'barbell-bench-press', 40)     // -> t10 (a lighter tier)

  await expect(page.getByTestId('routine-item')).toHaveCount(6)
  const lowerASpine = routineRow(page, 'Lower A').locator('[aria-hidden="true"]')
  const upperASpine = routineRow(page, 'Upper A').locator('[aria-hidden="true"]')
  await expect(lowerASpine).toBeVisible()
  await expect(upperASpine).toBeVisible()

  const [lowerColor, upperColor] = await Promise.all([
    lowerASpine.evaluate((el) => getComputedStyle(el).backgroundColor),
    upperASpine.evaluate((el) => getComputedStyle(el).backgroundColor),
  ])
  expect(lowerColor).not.toBe(upperColor)
})

test('creating a routine opens the edit screen and the saved routine appears in the list', async ({ page }) => {
  // Measured at 17.4s under default-worker contention (2026-08-14 run) —
  // near the 20s global line. Own per-test headroom rather than raising the
  // global, so contention elsewhere in the suite stays visible.
  test.setTimeout(45_000)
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

test('editing and saving seeded Lower A keeps it anchored in the cycle (finding 2: cycleDay/sortOrder must survive a save)', async ({ page }) => {
  // `saveRoutine`'s update path only ever writes back
  // {name, subtitle, kind, estimatedMinutes} — `cycleDay` and `sortOrder`
  // survive today only because Dexie's `update()` is a partial merge, not
  // because `saveRoutine` explicitly preserves them. Every other editing
  // test in this file re-opens the routine from the LIST, which reads
  // `listRoutines()` — a query that never looks at `cycleDay` — so none of
  // them can catch a regression here. Returning to Today, which resolves
  // "today's routine" by matching `cycleDay` against the live cycle
  // (`src/engines/cycle.ts`), is the only observable proof cycleDay is
  // still non-null after the save.
  await routineRow(page, 'Lower A').click()
  await expect(page.getByTestId('routine-edit-screen')).toBeVisible()

  // Change a field that IS part of the update payload, to prove a real
  // save happened rather than a no-op equal to the seeded data.
  await page.getByTestId('routine-subtitle').fill('Squat focus (edited)')
  await page.getByTestId('save-routine').click()
  await expect(page.getByTestId('routines-screen')).toBeVisible()
  await expect(routineRow(page, 'Lower A')).toHaveCount(1)

  await page.getByTestId('tab-today').click()
  const card = page.getByTestId('todays-routine')
  await expect(card).toBeVisible()
  await expect(card).toContainText('Lower A')
  await expect(card).toContainText('Squat focus (edited)')
  await expect(page.getByTestId('start-routine')).toBeVisible()
  await expect(page.getByTestId('start-routine')).toHaveText('Start Lower A')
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

test('exercise sections render as headings exactly once each, and the ungrouped run has none', async ({ page }) => {
  // Lower A: 4 ungrouped, then "Knee Prehab" (3), then "Core" (2) — spec §2.2.
  await routineRow(page, 'Lower A').click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(9)

  const screen = page.getByTestId('routine-edit-screen')
  await expect(screen.getByRole('heading', { level: 3, name: 'Knee Prehab', exact: true })).toHaveCount(1)
  await expect(screen.getByRole('heading', { level: 3, name: 'Core', exact: true })).toHaveCount(1)
  // The four ungrouped entries at the top get no heading text at all —
  // only these two named ones exist anywhere on the screen.
  await expect(screen.getByRole('heading', { level: 3 })).toHaveCount(2)
})

test('move-up is disabled where it would split a section\'s run, closing the reorder route to the section-grouping bug', async ({ page }) => {
  // Eccentric Step-Down is Lower A's 5th slot (index 4) — the first member
  // of "Knee Prehab". Moving it up would swap it with the ungrouped Walking
  // Lunge, interleaving an ungrouped entry into the middle of that run and
  // making "Knee Prehab" print twice — the exact bug this closes.
  await routineRow(page, 'Lower A').click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(9)

  const eccentricStepDown = page.getByTestId('routine-exercise-item').nth(4)
  await expect(eccentricStepDown.getByTestId('routine-exercise-reps')).toHaveValue('12 each leg')
  await expect(eccentricStepDown.getByTestId('move-up')).toBeDisabled()

  // Reordering within the same section is still allowed — the invariant is
  // about contiguity, not about freezing the whole list.
  const terminalKneeExtension = page.getByTestId('routine-exercise-item').nth(5)
  await expect(terminalKneeExtension.getByTestId('move-up')).toBeEnabled()
  await terminalKneeExtension.getByTestId('move-up').click()
  await expect(page.getByTestId('routine-exercise-item').nth(4).getByTestId('routine-exercise-reps'))
    .toHaveValue('20 each leg') // Terminal Knee Extension, now first in the section

  const screen = page.getByTestId('routine-edit-screen')
  await expect(screen.getByRole('heading', { level: 3, name: 'Knee Prehab', exact: true })).toHaveCount(1)
})

test('typing a distant section\'s exact name relocates the entry there instead of splitting that section in two', async ({ page }) => {
  await routineRow(page, 'Lower A').click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(9)

  // Plank is Lower A's last slot (index 8, "Core", alongside Dead Bug at
  // index 7). Renaming it to "Knee Prehab" — a section three slots away,
  // not adjacent to it — is the review's "second route": a direct field
  // edit that, without regrouping, would leave "Knee Prehab" split by
  // "Core" sitting in between.
  const plank = page.getByTestId('routine-exercise-item').nth(8)
  await expect(plank.getByTestId('routine-exercise-reps')).toHaveValue('45 sec')
  await plank.getByTestId('routine-exercise-section').fill('Knee Prehab')

  const screen = page.getByTestId('routine-edit-screen')
  await expect(screen.getByRole('heading', { level: 3, name: 'Knee Prehab', exact: true })).toHaveCount(1)
  await expect(screen.getByRole('heading', { level: 3, name: 'Core', exact: true })).toHaveCount(1)
  await expect(screen.getByRole('heading', { level: 3 })).toHaveCount(2) // never printed twice

  // Plank (renamed) now sits with its new section's other members; Dead
  // Bug (still "Core", now the section's only member) ends up last.
  await expect(page.getByTestId('routine-exercise-item').nth(7).getByTestId('routine-exercise-reps'))
    .toHaveValue('45 sec') // Plank
  await expect(page.getByTestId('routine-exercise-item').nth(8).getByTestId('routine-exercise-reps'))
    .toHaveValue('10 each side') // Dead Bug
})

test('round 2: typing a section name into the first of two blank exercises does not leave the second reading as part of it', async ({ page }) => {
  // Exact reproduction of the review's route-1 finding: a fresh routine,
  // two blank exercises, "Warm-up" typed into the FIRST one's section.
  // The duplicate-heading half of the original bug was fixed in round 1,
  // but this — a blank entry stranded after a named run, rendering with
  // no heading of its own and reading as part of that section — was not.
  await page.getByTestId('new-routine').click()
  await page.getByTestId('routine-name').fill('Round 2 Route 1 Check')

  await page.getByTestId('add-routine-exercise').click()
  await page.getByTestId('exercise-search').fill('bench')
  await page.getByTestId('exercise-option-barbell-bench-press').click()

  await page.getByTestId('add-routine-exercise').click()
  await page.getByTestId('exercise-search').fill('squat')
  await page.getByTestId('exercise-option-barbell-high-bar-squat').click()

  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(2)
  const benchItem = page.getByTestId('routine-exercise-item').filter({ hasText: 'Barbell Bench Press' })
  const squatItem = page.getByTestId('routine-exercise-item').filter({ hasText: 'Barbell High-Bar Squat' })
  await expect(benchItem).toHaveCount(1)
  await expect(squatItem).toHaveCount(1)

  await benchItem.getByTestId('routine-exercise-section').fill('Warm-up')

  const screen = page.getByTestId('routine-edit-screen')
  await expect(screen.getByRole('heading', { level: 3, name: 'Warm-up', exact: true })).toHaveCount(1)
  await expect(screen.getByRole('heading', { level: 3 })).toHaveCount(1) // no heading anywhere else

  // Spec §2.2: the ungrouped run comes first. The still-blank squat entry
  // must sit BEFORE "Warm-up" in the DOM — i.e. before the one heading on
  // the screen, with no heading of its own — not after it, where it would
  // read as one of Warm-up's members despite carrying no section at all.
  const items = page.getByTestId('routine-exercise-item')
  await expect(items).toHaveCount(2)
  await expect(items.first()).toContainText('Barbell High-Bar Squat')
  await expect(items.first().getByTestId('routine-exercise-section')).toHaveValue('')
  await expect(items.last()).toContainText('Barbell Bench Press')
  await expect(items.last().getByTestId('routine-exercise-section')).toHaveValue('Warm-up')
})

test('round 2: move-up stays disabled for a single-member section sitting just above the blank run', async ({ page }) => {
  // Reproduction of the review's route-2 finding: clearing two of "Knee
  // Prehab"'s three members leaves the third as a single-member section
  // regrouped to sit just above the (now larger) ungrouped run. The old
  // (blank-exempt) rule never blocked walking that lone member upward past
  // the blanks one swap at a time; it must be blocked on the very first step.
  await routineRow(page, 'Lower A').click()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(9)

  const terminal = page.getByTestId('routine-exercise-item').filter({ hasText: 'Terminal Knee Extension' })
  const clamshells = page.getByTestId('routine-exercise-item').filter({ hasText: 'Clamshells with Band' })
  await terminal.getByTestId('routine-exercise-section').fill('')
  await clamshells.getByTestId('routine-exercise-section').fill('')

  const screen = page.getByTestId('routine-edit-screen')
  await expect(screen.getByRole('heading', { level: 3, name: 'Knee Prehab', exact: true })).toHaveCount(1)

  const eccentricStepDown = page.getByTestId('routine-exercise-item').filter({ hasText: 'Eccentric Step-Down' })
  await expect(eccentricStepDown).toHaveCount(1)
  await expect(eccentricStepDown.getByTestId('move-up')).toBeDisabled()
})

test('round 3: a routine loaded with a stored order that violates the invariant renders honestly anyway', async ({ page }) => {
  // The three in-session guards (move, section-field edit, add-exercise)
  // only ever see data that passed through them. This proves the fourth
  // site — the load path itself — independently repairs data that never
  // went through any of them, seeded directly into IndexedDB above.
  await seedViolatingRoutine(page)
  await page.reload() // fresh Dexie queries pick up the raw write; useLiveQuery alone would not

  await page.getByTestId('tab-routines').click()
  await routineRow(page, 'Round 3 Violating Routine').click()
  await expect(page.getByTestId('routine-edit-screen')).toBeVisible()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(2)

  const screen = page.getByTestId('routine-edit-screen')
  await expect(screen.getByRole('heading', { level: 3, name: 'Warm-up', exact: true })).toHaveCount(1)
  await expect(screen.getByRole('heading', { level: 3 })).toHaveCount(1) // nowhere else

  // Repaired on load: the blank-section squat entry renders FIRST, ahead
  // of "Warm-up" and its heading — never underneath it with no heading of
  // its own, which is what the stored (unrepaired) order would produce.
  const items = page.getByTestId('routine-exercise-item')
  await expect(items.first()).toContainText('Barbell High-Bar Squat')
  await expect(items.first().getByTestId('routine-exercise-section')).toHaveValue('')
  await expect(items.last()).toContainText('Barbell Bench Press')
  await expect(items.last().getByTestId('routine-exercise-section')).toHaveValue('Warm-up')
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

test('a single tap on the delete trigger does not delete the routine', async ({ page }) => {
  await page.getByTestId('new-routine').click()
  await page.getByTestId('routine-name').fill('Single Tap Check')
  await page.getByTestId('save-routine').click()
  await expect(page.getByTestId('routine-item')).toHaveCount(7)

  await routineRow(page, 'Single Tap Check').click()
  await expect(page.getByTestId('routine-edit-screen')).toBeVisible()

  // Exactly one tap on the idle trigger — no confirm tap at all.
  await page.getByTestId('delete-routine').click()
  await expect(page.getByTestId('confirm-delete-routine')).toBeVisible()

  // The routine must still exist: leave the confirm screen via Cancel and
  // check the list, rather than trusting that "no immediate crash"
  // means "not deleted".
  await page.getByTestId('cancel-delete-routine').click()
  await page.getByTestId('cancel-routine-edit').click()
  await expect(page.getByTestId('routines-screen')).toBeVisible()
  await expect(page.getByTestId('routine-item')).toHaveCount(7)
  await expect(routineRow(page, 'Single Tap Check')).toHaveCount(1)
})

test('the delete confirmation uses a different label than the trigger that opened it', async ({ page }) => {
  await page.getByTestId('new-routine').click()
  await page.getByTestId('routine-name').fill('Label Check')
  await page.getByTestId('save-routine').click()
  await routineRow(page, 'Label Check').click()

  const trigger = page.getByTestId('delete-routine')
  await expect(trigger).toHaveText('Delete routine')
  await trigger.click()

  // A blind double-tap in the same spot must not read as two confirmations
  // of the same action — the confirm button says something else entirely.
  const confirm = page.getByTestId('confirm-delete-routine')
  await expect(confirm).toBeVisible()
  await expect(confirm).not.toHaveText('Delete routine')
})

test('a routine with no name cannot be saved', async ({ page }) => {
  await page.getByTestId('new-routine').click()
  await expect(page.getByTestId('save-routine')).toBeDisabled()
  await page.getByTestId('routine-name').fill('   ')
  await expect(page.getByTestId('save-routine')).toBeDisabled()
  await page.getByTestId('routine-name').fill('Real Name')
  await expect(page.getByTestId('save-routine')).toBeEnabled()
})

test('the routine edit screen has no horizontal scroll at 320px against Lower B — 11 slots, the longest names in the programme', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 720 })
  const fitsViewport = () =>
    page.evaluate(() => {
      const el = document.documentElement
      return el.scrollWidth <= el.clientWidth
    })

  // A fresh empty draft plus one short name ("Barbell Bench Press") is not
  // representative content — Lower B is the real seeded routine with the
  // most slots and the tightest row (11 items, long names, against the
  // move buttons' fixed ~138px width).
  await routineRow(page, 'Lower B').click()
  await expect(page.getByTestId('routine-edit-screen')).toBeVisible()
  await expect(page.getByTestId('routine-exercise-item')).toHaveCount(11)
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
