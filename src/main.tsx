import './styles/tokens.css'
import './styles/base.css'
import { createRoot } from 'react-dom/client'
import App from './App'
import { seedIfEmpty } from './db/seed'

// Seeded before first render (no StrictMode in this project, so no
// double-invoke) so a first-ever load never flashes the empty state while
// the programme is still being inserted. Not called from a component effect,
// which would race the initial render instead of preceding it.
seedIfEmpty().then(() => {
  createRoot(document.getElementById('root')!).render(<App />)
})
