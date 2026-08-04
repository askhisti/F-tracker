// Import from 'vitest/config', NOT 'vite' — Vite's own defineConfig has no
// `test` key in its type, so the `vite` import fails to compile.
import { defineConfig } from 'vitest/config'
import react from '@vitejs/plugin-react'

export default defineConfig({
  plugins: [react()],
  test: {
    globals: true,
    environment: 'node',
    include: ['tests/**/*.test.ts'],
  },
})
