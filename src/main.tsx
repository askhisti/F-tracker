import './styles/tokens.css'
import './styles/base.css'
import { createRoot } from 'react-dom/client'
import App from './App'
import { seedIfEmpty } from './db/seed'

// Seeded before first render (no StrictMode in this project, so no
// double-invoke) so a first-ever load never flashes the empty state while
// the programme is still being inserted. Not called from a component effect,
// which would race the initial render instead of preceding it.
//
// Render must NOT depend on seeding succeeding: IndexedDB can reject or be
// unavailable entirely (iOS Safari private browsing, Firefox private mode,
// storage disabled, quota exhausted — the same class of failure documented
// at src/db/repo.ts:14-15), and index.html has no fallback markup in
// `#root`. Without the `.catch`/`.finally` split, a seed rejection meant
// `render()` never ran and the user saw a permanently blank white page with
// no indication why. Rendering unseeded is strictly better than rendering
// nothing, and seedIfEmpty()'s single transaction guarantees the database is
// never left half-seeded, so the next launch retries cleanly.
seedIfEmpty()
  .catch((e: unknown) => console.error('Programme seeding failed', e))
  .finally(() => {
    createRoot(document.getElementById('root')!).render(<App />)
  })
