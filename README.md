# Fitness Tracker

A personal gym training log. Single user, local-first, installable to an iPhone
home screen and fully usable with no network.

**Live:** https://askhisti.github.io/fitness-tracker/

## Using it on a phone

Open the link in Safari, then **Share → Add to Home Screen**. It then launches
full-screen with no browser chrome, and works with no signal.

Adding it to the home screen is not just cosmetic: iOS weights its storage
decisions heavily toward installed sites, and an installed app is far less
likely to have its data evicted.

## Where the data lives

**On the device, in IndexedDB — nowhere else.** There is no account, no server
and no sync yet, so:

- Two devices do not see each other's workouts.
- Clearing Safari's website data for this site deletes the log.
- Settings → "Delete all data" is a deliberate, complete wipe.

Google Sheets sync is designed (`docs/superpowers/specs/2026-08-04-web-app-migration-design.md`)
but not built. Until it is, this repo holds no personal data and the deployed
site collects none.

## Working on it

```
npm install
npm run dev          # http://localhost:5173/fitness-tracker/
npm run dev -- --host   # open the printed LAN address on a phone
npm test             # 294 unit tests (vitest)
npm run test:e2e     # 82 browser flows (Playwright, chromium)
npm run build        # tsc --noEmit && vite build
```

Two things the normal loop does not cover:

```
npm run icons            # re-render public/icons/*.png after editing icon.svg
npm run preview          # then, in another shell:
npm run verify:offline   # proves the built PWA loads with the network cut
```

The dev server runs under the same `/fitness-tracker/` base path as production,
so a base-path bug cannot hide until after deploy. That is also why the
Playwright specs navigate to `./` rather than `/`.

## Deploying

Pushing to `main` triggers `.github/workflows/deploy.yml`, which runs the unit
suite and `tsc`, builds, and publishes to GitHub Pages. The e2e suite is
deliberately not in that path — it needs a browser download that roughly
triples the job time. Run it locally before merging.

`base` in `vite.config.ts` must match the repository name, or every hashed
asset 404s.

## Docs

Start at [`docs/superpowers/START-HERE.md`](docs/superpowers/START-HERE.md).

Real config values — the Google account and Sheet ID — belong in `.env.local`,
which is gitignored. This repository is public; keep them out of it.
