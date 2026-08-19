# Fitness Tracker — Web App Migration Design

**Date:** 2026-08-04
**Status:** Awaiting user review
**Supersedes:** the SwiftUI iOS app as the active development target

---

## 1. Why we are doing this

The existing SwiftUI app is ~12,300 lines across 17 files and **has never been compiled**. The user develops on Windows and has no Mac, so every change to date has been a blind static edit; the final integration audit's verdict was *"I would click Build with confidence on a Mac"* — an informed guess, not a green build.

The blocker is therefore **not code complexity — it is the absence of a feedback loop.** Any plan that keeps the app in SwiftUI keeps that blocker.

A web app removes it entirely: it can be built, run, inspected and automatically tested on the user's own Windows machine, on every change.

### 1.1 What the user asked for

> "A perfect app which a regular gym goer would use. State of the art app with state of the art functionalities and classy and beautiful, working seamlessly and works like something designed by an Apple designer."

Plus three concrete requirements gathered during brainstorming:

1. Ship without a Mac.
2. Usable on phone (at the gym) and desktop browser.
3. Workout data readable and sliceable in Google Sheets.

Not required: multi-user sharing. This is a single-user app, which removes multi-tenant auth and cross-user write conflicts entirely.

---

## 2. Goals and non-goals

### Goals

- **G1.** One tap to log a set in the common case.
- **G2.** Fully functional with no network connection.
- **G3.** All data mirrored into a Google Sheet the user can pivot and chart freely.
- **G4.** Installs to the iPhone home screen and runs full-screen.
- **G5.** Visual and interaction quality that stands next to a first-party Apple app.
- **G6.** Every business rule covered by automated tests runnable on Windows.

### Non-goals

- **N1.** Multi-user accounts, social features, sharing.
- **N2.** Step counting / Apple Health integration. No web equivalent exists; dropped.
- **N3.** Exercise illustrations and demo videos. Explicitly dropped by the user ("they were shit anyway"). The 118 `.mp4` files and 125 Swift `GraphicsContext` illustrations are **not** to be ported or resurrected.
- **N4.** App Store distribution.
- **N5.** Deferred from the Swift app, not in this spec: injury-protection rules, cardio/wellness activity logging, muscle body-diagram heat map, radar chart, the daily recommendation engine.

---

## 3. Architecture

### 3.1 The three pieces

```
   iPhone (installed PWA)          Desktop browser
   ┌────────────────────┐          ┌────────────────────┐
   │  React app         │          │  React app         │
   │  ─────────────     │          │  ─────────────     │
   │  IndexedDB (Dexie) │          │  IndexedDB (Dexie) │
   │  = source of truth │          │  = source of truth │
   │  Service worker    │          │                    │
   └─────────┬──────────┘          └─────────┬──────────┘
             │                               │
             │   push changes / pull changes │
             └───────────────┬───────────────┘
                             ▼
              ┌──────────────────────────────┐
              │  Apps Script Web App         │
              │  (bound to the Sheet)        │
              │  doPost: upsert + return     │
              │  changes since <timestamp>   │
              └──────────────┬───────────────┘
                             ▼
              ┌──────────────────────────────┐
              │  Google Sheet                │
              │  <SHEET_ID>                  │
              │  (in .env.local, untracked)  │
              │  (<your-google-account>)     │
              └──────────────────────────────┘
```

**Local-first.** IndexedDB on each device is authoritative for that device. The UI reads and writes only local data, synchronously from the user's perspective. There is no request in the interaction path, which is what delivers both G1 and G2 — and why the app has no loading spinners anywhere.

**The Sheet is a mirror, not the database.** It is continuously updated and hand-editable, and edits flow back on the next pull. But nothing in the app blocks on it.

### 3.2 Stack

| Concern | Choice | Rationale |
|---|---|---|
| Build | Vite | Fast, zero-config, first-class PWA plugin |
| UI | React 19 + TypeScript | Types matter here — the set/PR/progression logic has real invariants worth enforcing at compile time |
| Local storage | Dexie (IndexedDB) | Mature, good TS types, `liveQuery` integrates cleanly with React so the UI reacts to writes without manual plumbing |
| Styling | CSS custom properties for tokens + CSS Modules per component | No UI library. A component library is the fastest route to looking templated, which directly contradicts G5. The existing prototype `design-system.css` seeds the token set. |
| Motion | `motion` (formerly Framer Motion) | Real spring physics for ~30 KB. Hand-rolled CSS easing will not hit the feel described in G5. |
| Charts | Hand-rolled SVG | Two chart types only (line, bars). A charting library is heavier than the code it replaces and looks generic. |
| Offline / install | `vite-plugin-pwa` (Workbox) | Service worker, precache manifest, install prompt |
| Tests | Vitest (logic) + Playwright (flows) | Both run on Windows. This is the point of the migration. |
| Hosting | Cloudflare Pages | Free, no credit card, instant global deploy, custom domain later if wanted |
| Sync backend | Apps Script Web App bound to the Sheet | Satisfies G3 with zero infrastructure |

---

## 4. Data model

Eight tables (§4.1–§4.8). Each becomes one tab in the Sheet. Every synced row carries three system columns: `id` (UUID v4), `updatedAt` (epoch milliseconds, UTC), `deleted` (boolean).

Soft deletes are deliberate: deleting a workout in the app marks the row deleted rather than removing it, so nothing ever silently disappears from the Sheet mid-analysis.

### 4.1 `exercises` — reference data

Ships inside the app bundle (instant, offline, never fetched). Also written to a read-only Sheet tab so the user's formulas can look up muscle groups.

| Field | Type | Notes |
|---|---|---|
| `id` | string | stable slug, e.g. `barbell-bench-press` |
| `name` | string | |
| `muscleGroup` | enum | chest, back, legs, shoulders, arms, core, fullBody |
| `primaryMuscles` | string[] | for the weekly-balance analytic |
| `secondaryMuscles` | string[] | |
| `equipment` | enum | barbell, dumbbell, machine, cable, bodyweight, kettlebell |
| `isUnilateral` | boolean | affects plate maths and volume counting |
| `defaultRestSeconds` | number | heavier compounds default higher |
| `defaultIncrement` | number | kg step for the progression nudge |

| `tracks` | enum | `repsWeight` \| `repsOnly` \| `time` \| `timeWeight` — see §4.1.1 |

**Source, verified field by field** against `WorkoutModels.swift`:

| Target field | Available in Swift? | Action |
|---|---|---|
| `name`, `muscleGroup` | Yes — `ExerciseDatabase.all` (line 291, entries 292–422). Verified **exactly 118 entries, 118 distinct names, 0 duplicates**. | Direct extract |
| `primaryMuscles`, `secondaryMuscles` | **Yes** — `ExerciseMuscleMap.map` (line 69) holds 149 per-name entries. Verified **all 118 catalog names are covered, 0 missing**, plus a `defaultActivation(for:)` per-group fallback. | Direct extract. This is the field that would have been most expensive to author by hand, and it is already done. |
| `tracks` | Partly — `ExerciseType` gives `weight` / `bodyweight` / `time` (62 / 29 / 27 of the 118). | Derive, then hand-check the 27 time-based rows for which are also weighted (§4.1.1) |
| `id` | **No** — the Swift `id` is a fresh `UUID()` per construction (line 274/280), not a stable identifier. | Slugify from `name` |
| `equipment` | **No** — `ExerciseType`'s three cases do not distinguish barbell / dumbbell / machine / cable / kettlebell. | Infer from name, hand-verify all 118 |
| `isUnilateral`, `defaultRestSeconds`, `defaultIncrement` | **No** — absent entirely. | Author by hand, 118 rows |

So this is **not** a mechanical transform: four of the ten fields must be authored or inferred and then reviewed. Budget it as a real data task with its own audit gate. Only the count (118), id uniqueness, and `muscleGroup` validity are mechanically verifiable — which is what §10's test row asserts.

`systemImage` is SF Symbols-only and has no web target. Dropped.

#### 4.1.1 Not every exercise is reps × weight

27 of the 118 are `type: .time` — planks, dead hangs, wall sits, hollow-body holds — and several of those are *weighted* carries (Farmer's Walk, Suitcase Carry, Overhead Hold, Batwing Hold, Bottoms-Up Kettlebell Walk). A further 29 are bodyweight, where weight is optional rather than meaningless.

A schema with only `weight` and `reps` cannot log roughly a quarter of the catalog. Hence the `tracks` field, which drives what the set row asks for:

| `tracks` | Set row captures | Example |
|---|---|---|
| `repsWeight` | reps + weight | Barbell Bench Press |
| `repsOnly` | reps, weight optional (for weighted pull-ups etc.) | Push-Up, Chin-Up |
| `time` | duration | Forearm Plank, Dead Hang |
| `timeWeight` | duration + weight | Farmer's Walk, Overhead Hold |

### 4.2 `customExercises`

Same shape as `exercises`, user-created, synced.

### 4.3 `routines`

`id`, `name`, `notes`, `sortOrder`, + system columns.

### 4.4 `routineExercises`

| Field | Notes |
|---|---|
| `routineId` | |
| `exerciseId` | resolves against `exercises` or `customExercises` |
| `sortOrder` | |
| `targetSets` | |
| `targetRepsLow` / `targetRepsHigh` | a range, e.g. 8–12; equal values mean a fixed target |
| `targetWeight` | nullable — usually derived from last session instead |
| `restSeconds` | nullable override of the exercise default |
| `supersetGroup` | nullable string; exercises sharing a value are supersetted |
| `notes` | |

### 4.5 `workouts`

| Field | Notes |
|---|---|
| `startedAt` / `endedAt` | endedAt null while active |
| `routineId` | nullable — empty workouts are allowed |
| `name` | defaults from the routine, editable |
| `notes` | |
| `status` | `active` \| `completed` \| `abandoned` |

At most one `active` workout at a time. This is what powers "resume an interrupted workout".

### 4.6 `sets`

The most important table. One row per set.

| Field | Notes |
|---|---|
| `workoutId`, `exerciseId` | |
| `exerciseOrder`, `setIndex` | position within the workout |
| `kind` | `warmup` \| `working` \| `dropset` \| `failure` — warm-ups excluded from volume and PR calculations |
| `weight`, `reps` | nullable — which of these is required depends on the exercise's `tracks` value (§4.1.1) |
| `durationSeconds` | nullable; required for `time` and `timeWeight` exercises |
| `rpe` | nullable, 6–10 in half steps. Opt-in (§5.3). |
| `completed`, `completedAt` | |
| `isPR` | boolean, denormalised for fast display; recomputed locally on write, never trusted from the Sheet |
| `prKinds` | comma-separated subset of `weight,e1rm,volume` (empty when `isPR` is false) |
| `supersetGroup` | nullable |
| `notes` | |

### 4.7 `bodyWeights`

`date`, `weightKg`, + system columns.

### 4.8 `settings`

Single row. `units` (kg/lb — display only, storage is always kg), `barWeightKg`, `availablePlates[]`, `defaultRestSeconds`, `rpeEnabled`, `theme`, `warmupScheme`, `deviceId`.

Plus two independent sync watermarks, both device-local and **never synced** (each device tracks its own): `lastPushedAt` — the `updatedAt` high-water mark of rows this device has successfully pushed; `lastPulledAt` — the `serverTime` of this device's last successful pull.

### 4.9 Derived, never stored

Personal records, estimated 1RM history, weekly volume, and consistency are **computed from `sets` at read time** and cached in memory. Storing them would create a second source of truth that could drift from the Sheet. `sets.isPR` is the one exception — a denormalised display convenience, always recomputed locally.

> **Change from the earlier conversation:** I described "seven tabs". It is eight — I had omitted `Settings`.

---

## 5. Behaviour

### 5.1 The logging loop (G1)

When an exercise is opened during a workout, the app looks up the most recent completed session containing that exercise and pre-fills each set row with that session's weight and reps. Each row also displays the previous values in muted type — the "last time" reference.

Logging a set is one tap on its checkmark. Editing a number is a direct tap on the number, opening a numeric stepper tuned to the exercise's increment.

On completion, in this order:
1. The set is written locally and the row animates to its completed state.
2. The rest timer starts automatically, using the routine override or the exercise default.
3. PR detection runs against that exercise's history; if the set is a record, the row shows a brief restrained PR treatment.
4. Vibration fires (Android only — see §8).

### 5.2 Rules engines

Each is a **pure function**, unit-tested, with no I/O. These are the parts most worth testing and the parts a "state of the art" claim actually rests on.

| Engine | Rule |
|---|---|
| **Estimated 1RM** | Epley: `weight × (1 + reps / 30)`. Applies only to `repsWeight` and loaded `repsOnly` sets — **undefined for time-based exercises**, which must render no 1RM rather than a nonsense number. Formula documented in the UI so the value is never mysterious. |
| **PR detection** | Dispatches on `tracks` (§4.1.1). For rep-based: heaviest weight ever, best estimated 1RM, best single-session volume. For `time` / `timeWeight`: **longest hold**, and longest hold at a given load. Warm-ups and uncompleted sets always excluded. |
| **Volume** | `weight × reps` for rep-based sets; `durationSeconds` (tracked separately, never summed into kilogram volume) for time-based. Mixing the two units into one "volume" figure is the bug to avoid. |
| **Progression nudge** | Requires a target rep range, so it applies only to exercises reached via a routine. For ad-hoc exercises in an empty workout there is no nudge at all — not a silent guess. Given a range: if every working set of the last session hit `targetRepsHigh`, suggest `lastWeight + increment`, rounded to what the user's plates can actually make; if any set fell below `targetRepsLow`, suggest repeating the same weight; otherwise hold. The reason is always shown. |
| **Plate maths** | Greedy decomposition of `(target − barWeight) / 2` against `availablePlates`. Returns exact solution or nearest achievable weight, and says which. |
| **Warm-up generation** | Default ramp 40 % × 5, 60 % × 3, 80 % × 1 of working weight, each rounded to an achievable plate loading. Scheme is configurable. |
| **Weekly balance** | Working sets per muscle group over a rolling 7 days, weighted 1.0 primary / 0.5 secondary. Surfaces the longest-neglected group. |

### 5.3 RPE

Off by default. When enabled in settings, each set row gains a single compact RPE control. It must never add a tap to the default path — that would violate G1, which outranks it.

### 5.4 Supersets

Exercises sharing a `supersetGroup` render as one visually joined block. Completing a set in a superset advances to the next exercise in the group rather than starting the rest timer; the timer starts only after the last exercise in the group.

---

## 6. Screens

| Screen | Contents |
|---|---|
| **Today** | Resume-active-workout banner if one exists; otherwise the suggested next routine and a start-empty-workout action. Compact week summary. |
| **Active Workout** | The core surface. Sticky header with elapsed time and rest countdown; exercise blocks with set rows; add-exercise; finish-workout with a summary sheet. |
| **Routines** | Routine list; routine editor with drag-to-reorder, superset grouping, target sets/reps; fuzzy exercise picker; custom-exercise form. |
| **History** | Month calendar with marked training days; session list below; session detail showing every set with PRs marked. |
| **Progress** | Per-lift estimated-1RM trend; weekly sets-per-muscle-group bars with the neglect callout; consistency over time. |
| **Settings** | Units, bar weight, available plates, default rest, RPE toggle, theme, sync status and manual sync trigger. |

Primary actions sit in the bottom third of the viewport on mobile, within thumb reach.

---

## 7. Sync protocol

### 7.1 Shape

A single Apps Script `doPost` endpoint. One round trip performs both directions:

```
POST  { token, deviceId, since, changes: { <table>: [rows…] } }
  →   { serverTime, changes: { <table>: [rows…] } }
```

- **Push:** all local rows with `updatedAt > lastPushedAt`.
- **Pull:** all Sheet rows with `updatedAt > since`.
- **Merge:** last-write-wins on `updatedAt`. Ties broken by lexicographic `deviceId` comparison, so both devices resolve identically without coordination.

### 7.2 When it runs

On app launch, on workout completion, and every five minutes while the app is foregrounded and online. Never in the interaction path. Failures leave the local queue intact and retry with exponential backoff; the UI shows sync state but is never blocked by it.

### 7.3 Server side

The Apps Script reads each tab into memory, indexes by `id`, upserts, and writes back in a single `setValues` call. Wrapped in `LockService.getScriptLock()` so two devices syncing simultaneously cannot interleave writes.

The script **creates all eight tabs with correct headers on first run.** The user must not create them manually — a mismatched header is a silent, hard-to-diagnose sync failure.

### 7.4 Two known Apps Script traps to design around

Both of these routinely cost a working session if discovered late:

1. **CORS preflight.** Apps Script exposes only `doGet`/`doPost` — there is no `doOptions`, and `ContentService.TextOutput` cannot set response headers. Any request that triggers a preflight therefore fails outright. The request must qualify as a CORS *simple request*: `Content-Type: text/plain` with the JSON in the body, parsed server-side from `e.postData.contents`. No custom headers, no `Authorization` header — which is why the shared secret travels in the body (§7.5).
2. **The 302 redirect.** Apps Script redirects to a one-time URL on `script.googleusercontent.com` and **converts the POST to a GET** in the process. `fetch` handles this transparently under its default `redirect: 'follow'`; do not set `redirect: 'manual'`, and do not attempt to POST to the redirect URL directly (it returns 405). Note the body is consumed and `doPost` has already executed at the first hop — the second hop only retrieves the computed response. This is a consequence of the same no-custom-headers rule as item 1, not an independent constraint.

### 7.5 Auth, honestly

The endpoint is deployed *Execute as: me / Who has access: Anyone*, guarded by a long random shared secret sent in the request body. The URL is unguessable and the secret is not in any public repository, but **it is a bearer token embedded in client code, not real authentication.** For a single user's own workout log this is proportionate. It is stated here so the trade-off is explicit rather than implied.

Separately: the Sheet itself should be set to **Restricted** sharing. The script accesses it as the owner, so link-sharing is unnecessary and only widens exposure.

---

## 8. Platform limits

| Limit | Impact |
|---|---|
| **iOS Safari has no native Vibration API** | Unsupported in all Safari versions to date. A polyfill exploiting the iOS 18+ haptic on `<input type="checkbox" switch>` can deliver a short buzz, but only from inside a click handler and within ~1 s of the tap. That happens to be exactly the set-completion case in §5.1, so haptics are **best-effort on iOS** — not guaranteed, and gone entirely below iOS 18. Android uses the real API. |
| **Background rest-timer alert** | **Not achievable with the backend in §7.** iOS has no locally scheduled notification: the Notification Triggers API is Chrome-only, and the service worker is terminated once the PWA is backgrounded, so a `setTimeout` in it will not survive. A background alert would require (a) home-screen install, (b) iOS 16.4+, (c) a permission request fired synchronously from a user gesture, **and (d) a push server holding the subscription and sending a VAPID-signed Web Push at the moment the timer expires.** Apps Script cannot do this — it only ever responds to client requests, and its time-based triggers are ~1-minute granularity against a rest interval measured in seconds. **Scoped decision: foreground audible + visual alert only** (see §8.1). |
| **No Apple Health** | Step count and health metrics unavailable. Dropped per N2. |
| **SF Pro** | Cannot be shipped, but `-apple-system` resolves to genuine SF Pro on Apple devices at no cost. Inter is the fallback elsewhere. |

---

### 8.1 Rest timer — what actually ships

Given the above, the rest timer is designed to work *without* notifications rather than depending on them:

- Large legible countdown in the sticky workout header, visible at a glance.
- Audible tone plus on-screen flash at zero, while the app is foregrounded.
- A `WakeLock` request during an active workout so the screen does not sleep mid-session (supported on Android/Chrome; on iOS the fallback is that the timer state is reconstructed from `completedAt` on resume, so a backgrounded timer shows the *correct* remaining time — or zero — the instant you return).
- Timer state derived from `completedAt` arithmetic, never from an in-memory tick, so backgrounding can never desynchronise it.

If a locked-phone alert later proves essential, it needs a small push service added — a genuine scope addition, not a tweak. Deliberately out of scope here.

## 9. Error handling

- **Storage write failure** (quota, private-mode restrictions): detected at startup with a probe write. If IndexedDB is unavailable the app says so plainly rather than silently losing sets.
- **Sync failure:** queue preserved, backoff retry, explicit state in Settings. Never a modal.
- **Malformed Sheet rows** (from hand-editing): rejected per-row with the reason logged and surfaced in Settings. One bad row must not abort a whole sync.
- **Clock skew between devices:** `serverTime` from the response is used to set `lastPulledAt` rather than local time, so a wrong device clock cannot cause permanent sync gaps.
- **Interrupted workout:** the `active` workout status makes recovery the default path rather than an error case.

---

## 10. Testing

| Layer | Tool | Coverage |
|---|---|---|
| Rules engines (§5.2) | Vitest | Every engine, including boundaries: zero plates available, unachievable target weight, bodyweight exercises, unilateral volume, empty history |
| Sync merge | Vitest | Concurrent edits, tie-breaking, soft-delete propagation, malformed rows, clock skew |
| Data extraction | Vitest | Exercise catalog is exactly 118 entries, 118 distinct names, no duplicate slugs, every `muscleGroup` valid, every row has non-empty `primaryMuscles`, every row has a valid `tracks` value |
| Time-based exercises | Vitest | A `time` set logs and displays with no reps/weight; a `timeWeight` set captures both; estimated 1RM returns nothing rather than a number; duration is never summed into kg volume |
| Logging loop | Playwright | Start workout → pre-fill → one-tap set → timer starts → PR fires → finish → reload → data persists |
| Offline | Playwright | Log a full workout with the network disabled, then restore and confirm sync |

All of it runs on Windows. This is the capability the Swift app never had.

---

## 11. Disposition of the Swift project

**Keep it. Do not delete.** Move the Swift sources, `.xcodeproj` and test targets into `legacy-ios/` and leave them untouched. Reasons: `WorkoutModels.swift` is the source for the exercise catalog extraction and encodes real domain modelling worth consulting; and if the user ever gets Mac access, the option is preserved. The existing `docs/superpowers/` history stays where it is.

The 118 `.mp4` files and the `Illustrations/` directory are **not** carried forward (N3).

---

## 12. Open decisions

None blocking. Two things deliberately settled by me rather than asked, flagged here for objection:

1. **RPE is included as opt-in.** The user gave no preference. Enabling it later cannot retroactively create history, so building the column in now is the cheap option.
2. **Units stored in kg always, displayed per preference.** Avoids an entire class of rounding and conversion bugs.
3. **Rest timer is foreground-only (§8.1).** A locked-phone alert is technically impossible with an Apps Script backend and would require adding a push service. Flagged for objection — this is the one place the web version is meaningfully worse than the native app would have been.

---

## 13. Repository note

This directory is **not** a git repository (`git init` has never been run here). The brainstorming workflow would normally commit this spec. Recommendation: initialise git before implementation begins, so the web app is built under version control from the first commit — a plain safety net the Swift work never had.
