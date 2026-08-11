// Import from 'vitest/config', NOT 'vite' — Vite's own defineConfig has no
// `test` key in its type, so the `vite` import fails to compile.
import { defineConfig } from 'vitest/config'
import react from '@vitejs/plugin-react'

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

export default defineConfig({
  plugins: [react()],
  test: {
    globals: true,
    environment: 'node',
    include: ['tests/**/*.test.ts'],
  },
})
