// Renders the PNG icon set from public/icons/icon.svg.
//
// Uses the Playwright chromium that is already a dev dependency for the e2e
// suite, rather than adding an image-encoding dependency (sharp) that would
// exist only for this one job. Run it by hand after editing the SVG:
//
//     node scripts/render-icons.mjs
//
// The PNGs are committed, so a normal build and the CI deploy never need a
// browser. iOS reads apple-touch-icon.png rather than the web manifest, so that
// file is not optional.
import { chromium } from '@playwright/test'
import { readFileSync, writeFileSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { dirname, join } from 'node:path'

const root = join(dirname(fileURLToPath(import.meta.url)), '..')
const iconDir = join(root, 'public', 'icons')

// Android masks the icon to a circle, so the maskable variant scales the
// barbell into the centre 80% safe zone or the mask crops the plates off.
// Derived in memory rather than kept as a second SVG on disk: public/ is
// served, so a build source sitting there would ship to the client and land in
// the service worker's precache manifest for nothing.
const maskable = (svg) =>
  svg.replace(
    '<g id="barbell">',
    '<g id="barbell" transform="translate(512 512) scale(0.66) translate(-512 -512)">',
  )

const TARGETS = [
  { size: 512, out: 'icon-512.png' },
  { size: 192, out: 'icon-192.png' },
  { size: 180, out: 'apple-touch-icon.png' },
  { size: 32, out: 'favicon-32.png' },
  { size: 512, out: 'icon-maskable-512.png', transform: maskable },
]

const source = readFileSync(join(iconDir, 'icon.svg'), 'utf8')

const browser = await chromium.launch()
try {
  for (const { size, out, transform } of TARGETS) {
    const markup = transform ? transform(source) : source
    // A silently-unapplied transform would emit a maskable icon that is really
    // the full-bleed art, and the cropping would only show up on a real phone.
    if (transform && markup === source) throw new Error(`transform for ${out} matched nothing`)

    const page = await browser.newPage({
      viewport: { width: size, height: size },
      deviceScaleFactor: 1,
    })
    // Inline the SVG and pin it to exactly the viewport box: margin:0 and a
    // sized <svg> mean the screenshot is the artwork with no stray edge pixel.
    await page.setContent(
      `<style>html,body{margin:0;padding:0;background:#0E1014}
       svg{display:block;width:${size}px;height:${size}px}</style>${markup}`,
      { waitUntil: 'load' },
    )
    writeFileSync(join(iconDir, out), await page.screenshot({ type: 'png' }))
    await page.close()
    console.log(`${out.padEnd(24)} ${size}x${size}${transform ? '  (maskable)' : ''}`)
  }
} finally {
  await browser.close()
}
