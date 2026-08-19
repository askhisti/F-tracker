// Import from 'vitest/config', NOT 'vite' — Vite's own defineConfig has no
// `test` key in its type, so the `vite` import fails to compile.
import { defineConfig } from 'vitest/config'
import react from '@vitejs/plugin-react'
import { VitePWA } from 'vite-plugin-pwa'

// Pin the test run's timezone. tests/cycle.test.ts asserts DST-crossing
// spans that are only meaningful in a timezone that actually observes DST
// on those dates — Europe/Berlin, where the user is. Without this pin, a
// UTC-based CI runner would make `new Date(y, m-1, d)` and
// `Date.UTC(y, m-1, d)` byte-identical, silently degrading those tests to a
// no-op that could never catch a regression to naive local time. This also
// makes the suite representative of where the app is actually used.
// tests/cycle.test.ts asserts the resolved timezone so a runner that
// somehow escapes this pin fails loudly instead of passing vacuously.
process.env.TZ = 'Europe/Berlin'

// The app is served from a GitHub Pages *project* site, so it lives under a
// path, not the domain root. This must match the repository name exactly or
// every hashed asset 404s. It is applied in dev too, so the dev server and
// the deployed site have the same shape and a base-path bug cannot hide
// until after deploy — which is why the Playwright baseURL carries it and the
// specs navigate to './' rather than '/'.
const BASE = '/fitness-tracker/'

export default defineConfig({
  base: BASE,
  plugins: [
    react(),
    VitePWA({
      // The app must survive a phone with no signal in a gym basement, so the
      // whole build is precached. It is ~400 kB with no external requests at
      // runtime, so precaching everything is both cheap and complete.
      registerType: 'autoUpdate',
      // No `includeAssets`: globPatterns below already matches every icon, so
      // listing them there too only duplicated entries. Four duplicates remain
      // (the webmanifest and its three icons) because the plugin precaches
      // those itself on top of the glob; workbox dedupes by URL at install, so
      // the cost is noise in a generated file. Narrowing the glob to remove
      // them would drop apple-touch-icon.png and favicon-32.png — which the
      // manifest does not reference — out of the offline cache for no gain.
      workbox: {
        globPatterns: ['**/*.{js,css,html,png,svg,webmanifest}'],
        // One HTML entry point (navigation is useState in App.tsx, there is no
        // router), so any navigation resolves to it.
        navigateFallback: `${BASE}index.html`,
        cleanupOutdatedCaches: true,
      },
      // Off in dev on purpose: a service worker caching in dev would make the
      // Playwright suite non-deterministic, since a spec's first load would
      // differ from every later one.
      devOptions: { enabled: false },
      manifest: {
        id: BASE,
        name: 'Fitness Tracker',
        // Shown under the home-screen icon, where iOS truncates past ~12
        // characters — 'Fitness Tracker' would clip mid-word.
        short_name: 'Fitness',
        description: 'Personal gym training log. Works offline; data stays on this device.',
        start_url: BASE,
        scope: BASE,
        display: 'standalone',
        orientation: 'portrait',
        background_color: '#0E1014',
        theme_color: '#0E1014',
        // Relative srcs resolve against the manifest's own URL, which already
        // sits at BASE — so these stay correct if the repo is ever renamed.
        icons: [
          { src: 'icons/icon-192.png', sizes: '192x192', type: 'image/png' },
          { src: 'icons/icon-512.png', sizes: '512x512', type: 'image/png' },
          // Separate maskable art: its barbell is scaled into the centre 80%
          // safe zone so Android's circular mask cannot crop the plates off.
          { src: 'icons/icon-maskable-512.png', sizes: '512x512', type: 'image/png', purpose: 'maskable' },
        ],
      },
    }),
  ],
  test: {
    globals: true,
    environment: 'node',
    include: ['tests/**/*.test.ts'],
  },
})
