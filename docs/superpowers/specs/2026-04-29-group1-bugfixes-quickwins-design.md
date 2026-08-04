# Group 1 — Bug Fixes & Quick Wins Design Spec
**Date:** 2026-04-29  
**Scope:** 7 targeted changes across existing files only — no new tabs, no new navigation  
**Files touched:** `AppServices.swift`, `WorkoutModels.swift`, `MainApp.swift`

---

## 1. Fix ExerciseProgressData ID Jitter

**Problem:** `exerciseProgressions()` calls `UUID()` for each `ExerciseProgressData` on every call. SwiftUI uses `id` for view identity — new UUIDs every render = unnecessary animations and list jitter.

**Fix:** Change `id` type from `UUID` to `String`, set to the exercise name (unique per progression entry).

```swift
// AppServices.swift — ExerciseProgressData
struct ExerciseProgressData: Identifiable {
    let id: String   // was: let id: UUID
    let name: String
    ...
}

// In exerciseProgressions():
return ExerciseProgressData(id: name, name: name, muscleGroup: muscleGroup, dataPoints: points)
// was: ExerciseProgressData(id: UUID(), name: name, ...)
```

---

## 2. Eliminate Double Engine Construction in TodayView

**Problem:** `TodayView` has `var engine`, `var recommendedTemplate`, `var swapCandidates`, and `var isProtectionActive` — each is a computed property that triggers independently. `engine` is rebuilt on every access; `recommendation(for:)` runs O(n) session iteration each time.

**Fix:** Combine into a single computed property that builds the engine once and returns all derived values:

```swift
private var todayRecommendation: (template: WorkoutTemplate, swaps: [WorkoutTemplate], protectionActive: Bool) {
    let eng = WorkoutRecommendationEngine(
        plan: planStore.plan,
        sessions: workoutStore.sessions,
        activities: activityStore.activities,
        protectLowerBody: protectionStore.isEnabled,
        protectionRules: protectionStore.rules,
        isDynamicPlan: isDynamicPlan,
        cycleStartDate: Date(timeIntervalSince1970: cycleStartDateInterval)
    )
    let base = planStore.plan.template(for: Date(), cycleStartDate: Date(timeIntervalSince1970: cycleStartDateInterval))
    let rec: WorkoutTemplate
    if let id = manualOverrideTemplateId, let manual = planStore.plan.templates.first(where: { $0.id == id }) {
        rec = manual
    } else {
        rec = eng.recommendation(for: Date())
    }
    let swaps = eng.swapCandidates(for: Date(), current: rec)
    let protectionActive = base.focus == .lower && rec.focus == .upper
    return (rec, swaps, protectionActive)
}
```

Remove the separate `engine`, `recommendedTemplate`, `swapCandidates`, `isProtectionActive` computed properties. Update all call sites in `TodayView.body` to use `todayRecommendation`.

---

## 3. Truncate Activity Summary

**Problem:** `ActivityLog.summary` joins ALL non-empty fields — e.g. "Distance: 15km, Duration: 180min, Elevation Gain: 1200m, Intensity: hard" — which overflows row subtitles.

**Fix:** Per-type priority list; show at most 2 fields, formatted concisely:

```swift
// WorkoutModels.swift — ActivityLog.summary
var summary: String {
    let priority: [ActivityField]
    switch type {
    case .hike:      priority = [.distance, .elevationGain, .duration]
    case .cycling:   priority = [.distance, .duration, .elevationGain]
    case .bouldering:priority = [.gradeRange, .duration, .attempts]
    case .swimming:  priority = [.distance, .duration, .swimStyle]
    case .spinning:  priority = [.duration, .averageHeartRate, .intensity]
    case .yoga:      priority = [.yogaStyle, .duration, .intensity]
    case .sauna:     priority = [.duration, .temperature]
    case .massage:   priority = [.massageType, .duration]
    }
    return priority
        .compactMap { field -> String? in
            guard let v = values[field], !v.isEmpty else { return nil }
            let u = field.unit
            return u.isEmpty ? v : "\(v) \(u)"
        }
        .prefix(2)
        .joined(separator: " · ")
}
```

Add a `unit` computed property to `ActivityField`:
```swift
var unit: String {
    switch self {
    case .distance: return "km"
    case .duration: return "min"
    case .elevationGain: return "m"
    case .averageSpeed: return "km/h"
    case .averageHeartRate: return "bpm"
    case .calories: return "kcal"
    case .temperature: return "°C"
    default: return ""  // label fields (gradeRange, swimStyle, etc.) need no unit suffix
    }
}
```

For label fields (yogaStyle, swimStyle, gradeRange, massageType, intensity) the value already contains the content — show the value directly without a unit suffix.

---

## 4. Last Session Summary in WorkoutLoggingView Exercise Rows

**Problem:** The sublabel for each exercise in `WorkoutLoggingView` shows `"\(logVal.completedSetLogs.count) sets"`, which is 0 for all exercises at the start of a session. This provides no useful information.

**Fix:** Store previous weights alongside logs in `WorkoutLoggingView`. Show a meaningful sublabel:

```swift
// In WorkoutLoggingView, store previous set counts and weights per exercise ID
@State private var previousSummaries: [UUID: String]   // exerciseLog.id → summary string

// In init, after building logs:
var prevSummaries = [UUID: String]()
for (log, ex) in zip(logs, template.exercises) {
    let prev = previousWeights(for: ex, in: sessions)
    if prev.isEmpty {
        prevSummaries[log.id] = "Target: \(ex.targetSets) × \(ex.targetReps)"
    } else {
        let weightStr = prev.first ?? ""
        prevSummaries[log.id] = "Last: \(prev.count) × \(weightStr.isEmpty ? ex.targetReps : weightStr + " \(weightUnit)")"
    }
}
_previousSummaries = State(initialValue: prevSummaries)
```

Weight unit is omitted from the summary string to avoid needing `@AppStorage` in `init`. The sublabel is a hint, not a data record — the full detail (with unit) is in `ExerciseDetailLogView`.

Update the `IOSRow` sublabel:
```swift
sublabel: logVal.completed
    ? "\(logVal.completedSetLogs.count) sets done"
    : (previousSummaries[logVal.id] ?? "")
```

Summary string format: `"Last: 3 × 80"` (no unit) or `"Target: 3 × 8"`.

---

## 5. Exercise Notes Visible During Logging

**Problem:** `ExerciseTemplate.notes` contains valuable coaching cues ("3-second negative", "VMO isolation") only visible in the plan editor, not during a workout.

**Fix:** In `ExerciseDetailLogView`'s sticky header, add the notes below the target line:

```swift
// After the target text in the sticky header:
if let notes = template?.notes, !notes.isEmpty {
    Text(notes)
        .font(.caption)
        .foregroundStyle(FitnessUI.iosOrange)
        .padding(.top, 2)
}
```

Shown in orange to signal it's a coaching cue, not data. No toggle needed — notes are short by design.

---

## 6. Daily Actions Card on Today Tab

**Problem:** Every `WorkoutTemplate` has `dailyActions` (stretches, mobility, evening walk) that are never shown to the user. Rest days have additional actions. This is discarded value.

**Fix:** Add `DailyActionsCard` to `TodayView`, below `UpNextCard`. Collapsed by default, expandable with a single tap. Only shown when `dailyActions` is non-empty.

```swift
struct DailyActionsCard: View {
    let actions: [DailyAction]
    @State private var expanded = false

    var body: some View {
        IOSCard {
            Button(action: { withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { expanded.toggle() } }) {
                HStack {
                    IconBadge(systemName: "checkmark.circle", tint: FitnessUI.iosPurple)
                    Text("Daily Actions")
                        .font(.system(size: 17))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text("\(actions.count)")
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if expanded {
                Divider().padding(.leading, 56)
                ForEach(actions) { action in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(action.title)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.primary)
                        Text(action.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    if action.id != actions.last?.id { Divider().padding(.leading, 16) }
                }
            }
        }
    }
}
```

In `TodayView.body`, after `UpNextCard`:
```swift
let actions = todayRecommendation.template.dailyActions
if !actions.isEmpty {
    DailyActionsCard(actions: actions)
}
```

---

## 7. Show `estimatedMinutes` in UpNextCard and WorkoutLoggingView

**Problem:** `WorkoutTemplate.estimatedMinutes` exists in the model but is never displayed. Users can't tell how long a workout will take.

**Fix — UpNextCard subtitle:**
Change from `"\(template.focus == .lower ? "Lower" : "Upper") Body"` to:
```swift
let focusLabel = template.focus == .lower ? "Lower" : "Upper"
let durationLabel = template.estimatedMinutes.map { " · ~\($0) min" } ?? ""
Text("\(focusLabel) Body\(durationLabel)")
```

**Fix — WorkoutLoggingView nav bar:**
Replace `.navigationTitle(template.title)` + `.navigationBarTitleDisplayMode(.inline)` with a custom principal toolbar item:
```swift
.toolbar {
    ToolbarItem(placement: .principal) {
        VStack(spacing: 1) {
            Text(template.title)
                .font(.headline)
                .foregroundStyle(.primary)
            if let mins = template.estimatedMinutes {
                Text("~\(mins) min")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
```
Remove the separate `.navigationTitle` and `.navigationBarTitleDisplayMode` modifiers.

---

## Files Changed
| File | Changes |
|---|---|
| `AppServices.swift` | `ExerciseProgressData.id: String`, `exerciseProgressions()` id fix |
| `WorkoutModels.swift` | `ActivityLog.summary` priority truncation, `ActivityField.unit` property |
| `MainApp.swift` | `TodayView.todayRecommendation`, `DailyActionsCard`, `WorkoutLoggingView` sublabel + init + nav, `UpNextCard` duration, `ExerciseDetailLogView` notes |

## Success Criteria
1. Progress list no longer re-animates when Today tab re-renders
2. Activity rows show max 2 fields (e.g. "15 km · 1200 m" for a hike)
3. Exercise rows in WorkoutLoggingView show "Last: 3 × 80 kg" or "Target: 3 × 8"
4. Exercise coaching notes appear in orange below the target in ExerciseDetailLogView
5. Daily actions card appears on Today tab, collapsed, expandable
6. UpNextCard shows "Lower Body · ~55 min"
7. WorkoutLoggingView nav bar shows "~55 min" subtitle
