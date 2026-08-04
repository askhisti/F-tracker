# Premium Design + Precise Muscle Diagrams — Spec
**Date:** 2026-04-29

## Summary
Full visual overhaul of the app. Hevy structure × Apple Health color/animation. Precise per-exercise muscle diagrams showing individual named muscles (front + back view simultaneously, primary bright, secondary dim).

## 1. Design System
- Background: `Color(.systemBackground)` (white/black)
- Card: `Color(.secondarySystemBackground)` with adaptive depth (light: shadow black 6% radius 16 y6; dark: white 7% 1pt border)
- IconBadge: gradient fill topLeading→bottomTrailing, 32×32, radius 9
- PageHeader title: size 38, weight .black, tracking -2
- SectionHeader: 13pt bold, tracking 0.8, uppercase, .secondary

## 2. Step Ring
100×100, stroke 12pt, animates 0→progress on appear with spring(response:0.9, dampingFraction:0.7). Percentage label inside.

## 3. Muscle Diagrams
`BodyDiagramView`: front + back side by side, drawn with Canvas.
25 individual named muscles. Primary = accentColor full, Secondary = accentColor 40%, Inactive = secondary 15%.
Large (200×120pt in ExerciseDetailLogView header), Small (130×78pt in exercise list rows).
`ExerciseMuscleMap` in WorkoutModels.swift maps all 100+ exercise names to precise MuscleActivation data.

## 4. Exercise Rows
3pt left accent bar (muscle group color) when completed. Green 6% background tint on completed row. Set number = filled circle badge.

## 5. Animations + Haptics
Cards: opacity+offset appear. Step ring: spring from 0. PR badge: scale pop + success haptic. Set done: medium impact haptic.

## Files
- `WorkoutModels.swift`: Muscle enum, MuscleActivation, ExerciseMuscleMap
- `MainApp.swift`: All UI changes, BodyDiagramView, design system updates
