# Design Contract — "Iron & Chalk"

**Date:** 2026-08-05
**Status:** Awaiting approval on the visual direction
**Binds:** every screen and component from here on. Parallel screen work builds against this file.

---

## 1. The subject, stated plainly

One lifter's training log. Used one-handed, mid-workout, in a dark gym, between sets — and occasionally on a desktop browser to review. Its single job: **record what you just lifted with near-zero friction, and show whether you are getting stronger.**

Everything below is derived from that, not from a general-purpose "app" look.

## 2. The one risk this design takes

**Colour means load. Nothing else in the interface is coloured.**

Competition plates are colour-coded to a real international standard that every serious lifter already reads without thinking:

| Plate | Colour |
|---|---|
| 25 kg | red |
| 20 kg | blue |
| 15 kg | yellow |
| 10 kg | green |
| 5 kg | white |

So every weight in this app is tinted by the heaviest plate its load requires. A 140 kg squat reads red. A 50 kg press reads blue. Bodyweight work reads grey. You learn to read intensity across a whole screen without reading a single digit.

The consequence, and the discipline: **buttons are not coloured. Tabs are not coloured. Charts are not coloured except by load.** The primary action is chalk-white on iron. There is no brand accent.

Why this is worth the risk: the current UI is one large red slab that communicates nothing — red because red was the accent, not because anything was heavy. Reserving colour for the only quantity that varies makes the interface informational rather than decorated, and it comes from the subject's own vernacular rather than a palette generator.

If it reads drab in practice, the fallback is to widen colour to muscle groups. I do not think it will.

A load tint applies only to a weight that could physically sit on a bar — a set's weight, a session's heaviest lift, a personal record. Never to an aggregate, a total, or a count, because the plate scale is meaningless on a sum. Total volume, session counts and similar derived figures render in plain `--text`, exactly like any other number that is not itself a load.

## 3. Tokens

Extends `src/styles/tokens.css`. **No component may introduce a colour outside this list.**

### Surfaces — cool iron, blue-shifted, never neutral black

```
--bg              #0E1014    page
--bg-raised       #16191F    cards, rows
--bg-sunken       #090A0D    inputs, the area outside the app column
--border          #22262E    hairlines
--border-strong   #333944    focus, active edges
```

### Type — chalk

```
--text            #F2F4F7    faintly cool white
--text-dim        #98A0AC    labels, units, secondary
--text-faint      #5C6472    metadata, disabled, empty states
```

### Load tiers — the only colour in the app

```
--load-25         #D42B3E    ≥25 kg per side
--load-20         #2C6FD1    ≥20
--load-15         #E5B833    ≥15
--load-10         #2FA95C    ≥10
--load-5          #E8EAEE    ≥5
--load-none       #5C6472    bodyweight / unloaded
```

### Semantic — reuses load colours so nothing new is introduced

```
--pr              var(--load-25)   a personal record is the heaviest thing there is
--success         var(--load-10)
--danger          var(--load-25)
```

### Action — monochrome, because an action is not a weight

```
--action-bg       #F2F4F7
--action-text     #0E1014
--action-quiet    transparent + var(--border-strong) hairline
```

### Light theme

Inverts surfaces and type; load colours darken ~12% for contrast on white. `color-scheme: dark light` is declared so scrollbars and number-input spinners follow the theme — currently they do not.

### Structure

```
--space-1..6      4 8 12 16 24 32      (unchanged)
--radius-s/m/l    8 12 18              (unchanged)
--radius-pill     999px                (new — buttons, chips)
--dur-fast        200ms                (existing)
--dur-slow        320ms                (new — screen transitions)
--spring          cubic-bezier(.34,1.4,.64,1)   (unchanged)
--col-max         480px                (new — the app column)
```

## 4. Layout — fixes the bug in the current build

There is no max-width anywhere today, which is why a full-width red slab fills a 1900 px browser. The app is a single centred column.

```
DESKTOP (≥ 640px)                          PHONE
┌────────────────────────────────────┐     ┌──────────────┐
│  --bg-sunken                       │     │ Today        │
│         ┌──────────────┐           │     │              │
│         │ Today        │           │     │  ▍ Push Day  │
│         │              │  hairline │     │  ▍ 140 kg    │
│         │  ▍ Push Day  │  ← edges  │     │              │
│         │  ▍ 140 kg    │           │     │  ▍ Legs A    │
│         │              │           │     │  ▍ 100 kg    │
│         │              │           │     │              │
│         ├──────────────┤           │     ├──────────────┤
│         │ ▢ ▤ ▦ ▩ ▣    │ tab bar   │     │ ▢ ▤ ▦ ▩ ▣    │
│         └──────────────┘           │     └──────────────┘
└────────────────────────────────────┘
        480px max, centred                  full width
```

A phone-shaped column centred on iron is honest — this *is* a phone app — and reads as deliberate rather than as an accident. Hairlines on both column edges at ≥640 px.

**One-handed geometry:** every primary action sits in the bottom third. The tab bar is pinned to the bottom and respects `env(safe-area-inset-bottom)`.

## 5. The signature: the load spine

A 3 px vertical rule down the left edge of every session, exercise and set row. Its colour is the `loadTier` of that row's heaviest set. Its opacity scales with the row's volume relative to the heaviest row visible.

One device, used identically on all six screens, always meaning the same thing: **how heavy, and how much.** Scanning a month of History, the hard weeks are visibly hot and dense; a deload week is cool and faint. That is information a lifter actually wants and no digit conveys at a glance.

It is a hairline, not decoration. Nothing else on a row is coloured.

## 6. Type treatment — the number is the hero

No webfont is purchased or self-hosted. `-apple-system` resolves to real SF Pro on your phone; Segoe UI on Windows; Inter as fallback. The personality comes from the *treatment*, which is a fixed pairing used everywhere a weight appears:

```
   140      kg
   ↑        ↑
   700 wt   --text-xs, --text-dim
   -0.03em tracking    +0.08em tracking
   tabular-nums        uppercase
```

Big tight numeral, small wide-tracked unit. `font-variant-numeric: tabular-nums` everywhere so digits never shift width as values change — already in `base.css` and load-bearing.

## 7. Navigation

Five tabs. **The active workout is not a tab** — it takes the full screen and hides the tab bar, because during a set you should not be able to navigate away by accident.

| Tab | Job |
|---|---|
| Today | What to train, and resume an unfinished session |
| Routines | Saved templates |
| History | Calendar and past sessions |
| Progress | Strength trend and muscle balance |
| Settings | Units, plates, rest defaults, sync |

Icons are hand-drawn inline SVG, 1.5 px stroke, monochrome, 24 px. No icon library. Active tab: full `--text` plus a 2 px chalk rule above it; inactive: `--text-faint`. The rule slides between tabs on `--spring`.

## 8. Motion — three moments only

1. Set completion: row settles on `--spring`, `--dur-fast`
2. Tab change: indicator slides, content cross-fades on `--dur-slow`
3. PR detected: the number scales 1.0 → 1.06 → 1.0 once

Nothing ambient, nothing scroll-triggered, nothing decorative. `prefers-reduced-motion` already neutralises all of it in `base.css`.

## 9. Copy rules

Sentence case. Active voice. An action keeps its name through the whole flow. Empty states are invitations, not apologies:

| Screen | Empty state |
|---|---|
| Today | "Nothing logged today." + Start workout |
| Routines | "No routines yet. Build one and it'll be ready to start next time." |
| History | "No sessions yet. Your first workout shows up here." |
| Progress | "Log a few sessions and your strength trend appears here." |

Units are always lowercase `kg`. Never "Submit" — the button says what happens.

## 10. Quality floor, not announced

- Responsive to 320 px
- Visible keyboard focus on every interactive element (`--border-strong`, 2 px)
- `prefers-reduced-motion` respected
- Every touch target ≥ 44 px
- Contrast: `--text` on `--bg` is ~15:1; `--text-dim` on `--bg` ~5.5:1

## 11. What this replaces

The current tokens use `#ff453a` — iOS system red — as a general accent, applied to the primary button regardless of meaning. That is the "near-black plus one bright accent" default, and it is why the current screen is a red slab. It goes.
