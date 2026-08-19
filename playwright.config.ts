import { defineConfig } from '@playwright/test'

export default defineConfig({
  testDir: './e2e',
  retries: process.env.CI ? 2 : 0,
  timeout: 20_000,
  expect: { timeout: 5_000 },
  // These carry the Vite base path ('/fitness-tracker/', the GitHub Pages
  // project-site path) because dev and production are configured identically.
  // Specs therefore navigate to './', not '/': resolved against a baseURL with
  // a path, '/' would escape the base and load the dev server root, which 404s.
  use: {
    baseURL: 'http://localhost:5173/fitness-tracker/',
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
  },
  webServer: {
    command: 'npm run dev',
    url: 'http://localhost:5173/fitness-tracker/',
    reuseExistingServer: !process.env.CI,
  },
})
