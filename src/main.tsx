import './styles/tokens.css'
import './styles/base.css'
import { createRoot } from 'react-dom/client'
import App from './App'
import { seedIfEmpty } from './db/seed'

// Ask the browser to treat this origin's storage as persistent, so IndexedDB is
// not silently evicted under storage pressure. This is the only copy of the
// training log until Sheets sync exists, so eviction means losing it.
//
// Best-effort by design, and never awaited: Safari does not implement
// `persist()` at all (it grants persistence on its own heuristics, weighted
// heavily toward sites installed to the home screen), and Chrome can reject the
// request outright. A denial is not an error worth surfacing — there is nothing
// the user could do about it — but it is worth logging, because "where did my
// data go" is otherwise unanswerable.
if (navigator.storage?.persist) {
  navigator.storage
    .persist()
    .then((granted) => {
      if (!granted) console.warn('Storage persistence denied — IndexedDB may be evicted')
    })
    .catch((e: unknown) => console.warn('Storage persistence request failed', e))
}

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
