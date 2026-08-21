// Manual check that the built PWA genuinely works with no network — the whole
// point of the service worker, and the one thing the Playwright suite cannot
// cover because it runs against the dev server where the SW is disabled.
//
//     npm run build && npm run preview     # in one shell
//     node scripts/verify-offline.mjs      # in another
//
// Loads the site, waits for the worker to activate and finish precaching, cuts
// the network, and reloads. A pass means a phone in a basement gym still opens
// the app; a fail means it shows a browser error page.
import { chromium } from '@playwright/test'
import { readFileSync } from 'node:fs'

// Read the base path out of the build rather than repeating it here. It has to
// match the GitHub Pages repository name, and a second hardcoded copy would
// drift the moment the repo is renamed — which is exactly how this check would
// start "failing" for a reason that has nothing to do with offline support.
const basePath = (() => {
  try {
    return JSON.parse(readFileSync('dist/manifest.webmanifest', 'utf8')).scope
  } catch {
    throw new Error('dist/manifest.webmanifest not found — run `npm run build` first')
  }
})()

const URL = process.env.PREVIEW_URL ?? `http://localhost:4173${basePath}`

const browser = await chromium.launch()
const context = await browser.newContext()
const page = await context.newPage()
let failed = false

try {
  await page.goto(URL, { waitUntil: 'load' })
  await page.getByTestId('tab-today').waitFor({ timeout: 15_000 })
  console.log('online load          ok')

  // `ready` resolves once a worker is active; the extra wait for the precache
  // cache to be populated matters because activation and precache completion
  // are not the same instant, and cutting the network in between would fail
  // for the wrong reason.
  await page.evaluate(() => navigator.serviceWorker.ready)
  await page.waitForFunction(
    async () => {
      const names = await caches.keys()
      const precache = names.find((n) => n.includes('precache'))
      if (!precache) return false
      return (await (await caches.open(precache)).keys()).length > 0
    },
    null,
    { timeout: 15_000 },
  )
  const cached = await page.evaluate(async () => {
    const names = await caches.keys()
    const out = {}
    for (const n of names) out[n] = (await (await caches.open(n)).keys()).length
    return out
  })
  console.log('service worker       ok', JSON.stringify(cached))

  await context.setOffline(true)
  await page.reload({ waitUntil: 'load' })
  await page.getByTestId('tab-today').waitFor({ timeout: 15_000 })
  // Prove the app is interactive offline, not just painted: switching tabs
  // renders a screen that reads from IndexedDB.
  await page.getByTestId('tab-routines').click()
  await page.getByTestId('routine-item').first().waitFor({ timeout: 15_000 })
  console.log('OFFLINE reload       ok — tabs and IndexedDB reads both work')
} catch (e) {
  failed = true
  console.error('FAILED:', e instanceof Error ? e.message.split('\n')[0] : e)
} finally {
  await browser.close()
}

process.exit(failed ? 1 : 0)
