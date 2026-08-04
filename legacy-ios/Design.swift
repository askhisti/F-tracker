//
//  Design.swift
//  Fitness tracker
//
//  Single source of truth for all front-end design code: tokens, view
//  primitives, the exercise-illustration framework, the exercise media
//  catalog, and the screen-embedded visual components. Edit this file
//  to change the app's look and feel — every visual decision lives here.
//
//  Out of scope (intentionally): the app's data layer (WorkoutModels.swift,
//  WorkoutPlan.swift), the persistence + recommendation services in
//  AppServices.swift, and the screen scaffolds in Views/ (which compose
//  these components and wire them to stores). Video MP4 binaries stay in
//  Resources/ExerciseVideos/ and are referenced by the media catalog
//  section below.
//

import SwiftUI
import UIKit
import AVFoundation
import AVKit
import Charts
import HealthKit


// ════════════════════════════════════════════════════════════════════════
// MARK: - 1. DESIGN TOKENS
//
// Colors, typography, spacing, radii, motion, gradients. Editing these
// values cascades visually through every component below.
// ════════════════════════════════════════════════════════════════════════

//
//  DesignTokens.swift
//  Fitness tracker
//
//  Single source of truth for the design system. Colors, spacing, radii,
//  typography, shadows, and motion. No view should hardcode these values.
//
//  Light + dark mode are first-class. Every color is defined as a dynamic
//  pair via the Color(light:dark:) initializer. Raw hex values must not
//  appear outside this file.
//
//  Reference: docs/superpowers/specs/2026-05-01-ui-overhaul-design.md §2


// MARK: - Dynamic color helper

extension Color {
    /// Returns a SwiftUI Color that automatically switches between two
    /// hex values depending on the current trait collection's interface style.
    init(light: UInt32, dark: UInt32) {
        self = Color(uiColor: UIColor { trait in
            let hex = trait.userInterfaceStyle == .dark ? dark : light
            let r = CGFloat((hex >> 16) & 0xFF) / 255.0
            let g = CGFloat((hex >> 8) & 0xFF) / 255.0
            let b = CGFloat(hex & 0xFF) / 255.0
            return UIColor(red: r, green: g, blue: b, alpha: 1.0)
        })
    }

    /// Returns a darker variant of this color in HSB space, dropping the
    /// brightness component by `amount` (clamped to 0…1).
    func darker(_ amount: CGFloat = 0.2) -> Color {
        let ui = UIColor(self)
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard ui.getHue(&h, saturation: &s, brightness: &b, alpha: &a) else { return self }
        let newB = max(0, min(1, b - amount))
        return Color(uiColor: UIColor(hue: h, saturation: s, brightness: newB, alpha: a))
    }
}

// MARK: - Design tokens

enum DesignTokens {

    // MARK: Brand palette
    //
    // Refined to more refined cobalt + signal-orange. Light hues are slightly
    // less saturated than iOS system blue so they recede behind content;
    // dark-mode counterparts are a touch lighter to maintain contrast on
    // the dark elevated surface.
    enum Brand {
        static let blue50     = Color(light: 0xEEF3FF, dark: 0x172238)
        static let blue500    = Color(light: 0x2A6FF0, dark: 0x5C95FF)
        static let blue700    = Color(light: 0x0E3FAA, dark: 0x2A6FF0)
        static let orange500  = Color(light: 0xF26A1F, dark: 0xFF8A3D)
        static let orange700  = Color(light: 0xB14200, dark: 0xDB5A0E)
    }

    // MARK: Muscle palette
    //
    // Tuned for a calmer, more editorial feel: chest reads as cobalt rather
    // than pure blue; arms green is leaf-toned rather than emerald;
    // back orange is amber rather than tangerine. Saturation lives in the
    // 70–80% range across the wheel so no single muscle screams louder than
    // the others when stacked in the body diagram.
    enum Muscle {
        static let chest      = Color(light: 0x2A6FF0, dark: 0x5C95FF)
        static let back       = Color(light: 0xD97A0A, dark: 0xF59B33)
        static let legs       = Color(light: 0xCE2748, dark: 0xF54E6E)
        static let shoulders  = Color(light: 0x9B3CD8, dark: 0xC177EE)
        static let arms       = Color(light: 0x199A50, dark: 0x33C26B)
        static let core       = Color(light: 0xCFA200, dark: 0xF5C631)
        static let fullBody   = Color(light: 0x5B6573, dark: 0x9098A4)
    }

    // MARK: Activity palette
    enum Activity {
        static let hike       = Color(light: 0xD97A0A, dark: 0xF59B33)
        static let cycling    = Color(light: 0x199A50, dark: 0x33C26B)
        static let bouldering = Color(light: 0xCE2748, dark: 0xF54E6E)
        static let swimming   = Color(light: 0x2A6FF0, dark: 0x5C95FF)
        static let yoga       = Color(light: 0x9B3CD8, dark: 0xC177EE)
        static let spinning   = Color(light: 0xCFA200, dark: 0xF5C631)
        static let sauna      = Color(light: 0xCE2748, dark: 0xF54E6E)
        static let massage    = Color(light: 0x2A6FF0, dark: 0x5C95FF)
    }

    // MARK: Status palette (renamed from `State` to avoid SwiftUI shadowing)
    enum Status {
        static let success    = Color(light: 0x199A50, dark: 0x2EBC68)
        static let warning    = Color(light: 0xCFA200, dark: 0xF5C631)
        static let danger     = Color(light: 0xCE2748, dark: 0xF54E6E)
        /// Gold — used only for personal records and streaks. Never decorative.
        static let pr         = Color(light: 0xE8A100, dark: 0xFFC52E)
    }

    // MARK: Surfaces (semantic)
    //
    // Background is a warm-cool off-white (slightly bluer than paper) at
    // rest, with a near-black surface in dark mode that picks up a hint of
    // blue so neutrals don't feel dead. Card sits one step up from
    // background; elevated sits one step above card (sheets, popovers).
    enum Surface {
        static let background = Color(light: 0xF2F4F8, dark: 0x121317)
        static let card       = Color(light: 0xFFFFFF, dark: 0x1E1F24)
        static let elevated   = Color(light: 0xFFFFFF, dark: 0x2A2C32)
        static let divider    = Color(light: 0xE5E7EC, dark: 0x32343A)
        /// A barely-tinted fill used for chip backgrounds and inert
        /// surfaces nested inside cards. Quieter than `card` against
        /// `background`, more substantial than transparent.
        static let muted      = Color(light: 0xF6F7FA, dark: 0x26282E)
    }

    // MARK: Spacing
    //
    // 4-pt rhythmic scale. We deliberately avoid a 24 step — Apple-grade
    // layouts almost always pick either 20 (dense) or 28 (breathing) and
    // the in-between value muddies the rhythm.
    enum Spacing {
        static let xs: CGFloat   = 4
        static let s: CGFloat    = 8
        static let m: CGFloat    = 12
        static let l: CGFloat    = 16
        static let xl: CGFloat   = 20
        static let xxl: CGFloat  = 28
        static let xxxl: CGFloat = 40
        static let xxxxl: CGFloat = 56
    }

    // MARK: Radii
    enum Radius {
        /// Tiny chips (PR pills, trend pills, dense indicators).
        static let xs: CGFloat      = 6
        static let s: CGFloat       = 8
        static let m: CGFloat       = 14
        static let l: CGFloat       = 18
        static let xl: CGFloat      = 22
        /// Default badge radius for the medium icon size. Other sizes scale per
        /// `ExerciseIcon.Size.badgeRadius`.
        static let badge: CGFloat   = 14
        /// Avatar / profile-header circle radius (rounded square).
        static let avatar: CGFloat  = 18
        /// Hero tile (large picker / activity-type cards).
        static let hero: CGFloat    = 26
    }

    // MARK: Stroke widths (for separators / borders)
    enum Stroke {
        static let hairline: CGFloat = 0.5
        static let normal: CGFloat   = 1.0
        static let thick: CGFloat    = 2.0
    }

    // MARK: Animation
    //
    // Three carefully tuned curves cover everything in the app:
    //  • snap — UI reactions to a tap (rows lighting up, chips selecting).
    //          Springy enough to feel alive, damped enough not to wobble.
    //  • smooth — content swaps and cross-fades. No spring; no overshoot.
    //  • celebrate — moments that should feel earned (PR, streak, ring close).
    //          Looser damping so the user catches the bounce.
    enum Motion {
        static let snap      = Animation.spring(response: 0.34, dampingFraction: 0.82)
        static let smooth    = Animation.easeInOut(duration: 0.24)
        static let celebrate = Animation.spring(response: 0.48, dampingFraction: 0.58)
    }
}

// MARK: - Typography
//
// SwiftUI Font wrappers. Naming mirrors the spec §2.3 table.
//
// Notes on the choices: display weights step down from `.bold` rather
// than `.heavy` (heavy reads aggressive at retina densities), titles use
// `.semibold` to match Apple's large-title rhythm, and metric numerals
// use the rounded design so big numbers feel approachable rather than
// industrial. All sizes are pre-Dynamic-Type bases; SwiftUI scales them.

extension Font {

    static let displayLarge   = Font.system(size: 34, weight: .bold,     design: .default)
    static let displayMedium  = Font.system(size: 28, weight: .bold,     design: .default)
    static let titleLarge     = Font.system(size: 22, weight: .semibold, design: .default)
    static let titleMedium    = Font.system(size: 17, weight: .semibold, design: .default)
    static let bodyMain       = Font.system(size: 17, weight: .regular,  design: .default)
    static let calloutMain    = Font.system(size: 16, weight: .regular,  design: .default)
    static let subhead        = Font.system(size: 15, weight: .regular,  design: .default)
    static let footnoteMain   = Font.system(size: 13, weight: .regular,  design: .default)
    static let captionMain    = Font.system(size: 12, weight: .regular,  design: .default)

    /// Rounded numerals for stats (steps, weight, set counts).
    /// `.bold` on rounded reads softer than semibold on default — we want
    /// the metric to feel friendly, not technical.
    static let metricLarge    = Font.system(size: 44, weight: .bold,     design: .rounded)
    static let metricMedium   = Font.system(size: 28, weight: .semibold, design: .rounded)
    static let metricSmall    = Font.system(size: 20, weight: .semibold, design: .rounded)

    /// Section eyebrow label — uppercase + tracking applied at view level
    /// via `sectionLabelStyle()`. Footnote-sized so it sits quietly above
    /// the cards it labels.
    static let sectionLabel   = Font.system(size: 13, weight: .semibold, design: .default)
}

// MARK: - Typography style modifiers
//
// The display fonts pair font-size with negative tracking; rather than ask
// every caller to remember the tracking number, expose `*Style()` modifiers.
// Tracking values follow the SF Pro display-size optical compensation
// table — negative at large sizes, neutral at body, slightly positive at
// caption — so type feels evenly-spaced regardless of size.

extension View {
    /// Hero page title — 34pt bold, -0.5 tracking, -2 line-spacing tightening.
    func displayLargeStyle() -> some View {
        self.font(.displayLarge)
            .tracking(-0.5)
            .lineSpacing(-2)
    }

    /// Section hero — 28pt bold, -0.4 tracking.
    func displayMediumStyle() -> some View {
        self.font(.displayMedium)
            .tracking(-0.4)
    }

    /// Standard section label styling: uppercase, tracking 0.6, secondary color.
    func sectionLabelStyle() -> some View {
        self.font(.sectionLabel)
            .tracking(0.5)
            .textCase(.uppercase)
            .foregroundStyle(.secondary)
    }

    /// Eyebrow label that sits above titles inside cards — same tracking
    /// as `sectionLabelStyle` but smaller and uses tertiary color so it
    /// recedes when the card has an illustration competing for the eye.
    func eyebrowStyle(tint: Color = .secondary) -> some View {
        self.font(.system(size: 11, weight: .semibold, design: .default))
            .tracking(0.8)
            .textCase(.uppercase)
            .foregroundStyle(tint)
    }
}

// MARK: - Gradient helpers
//
// Canonical "energy" gradient for tinted surfaces (illustration badges,
// primary CTAs, progress fills). Direction is fixed by spec §2.2.

extension LinearGradient {
    /// Top-leading → bottom-trailing energy gradient using a base color.
    /// The lower stop is a darkened version of the base (HSB-darkened by 0.2).
    static func energy(_ base: Color) -> LinearGradient {
        LinearGradient(
            stops: [
                .init(color: base,             location: 0.0),
                .init(color: base.darker(0.2), location: 1.0),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Top → bottom area-fade gradient. Used to fade the area-mark fill
    /// under a chart line so the bottom of the area blends into surface.
    static func areaFade(_ base: Color) -> LinearGradient {
        LinearGradient(
            stops: [
                .init(color: base.opacity(0.30), location: 0.0),
                .init(color: base.opacity(0.00), location: 1.0),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// Leading → trailing row-progress gradient. Used to tint a completed
    /// set-row's background, fading into transparency on the right edge.
    static func rowProgress(_ base: Color) -> LinearGradient {
        LinearGradient(
            stops: [
                .init(color: base.opacity(0.18), location: 0.0),
                .init(color: base.opacity(0.00), location: 1.0),
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
}

// MARK: - Card surface modifier
//
// Per spec §2.6: light mode gets a soft layered drop shadow; dark mode
// gets a 1pt 8%-white inner stroke that lifts the card off background.
// The light-mode shadow is two stacked shadows — a tight ambient and a
// looser tint — which is how Apple's stock cards feel airy without
// looking like they're floating on glass.

private struct CardSurfaceModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        if colorScheme == .dark {
            content.overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 0.75)
            )
        } else {
            content
                .shadow(color: Color.black.opacity(0.04), radius: 1.5, x: 0, y: 1)
                .shadow(color: Color.black.opacity(0.05), radius: 16, x: 0, y: 6)
        }
    }
}

extension View {
    /// Standard card surface treatment: layered drop shadow in light mode,
    /// inner stroke overlay in dark mode. Pass the rounded-rect corner
    /// radius the surface uses so the dark-mode overlay traces it.
    func cardSurface(cornerRadius: CGFloat = DesignTokens.Radius.l) -> some View {
        modifier(CardSurfaceModifier(cornerRadius: cornerRadius))
    }

    /// Primary CTA shadow. Tinted by the button's base color. Light mode only.
    @ViewBuilder
    func ctaShadow(tint: Color) -> some View {
        self
            .shadow(color: tint.opacity(0.18), radius: 6,  x: 0, y: 2)
            .shadow(color: tint.opacity(0.22), radius: 18, x: 0, y: 10)
    }
}

// MARK: - Muscle group / activity color routing

extension DesignTokens {
    static func color(for muscleGroup: MuscleGroup) -> Color {
        switch muscleGroup {
        case .chest:      return Muscle.chest
        case .back:       return Muscle.back
        case .legs:       return Muscle.legs
        case .shoulders:  return Muscle.shoulders
        case .arms:       return Muscle.arms
        case .core:       return Muscle.core
        case .fullBody:   return Muscle.fullBody
        }
    }

    static func color(for activity: ActivityType) -> Color {
        switch activity {
        case .hike:       return Activity.hike
        case .cycling:    return Activity.cycling
        case .bouldering: return Activity.bouldering
        case .swimming:   return Activity.swimming
        case .yoga:       return Activity.yoga
        case .spinning:   return Activity.spinning
        case .sauna:      return Activity.sauna
        case .massage:    return Activity.massage
        }
    }

    static func color(for focus: WorkoutFocus?) -> Color {
        guard let focus else { return Muscle.fullBody }
        return focus == .lower ? Muscle.legs : Muscle.chest
    }
}


// ════════════════════════════════════════════════════════════════════════
// MARK: - 2. DESIGN-SYSTEM VIEW PRIMITIVES
//
// PageHeader, SectionHeader, IOSCard, IOSRow, IconBadge, ExerciseRow,
// BodyDiagramView, PlateCalculatorView, RadarChartView, ProgressDetailView.
// ════════════════════════════════════════════════════════════════════════

//
//  DesignSystemViews.swift
//  Fitness tracker
//
//  Shared chrome — page headers, section labels, cards, generic rows,
//  body diagram, radar chart, plate calculator, progress detail.
//
//  Migrated from MainApp.swift during Wave 2A and refactored to consume
//  DesignTokens for colors / radii / shadows / typography. The original
//  declarations in MainApp.swift are removed by the Wave 2C cleanup pass.
//


// MARK: - PageHeader

struct PageHeader: View {
    let title: String
    let subtitle: String?
    var rightAction: (() -> Void)? = nil
    var rightIcon: String? = nil

    var body: some View {
        HStack(alignment: .lastTextBaseline) {
            VStack(alignment: .leading, spacing: 6) {
                if let sub = subtitle {
                    Text(sub)
                        .eyebrowStyle()
                }
                Text(title)
                    .displayLargeStyle()
                    .foregroundStyle(.primary)
            }
            Spacer()
            if let action = rightAction, let icon = rightIcon {
                Button(action: action) {
                    Image(systemName: icon)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(DesignTokens.Muscle.chest)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle().fill(DesignTokens.Muscle.chest.opacity(0.10))
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.xl)
        .padding(.top, DesignTokens.Spacing.s)
        .padding(.bottom, DesignTokens.Spacing.l)
    }
}

// MARK: - SectionHeader
//
// Sits above a card or card group. Footnote-sized, tight tracking, secondary
// color — it labels content rather than competing with it.

struct SectionHeader: View {
    let title: String
    var trailing: String? = nil
    var trailingAction: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .sectionLabelStyle()
            Spacer()
            if let trailing {
                Button(action: { trailingAction?() }) {
                    Text(trailing)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(DesignTokens.Muscle.chest)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.xl)
        .padding(.top, DesignTokens.Spacing.xl)
        .padding(.bottom, DesignTokens.Spacing.s + 2)
    }
}

// MARK: - IOSCard
//
// The default container surface. Continuous-curvature corners (matches
// SF Symbols' geometry), card fill, paired layered shadow / dark-mode
// stroke via `.cardSurface()`.

struct IOSCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        VStack(spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous)
                    .fill(DesignTokens.Surface.card)
            )
            .cardSurface(cornerRadius: DesignTokens.Radius.l)
            .padding(.horizontal, DesignTokens.Spacing.l)
    }
}

// MARK: - IconBadge
//
// Generic SF-Symbol badge used by NON-exercise UI rows (settings, daily
// actions, list categories). Exercises use ExerciseIcon, never this.
//
// The fill is a soft tinted surface rather than a saturated gradient; the
// glyph carries the color. This reads more like Apple's settings rows
// than the bolder energy-gradient badges used for hero illustrations.

struct IconBadge: View {
    let systemName: String
    var tint: Color
    var size: CGFloat = 32
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(tint.opacity(0.14))
                .frame(width: size, height: size)
            Image(systemName: systemName)
                .font(.system(size: size * 0.48, weight: .semibold))
                .foregroundStyle(tint)
        }
    }
}

// MARK: - IOSRow

struct IOSRow<Trailing: View>: View {
    let icon: String
    let tint: Color
    let label: String
    let sublabel: String?
    let value: String?
    let disclosure: Bool
    let trailingContent: Trailing

    init(icon: String, tint: Color, label: String, sublabel: String? = nil,
         value: String? = nil, disclosure: Bool = false,
         @ViewBuilder trailingContent: () -> Trailing) {
        self.icon = icon
        self.tint = tint
        self.label = label
        self.sublabel = sublabel
        self.value = value
        self.disclosure = disclosure
        self.trailingContent = trailingContent()
    }

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.m) {
            IconBadge(systemName: icon, tint: tint)
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if let sub = sublabel {
                    Text(sub)
                        .font(.footnoteMain)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: DesignTokens.Spacing.s)
            if let val = value {
                Text(val)
                    .font(.system(size: 17, weight: .regular, design: .rounded))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            trailingContent
            if disclosure {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.vertical, DesignTokens.Spacing.m + 1)
        .contentShape(Rectangle())
    }
}

extension IOSRow where Trailing == EmptyView {
    init(icon: String, tint: Color, label: String, sublabel: String? = nil,
         value: String? = nil, disclosure: Bool = false) {
        self.init(icon: icon, tint: tint, label: label, sublabel: sublabel,
                  value: value, disclosure: disclosure) { EmptyView() }
    }
}

// MARK: - ExerciseRow
//
// New: an IOSRow-shaped row that uses ExerciseIcon as its leading visual.
// Tab agents use this for any row representing an exercise.

struct ExerciseRow<Trailing: View>: View {
    let illustration: ExerciseIllustration
    let label: String
    let sublabel: String?
    let value: String?
    let disclosure: Bool
    let trailingContent: Trailing

    init(name: String,
         label: String? = nil,
         sublabel: String? = nil,
         value: String? = nil,
         disclosure: Bool = false,
         @ViewBuilder trailingContent: () -> Trailing) {
        self.illustration = ExerciseIllustration.resolve(name: name)
        self.label = label ?? name
        self.sublabel = sublabel
        self.value = value
        self.disclosure = disclosure
        self.trailingContent = trailingContent()
    }

    init(illustration: ExerciseIllustration,
         label: String,
         sublabel: String? = nil,
         value: String? = nil,
         disclosure: Bool = false,
         @ViewBuilder trailingContent: () -> Trailing) {
        self.illustration = illustration
        self.label = label
        self.sublabel = sublabel
        self.value = value
        self.disclosure = disclosure
        self.trailingContent = trailingContent()
    }

    var body: some View {
        HStack(spacing: 14) {
            ExerciseIcon(illustration, size: .small)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.titleMedium).fontWeight(.regular).foregroundStyle(.primary)
                if let sub = sublabel {
                    Text(sub).font(.footnoteMain).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if let val = value {
                Text(val).font(.titleMedium).fontWeight(.regular).foregroundStyle(.secondary)
            }
            trailingContent
            if disclosure {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.vertical, DesignTokens.Spacing.m)
        .contentShape(Rectangle())
    }
}

extension ExerciseRow where Trailing == EmptyView {
    init(name: String, label: String? = nil, sublabel: String? = nil,
         value: String? = nil, disclosure: Bool = false) {
        self.init(name: name, label: label, sublabel: sublabel, value: value,
                  disclosure: disclosure) { EmptyView() }
    }

    init(illustration: ExerciseIllustration, label: String,
         sublabel: String? = nil, value: String? = nil, disclosure: Bool = false) {
        self.init(illustration: illustration, label: label, sublabel: sublabel,
                  value: value, disclosure: disclosure) { EmptyView() }
    }
}

// MARK: - BODY DIAGRAM VIEW

struct BodyDiagramView: View {
    let activation: MuscleActivation
    let accentColor: Color
    var compact: Bool = false

    private var totalW: CGFloat { compact ? 130 : 200 }
    private var totalH: CGFloat { compact ? 78 : 120 }
    private var sideW: CGFloat { (totalW - 6) / 2 }

    var body: some View {
        HStack(spacing: 6) {
            BodySideCanvas(side: .front, activation: activation, accentColor: accentColor)
                .frame(width: sideW, height: totalH)
            BodySideCanvas(side: .back, activation: activation, accentColor: accentColor)
                .frame(width: sideW, height: totalH)
        }
        .frame(width: totalW, height: totalH)
        .drawingGroup()  // Flatten to a single layer for performance.
    }
}

private enum BodySide { case front, back }

private struct BodySideCanvas: View {
    let side: BodySide
    let activation: MuscleActivation
    let accentColor: Color

    var body: some View {
        Canvas { context, size in
            let primary = Set(activation.primary)
            let secondary = Set(activation.secondary)
            let allMuscles = Muscle.allCases.filter { $0.isBackView == (side == .back) }

            // Draw inactive muscles first
            for muscle in allMuscles {
                if !primary.contains(muscle) && !secondary.contains(muscle) {
                    fill(muscle, in: &context, size: size, color: Color.secondary.opacity(0.18))
                }
            }
            // Secondary
            for muscle in allMuscles where secondary.contains(muscle) {
                fill(muscle, in: &context, size: size, color: accentColor.opacity(0.42))
            }
            // Primary
            for muscle in allMuscles where primary.contains(muscle) {
                fill(muscle, in: &context, size: size, color: accentColor)
                fill(muscle, in: &context, size: size, color: accentColor.opacity(0.25), expand: 2)
            }
        }
    }

    private func fill(_ muscle: Muscle, in context: inout GraphicsContext, size: CGSize, color: Color, expand: CGFloat = 0) {
        for unitRect in BodySideCanvas.unitRects[muscle] ?? [] {
            let r = scaledRect(unitRect, size: size, expand: expand)
            let path = Path(roundedRect: r, cornerRadius: min(r.width, r.height) * 0.38)
            context.fill(path, with: .color(color))
        }
    }

    /// Static unit-coordinate layout for every muscle. Built once at type
    /// init; each draw scales these into the current canvas size. Replaces
    /// the prior per-render `muscleRects` switch — see spec §5 perf row for
    /// `BodyDiagramView`.
    private static let unitRects: [Muscle: [CGRect]] = {
        func r(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect {
            CGRect(x: x, y: y, width: w, height: h)
        }
        func mirror(_ rect: CGRect) -> CGRect {
            CGRect(x: 1 - rect.maxX, y: rect.minY, width: rect.width, height: rect.height)
        }
        func bilateral(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> [CGRect] {
            let left = r(x, y, w, h); return [left, mirror(left)]
        }

        return [
            // ── FRONT ──
            .chestUpper:    [r(0.24, 0.17, 0.52, 0.09)],
            .chestLower:    [r(0.27, 0.25, 0.46, 0.08)],
            .frontDelt:     bilateral(0.06, 0.14, 0.15, 0.11),
            .sideDelt:      bilateral(0.01, 0.17, 0.11, 0.09),
            .bicep:         bilateral(0.05, 0.27, 0.12, 0.14),
            .forearm:       bilateral(0.07, 0.42, 0.10, 0.13),
            .absUpper:      [r(0.33, 0.31, 0.34, 0.10)],
            .absLower:      [r(0.35, 0.41, 0.30, 0.09)],
            .oblique:       bilateral(0.18, 0.30, 0.15, 0.21),
            .hipFlex:       bilateral(0.28, 0.51, 0.16, 0.06),
            .quadRectus:    bilateral(0.27, 0.56, 0.16, 0.21),
            .quadVastusLat: bilateral(0.17, 0.55, 0.13, 0.23),
            .quadVastusMed: bilateral(0.29, 0.76, 0.13, 0.06),
            .tibialis:      bilateral(0.20, 0.80, 0.09, 0.16),
            // ── BACK ──
            .trapUpper:     bilateral(0.12, 0.13, 0.24, 0.11),
            .trapMid:       [r(0.27, 0.23, 0.46, 0.11)],
            .rhomboid:      [r(0.30, 0.17, 0.40, 0.14)],
            .rearDelt:      bilateral(0.04, 0.14, 0.15, 0.10),
            .lat:           bilateral(0.10, 0.26, 0.22, 0.22),
            .tricep:        bilateral(0.05, 0.27, 0.12, 0.16),
            .erector:       [r(0.36, 0.34, 0.10, 0.23), r(0.54, 0.34, 0.10, 0.23)],
            .glute:         bilateral(0.17, 0.55, 0.24, 0.15),
            .hamstring:     bilateral(0.18, 0.57, 0.22, 0.20),
            .calf:          bilateral(0.22, 0.80, 0.16, 0.15),
        ]
    }()

    /// Scale a unit-coordinate rect (0…1) into the canvas size, optionally
    /// expanded by `expand` points on each side (used for the primary glow).
    private func scaledRect(_ unit: CGRect, size: CGSize, expand: CGFloat) -> CGRect {
        let x = unit.minX * size.width  - expand
        let y = unit.minY * size.height - expand
        let w = unit.width * size.width  + expand * 2
        let h = unit.height * size.height + expand * 2
        return CGRect(x: x, y: y, width: w, height: h)
    }
}

// MARK: - PLATE CALCULATOR

private extension Double {
    func roundedToPlaces(_ places: Int) -> Double {
        let divisor = pow(10.0, Double(places))
        return (self * divisor).rounded() / divisor
    }
}

struct PlateCalculatorView: View {
    let targetWeight: String
    let weightUnit: String
    @Environment(\.dismiss) var dismiss

    private let barWeightKg = 20.0
    private let platesKg = [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25]

    private var result: (perSide: [(weight: Double, count: Int)], remainder: Double)? {
        let normalized = targetWeight.replacingOccurrences(of: ",", with: ".")
        guard let target = Double(normalized.prefix { $0.isNumber || $0 == "." }), target > 0 else { return nil }
        let targetKg = weightUnit == "lbs" ? target * 0.453592 : target
        var remaining = max(0, (targetKg - barWeightKg) / 2.0)
        var perSide: [(Double, Int)] = []
        for plate in platesKg {
            let count = Int(remaining / plate)
            if count > 0 {
                let display = weightUnit == "lbs" ? (plate / 0.453592).roundedToPlaces(2) : plate
                perSide.append((display, count))
                remaining -= Double(count) * plate
            }
        }
        return (perSide, remaining)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    SectionHeader(title: "Target: \(targetWeight) \(weightUnit)")
                    if let r = result {
                        IOSCard {
                            VStack(alignment: .leading, spacing: 0) {
                                HStack {
                                    IconBadge(systemName: "scalemass.fill", tint: DesignTokens.Muscle.chest)
                                    Text("Bar").font(.titleMedium).fontWeight(.regular).foregroundStyle(.primary)
                                    Spacer()
                                    Text(weightUnit == "lbs" ? "44 lbs" : "20 kg")
                                        .font(.titleMedium).fontWeight(.regular).foregroundStyle(.secondary)
                                }
                                .padding(.horizontal, DesignTokens.Spacing.l)
                                .padding(.vertical, DesignTokens.Spacing.m)

                                if r.perSide.isEmpty {
                                    Divider().padding(.leading, 56)
                                    Text("Just the bar — no plates needed.")
                                        .font(.subhead).foregroundStyle(.secondary)
                                        .padding(DesignTokens.Spacing.l)
                                } else {
                                    ForEach(r.perSide, id: \.weight) { plate in
                                        Divider().padding(.leading, 56)
                                        HStack {
                                            IconBadge(systemName: "circle.fill", tint: DesignTokens.Muscle.back)
                                            Text("\(plate.count)× \(formatWeight(plate.weight)) \(weightUnit)")
                                                .font(.titleMedium).fontWeight(.regular).foregroundStyle(.primary)
                                            Spacer()
                                            Text("per side").font(.footnoteMain).foregroundStyle(.secondary)
                                        }
                                        .padding(.horizontal, DesignTokens.Spacing.l)
                                        .padding(.vertical, DesignTokens.Spacing.m)
                                    }
                                }
                            }
                        }
                        if r.remainder > 0.05 {
                            IOSCard {
                                HStack(spacing: 8) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundStyle(DesignTokens.Status.warning)
                                    Text("Not achievable with standard plates — loading the nearest possible.")
                                        .font(.captionMain).foregroundStyle(.secondary)
                                }
                                .padding(DesignTokens.Spacing.l)
                            }
                            .padding(.top, DesignTokens.Spacing.s)
                        }
                    } else {
                        IOSCard {
                            Text("Enter a weight in the set to calculate plates.")
                                .font(.subhead).foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(DesignTokens.Spacing.xxl - 4)
                        }
                    }
                    Spacer(minLength: 40)
                }
            }
            .background(DesignTokens.Surface.background.ignoresSafeArea())
            .navigationTitle("Plate Calculator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.foregroundStyle(DesignTokens.Muscle.chest)
                }
            }
        }
    }

    private func formatWeight(_ w: Double) -> String {
        w.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(w))" : String(format: "%.2g", w)
    }
}

// MARK: - RADAR CHART

struct RadarChartView: View {
    let data: [MuscleGroup: (current: Double, previous: Double)]
    var showLabels: Bool = true
    var size: CGFloat = 240

    private let groups = MuscleGroup.allCases

    var body: some View {
        ZStack {
            Canvas { context, canvasSize in
                let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                let radius = min(canvasSize.width, canvasSize.height) / 2 * 0.65

                for fraction in stride(from: 0.25, through: 1.0, by: 0.25) {
                    let gridPath = polygonPath(center: center, radius: radius * fraction,
                                               values: groups.map { _ in 1.0 })
                    context.stroke(gridPath, with: .color(.secondary.opacity(0.2)), lineWidth: 0.5)
                }

                let prevValues = groups.map { data[$0]?.previous ?? 0 }
                let prevPath = polygonPath(center: center, radius: radius, values: prevValues)
                context.fill(prevPath, with: .color(DesignTokens.Muscle.back.opacity(0.12)))
                context.stroke(prevPath, with: .color(DesignTokens.Muscle.back),
                               style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))

                let currValues = groups.map { data[$0]?.current ?? 0 }
                let currPath = polygonPath(center: center, radius: radius, values: currValues)
                context.fill(currPath, with: .color(DesignTokens.Muscle.chest.opacity(0.25)))
                context.stroke(currPath, with: .color(DesignTokens.Muscle.chest),
                               style: StrokeStyle(lineWidth: 2))
            }
            .frame(width: size, height: size)
            .drawingGroup()

            if showLabels {
                GeometryReader { geo in
                    let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
                    let labelRadius = min(geo.size.width, geo.size.height) / 2 * 0.88
                    ForEach(Array(groups.enumerated()), id: \.offset) { i, group in
                        let angle = Angle.degrees(-90 + Double(i) * 360.0 / Double(groups.count))
                        let x = center.x + CGFloat(cos(angle.radians)) * labelRadius
                        let y = center.y + CGFloat(sin(angle.radians)) * labelRadius
                        Text(group.rawValue)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(width: 58)
                            .position(x: x, y: y)
                    }
                }
                .frame(width: size, height: size)
            }
        }
    }

    private func polygonPath(center: CGPoint, radius: CGFloat, values: [Double]) -> Path {
        Path { path in
            for (i, value) in values.enumerated() {
                let angle = Angle.degrees(-90 + Double(i) * 360.0 / Double(values.count))
                let r = radius * CGFloat(max(value, 0.03))
                let point = CGPoint(
                    x: center.x + CGFloat(cos(angle.radians)) * r,
                    y: center.y + CGFloat(sin(angle.radians)) * r
                )
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.closeSubpath()
        }
    }
}

// MARK: - PROGRESS DETAIL

struct ProgressDetailView: View {
    let engine: ProgressEngine
    @AppStorage("weightUnit") private var weightUnit: String = "kg"

    var body: some View {
        let radarData = engine.radarData()
        let progressions = engine.exerciseProgressions()

        ScrollView {
            VStack(spacing: 0) {
                PageHeader(title: "Progress", subtitle: "Last 4 weeks vs previous")

                IOSCard {
                    VStack(spacing: 12) {
                        RadarChartView(data: radarData, showLabels: true, size: 260)
                            .padding(.top, 8)
                        HStack(spacing: 20) {
                            HStack(spacing: 6) {
                                Circle().fill(DesignTokens.Muscle.chest).frame(width: 8, height: 8)
                                Text("This period").font(.captionMain).foregroundStyle(.secondary)
                            }
                            HStack(spacing: 6) {
                                Circle().strokeBorder(DesignTokens.Muscle.back, lineWidth: 1.5)
                                    .frame(width: 8, height: 8)
                                Text("Previous period").font(.captionMain).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.bottom, 12)
                    }
                    .frame(maxWidth: .infinity)
                }

                SectionHeader(title: "Exercise Trends")

                if progressions.isEmpty {
                    IOSCard {
                        Text("Log at least 2 workouts of the same type to see exercise trends.")
                            .font(.subhead)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 32)
                            .padding(.horizontal, DesignTokens.Spacing.l)
                    }
                } else {
                    IOSCard {
                        ForEach(progressions) { progression in
                            HStack(spacing: 12) {
                                ExerciseIcon(name: progression.name, size: .small)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(progression.name)
                                        .font(.titleMedium).fontWeight(.regular)
                                        .foregroundStyle(.primary)
                                    Text(String(format: "%.1f \(weightUnit) e1RM", progression.latestE1RM))
                                        .font(.system(size: 13, design: .rounded))
                                        .foregroundStyle(.secondary)
                                        .monospacedDigit()
                                }
                                Spacer()
                                trendBadge(for: progression.trendPercent)
                            }
                            .padding(.horizontal, DesignTokens.Spacing.l)
                            .padding(.vertical, DesignTokens.Spacing.m)
                            if progression.id != progressions.last?.id {
                                Divider().padding(.leading, 56)
                            }
                        }
                    }
                }

                Spacer(minLength: 40)
            }
        }
        .background(DesignTokens.Surface.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func trendBadge(for percent: Double) -> some View {
        let isUp = percent > 0.5
        let isDown = percent < -0.5
        let color: Color = isUp ? DesignTokens.Status.success : (isDown ? DesignTokens.Status.danger : DesignTokens.Muscle.fullBody)
        let icon = isUp ? "arrow.up.right" : (isDown ? "arrow.down.right" : "minus")
        HStack(spacing: 3) {
            Image(systemName: icon).font(.caption.bold())
            Text(String(format: "%.1f%%", abs(percent))).font(.system(size: 13, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.xs, style: .continuous))
    }
}


// ════════════════════════════════════════════════════════════════════════
// MARK: - 3. EXERCISE ICON
//
// The badge used for every exercise in the app. Resolves to a bespoke
// illustration (see section 5) when one exists; falls back to a muscle-
// group archetype otherwise.
// ════════════════════════════════════════════════════════════════════════

//
//  ExerciseIcon.swift
//  Fitness tracker
//
//  The badge view that renders an exercise illustration on a tinted gradient
//  surface. This is the primary "exercise visual" used everywhere — list
//  rows, workout-logging blocks, history detail, exercise picker.
//
//  An ExerciseIcon ALWAYS resolves to a bespoke illustration (when known)
//  or a muscle-group archetype (when unknown). It never falls back to an
//  SF Symbol. SF Symbols are reserved for non-exercise UI.
//


// MARK: - Size enum

extension ExerciseIcon {

    enum Size {
        case xs, small, medium, large, hero

        /// Outer badge dimension in points.
        var dimension: CGFloat {
            switch self {
            case .xs:     return 28
            case .small:  return 36
            case .medium: return 48
            case .large:  return 64
            case .hero:   return 88
            }
        }

        /// Outer badge corner radius. Scales with dimension to keep the
        /// shape visually consistent (radius ≈ 25–30% of dimension).
        var badgeRadius: CGFloat {
            switch self {
            case .xs:     return 8
            case .small:  return 10
            case .medium: return 12
            case .large:  return 14
            case .hero:   return 18
            }
        }
    }
}

// MARK: - ExerciseIcon

struct ExerciseIcon: View {

    let illustration: ExerciseIllustration
    let size: Size

    init(_ illustration: ExerciseIllustration, size: Size = .medium) {
        self.illustration = illustration
        self.size = size
    }

    /// Convenience initializer that resolves a name automatically.
    init(name: String, size: Size = .medium) {
        self.illustration = ExerciseIllustration.resolve(name: name)
        self.size = size
    }

    var body: some View {
        ZStack {
            // Tinted gradient badge
            RoundedRectangle(cornerRadius: size.badgeRadius, style: .continuous)
                .fill(LinearGradient.energy(tint))
                .frame(width: size.dimension, height: size.dimension)

            // Illustration on top — always full vector art, every size.
            IllustrationCanvas(kind: illustration.kind,
                               tint: .white.opacity(0.95))
                .frame(width: size.dimension, height: size.dimension)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(illustration.displayName))
        .accessibilityAddTraits(.isImage)
    }

    private var tint: Color {
        DesignTokens.color(for: illustration.muscleGroup)
    }
}

// MARK: - Convenience for activity types
//
// Activities are not exercises but they appear in similar list contexts. We
// expose a small parallel API so callers don't have to reach for SF Symbols
// for activity rows. Activities still use SF Symbols (since they're things
// like "Hike" / "Yoga" / "Sauna") but on the same gradient-badge chrome.

struct ActivityIcon: View {
    let activity: ActivityType
    let size: ExerciseIcon.Size

    init(_ activity: ActivityType, size: ExerciseIcon.Size = .medium) {
        self.activity = activity
        self.size = size
    }

    var body: some View {
        let tint = DesignTokens.color(for: activity)
        ZStack {
            RoundedRectangle(cornerRadius: size.badgeRadius, style: .continuous)
                .fill(LinearGradient.energy(tint))
                .frame(width: size.dimension, height: size.dimension)
            Image(systemName: activity.systemImage)
                .font(.system(size: size.dimension * 0.42, weight: .semibold))
                .foregroundStyle(.white.opacity(0.95))
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(activity.rawValue))
        .accessibilityAddTraits(.isImage)
    }
}

// MARK: - Workout focus icon (for the daily plan card)

struct WorkoutFocusIcon: View {
    let focus: WorkoutFocus?
    let size: ExerciseIcon.Size

    init(_ focus: WorkoutFocus?, size: ExerciseIcon.Size = .medium) {
        self.focus = focus
        self.size = size
    }

    var body: some View {
        let tint = DesignTokens.color(for: focus)
        ZStack {
            RoundedRectangle(cornerRadius: size.badgeRadius, style: .continuous)
                .fill(LinearGradient.energy(tint))
                .frame(width: size.dimension, height: size.dimension)

            // Use either upper-body (chest archetype) or lower-body (legs
            // archetype) silhouette to keep visual language consistent with
            // exercise badges.
            IllustrationCanvas(
                kind: focus == .lower ? .archetypeLegs : .archetypeChest,
                tint: .white.opacity(0.95)
            )
            .frame(width: size.dimension, height: size.dimension)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityAddTraits(.isImage)
    }

    private var label: String {
        switch focus {
        case .upper: return "Upper Body"
        case .lower: return "Lower Body"
        case .none:  return "Workout"
        }
    }
}


// ════════════════════════════════════════════════════════════════════════
// MARK: - 4. EXERCISE VIDEO PLAYER
//
// AVKit wrapper used by exercise-detail surfaces. The MP4 binaries live
// in Resources/ExerciseVideos/; the catalog mapping name → file is in
// section 6.
// ════════════════════════════════════════════════════════════════════════

//
//  ExerciseVideoPlayer.swift
//  Fitness tracker
//
//  Silent looping playback for bundled exercise instruction videos.
//


struct ExerciseVideoPlayer: View {
    let media: ExerciseMedia

    var body: some View {
        LoopingVideoPlayer(
            resourceName: media.videoResourceName,
            resourceExtension: media.videoResourceExtension,
            subdirectory: ExerciseMediaCatalog.videoSubdirectory
        )
        .aspectRatio(16.0 / 9.0, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous)
                .stroke(
                    DesignTokens.Surface.divider.opacity(0.35),
                    lineWidth: DesignTokens.Stroke.hairline
                )
        )
    }
}

private struct LoopingVideoPlayer: UIViewControllerRepresentable {
    let resourceName: String
    let resourceExtension: String
    let subdirectory: String

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.showsPlaybackControls = false
        controller.videoGravity = .resizeAspect
        controller.view.backgroundColor = UIColor(DesignTokens.Surface.card)

        guard let url = videoURL() else {
            assertionFailure("Missing exercise video: \(resourceName).\(resourceExtension)")
            return controller
        }

        let item = AVPlayerItem(url: url)
        let queue = AVQueuePlayer()
        queue.isMuted = true
        queue.actionAtItemEnd = .none

        context.coordinator.looper = AVPlayerLooper(player: queue, templateItem: item)
        context.coordinator.player = queue
        controller.player = queue
        queue.play()

        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {
        context.coordinator.player?.play()
    }

    static func dismantleUIViewController(
        _ controller: AVPlayerViewController,
        coordinator: Coordinator
    ) {
        coordinator.player?.pause()
        coordinator.looper = nil
        coordinator.player = nil
        controller.player = nil
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    private func videoURL() -> URL? {
        Bundle.main.url(
            forResource: resourceName,
            withExtension: resourceExtension,
            subdirectory: subdirectory
        ) ?? Bundle.main.url(
            forResource: resourceName,
            withExtension: resourceExtension
        )
    }

    final class Coordinator {
        var player: AVQueuePlayer?
        var looper: AVPlayerLooper?
    }
}


// ════════════════════════════════════════════════════════════════════════
// MARK: - 5. EXERCISE ILLUSTRATIONS
//
// Bespoke SVG-equivalent illustrations rendered with SwiftUI Path. One
// muscle group per subsection. The Framework section defines the
// archetype enum + resolver; muscle-group sections provide the visual
// implementations; Fallback covers cases without a bespoke illustration.
// ════════════════════════════════════════════════════════════════════════

// MARK: 5.0 Framework
//
//  IllustrationFramework.swift
//  Fitness tracker
//
//  Authoritative framework for exercise illustrations. Every exercise icon
//  in the app renders through `ExerciseIllustration`. SF Symbols are NEVER
//  used to depict an exercise.
//
//  ─────────────────────────────────────────────────────────────────────
//  DRAWING STANDARDS — non-negotiable for all illustration agents.
//  Reference: docs/superpowers/specs/2026-05-01-ui-overhaul-design.md §3.3
//  ─────────────────────────────────────────────────────────────────────
//
//  • Canvas             : 64×64 logical points (the `Canvas` callback
//                         is pre-scaled so drawing code uses 0…64 coords).
//  • Body stroke        : 2.4 logical points (`Strokes.body`).
//  • Equipment stroke   : 2.0 logical points (`Strokes.equipment`).
//  • Stroke style       : .round line cap, .round line join.
//  • Figure proportions : Head Ø 6, torso 12×16, limb stroke 2.4. Adult
//                         proportions; head ≈ 1/8 of body. No faces, no
//                         fingers/toes. Round joints at bends only.
//  • Pose direction     : Profile for sagittal-plane movements (squat,
//                         bench, deadlift, curl). Front for coronal-plane
//                         (lateral raise, lunge facing forward).
//  • Color (figure)     : the muscle-group `tint` passed in.
//  • Color (equipment)  : .white.opacity(0.92) when on a tinted gradient
//                         badge background; otherwise `tint`.
//  • Background         : none (illustration sits on the badge gradient).
//
//  Adding a new illustration: write a free function
//      func drawMyExercise(ctx: inout GraphicsContext, tint: Color)
//  that draws into a 64×64 canvas (top-left origin). Then PM adds:
//      • a case to ExerciseIllustrationKind
//      • a switch arm in ExerciseIllustrationKind.draw(in:tint:)
//      • a name mapping in IllustrationCatalog.


// MARK: - Authoritative kind enum

/// The closed set of bespoke illustrations the app can render. PM edits this
/// during Wave 3 integration to add cases for new illustrations.
enum ExerciseIllustrationKind: String, CaseIterable, Codable {

    // MARK: Chest
    case benchPressBarbell
    case benchPressDumbbell
    case inclinePressBarbell
    case inclinePressDumbbell
    case declinePressDumbbell
    case machineChestPress
    case cableCrossover
    case machineChestFly
    case dumbbellFlyes
    case pushUpStandard
    case pushUpDecline
    case pushUpDiamond
    case pushUpArcher
    case chestDips
    case isometricChestSqueeze
    case staticHoldPushUp

    // MARK: Back
    case pullUpsBodyweight
    case deadliftBarbell
    case rowBarbellBentOver
    case rowTBar
    case rowSeal
    case rowDumbbell
    case latPulldown
    case rowCableSeated
    case rowMachine
    case chinUpsBodyweight
    case rowInverted
    case backExtensions
    case supermanHold
    case deadHang
    case flexedArmHang
    case batwingHold

    // MARK: Legs
    case squatBarbellHighBar
    case squatGoblet
    case legPress
    case squatBoxReverseBand
    case splitSquatBulgarian
    case walkingLunge
    case legExtension
    case rdlBarbell
    case hipThrustBarbell
    case hamstringCurl
    case cablePullThrough
    case calfRaiseStanding
    case calfRaiseSeated
    case pistolSquat
    case jumpSquat
    case nordicHamCurl
    case gluteBridgeSingleLeg
    case edgeRaise
    case wallSit
    case lowSquatHold
    case legExtensionIso
    case gluteBridgeHold
    case staticLungeHold
    case calfRaiseHold

    // MARK: Shoulders
    case dumbbellLateralRaise
    case overheadPressBarbell
    case overheadPressDumbbellSeated
    case zPress
    case arnoldPress
    case shoulderPressMachine
    case cableLateralRaise
    case frontRaises
    case uprightRow
    case facePulls
    case reversePecDeck
    case shrugs
    case pikePushUp
    case handstandPushUp
    case lateralRaiseHold
    case overheadHold

    // MARK: Arms
    case bicepCurlBarbell
    case bicepCurlDumbbellAlt
    case bicepCurlCable
    case hammerCurl
    case preacherCurl
    case concentrationCurl
    case tricepPushdown
    case tricepPushdownCable
    case skullcrushers
    case closeGripBench
    case tricepExtensionCable
    case tricepKickback
    case dips
    case benchDips
    case pelicanCurl
    case tigerBendHold
    case bicepCurlIso
    case tricepExtensionIso
    case fingertipPushUpHold

    // MARK: Core
    case forearmPlank
    case cableCrunch
    case woodchop
    case declineSitUp
    case russianTwist
    case hangingLegRaise
    case lyingLegRaise
    case abWheelRollout
    case vUp
    case vSitJab
    case bicycleCrunch
    case crunch
    case straightArmPlank
    case sidePlank
    case hollowBodyHold
    case pallofPress

    // MARK: Full Body
    case burpee
    case boxJump
    case kettlebellSwing
    case snatch
    case cleanAndJerk
    case kettlebellWindmill
    case farmersWalk
    case suitcaseCarry
    case bottomsUpKBWalk
    case mountainClimber
    case rowingMachine

    // MARK: Muscle-group archetypes (fallback for unknown exercises)
    case archetypeChest
    case archetypeBack
    case archetypeLegs
    case archetypeShoulders
    case archetypeArms
    case archetypeCore
    case archetypeFullBody

    /// Stroke widths used inside the 64×64 normalized canvas.
    enum Strokes {
        static let body: CGFloat      = 2.4
        static let equipment: CGFloat = 2.0
        static let detail: CGFloat    = 1.4
    }

    /// Dispatch to the per-illustration drawing function.
    @inline(__always)
    func draw(in ctx: inout GraphicsContext, tint: Color) {
        switch self {
        // — Chest
        case .benchPressBarbell:        drawBenchPressBarbell(ctx: &ctx, tint: tint)
        case .benchPressDumbbell:       drawBenchPressDumbbell(ctx: &ctx, tint: tint)
        case .inclinePressBarbell:      drawInclinePressBarbell(ctx: &ctx, tint: tint)
        case .inclinePressDumbbell:     drawInclinePressDumbbell(ctx: &ctx, tint: tint)
        case .declinePressDumbbell:     drawDeclinePressDumbbell(ctx: &ctx, tint: tint)
        case .machineChestPress:        drawMachineChestPress(ctx: &ctx, tint: tint)
        case .cableCrossover:           drawCableCrossover(ctx: &ctx, tint: tint)
        case .machineChestFly:          drawMachineChestFly(ctx: &ctx, tint: tint)
        case .dumbbellFlyes:            drawDumbbellFlyes(ctx: &ctx, tint: tint)
        case .pushUpStandard:           drawPushUpStandard(ctx: &ctx, tint: tint)
        case .pushUpDecline:            drawPushUpDecline(ctx: &ctx, tint: tint)
        case .pushUpDiamond:            drawPushUpDiamond(ctx: &ctx, tint: tint)
        case .pushUpArcher:             drawPushUpArcher(ctx: &ctx, tint: tint)
        case .chestDips:                drawChestDips(ctx: &ctx, tint: tint)
        case .isometricChestSqueeze:    drawIsometricChestSqueeze(ctx: &ctx, tint: tint)
        case .staticHoldPushUp:         drawStaticHoldPushUp(ctx: &ctx, tint: tint)

        // — Back
        case .pullUpsBodyweight:        drawPullUpsBodyweight(ctx: &ctx, tint: tint)
        case .deadliftBarbell:          drawDeadliftBarbell(ctx: &ctx, tint: tint)
        case .rowBarbellBentOver:       drawRowBarbellBentOver(ctx: &ctx, tint: tint)
        case .rowTBar:                  drawRowTBar(ctx: &ctx, tint: tint)
        case .rowSeal:                  drawRowSeal(ctx: &ctx, tint: tint)
        case .rowDumbbell:              drawRowDumbbell(ctx: &ctx, tint: tint)
        case .latPulldown:              drawLatPulldown(ctx: &ctx, tint: tint)
        case .rowCableSeated:           drawRowCableSeated(ctx: &ctx, tint: tint)
        case .rowMachine:               drawRowMachine(ctx: &ctx, tint: tint)
        case .chinUpsBodyweight:        drawChinUpsBodyweight(ctx: &ctx, tint: tint)
        case .rowInverted:              drawRowInverted(ctx: &ctx, tint: tint)
        case .backExtensions:           drawBackExtensions(ctx: &ctx, tint: tint)
        case .supermanHold:             drawSupermanHold(ctx: &ctx, tint: tint)
        case .deadHang:                 drawDeadHang(ctx: &ctx, tint: tint)
        case .flexedArmHang:            drawFlexedArmHang(ctx: &ctx, tint: tint)
        case .batwingHold:              drawBatwingHold(ctx: &ctx, tint: tint)

        // — Legs
        case .squatBarbellHighBar:      drawSquatBarbellHighBar(ctx: &ctx, tint: tint)
        case .squatGoblet:              drawSquatGoblet(ctx: &ctx, tint: tint)
        case .legPress:                 drawLegPress(ctx: &ctx, tint: tint)
        case .squatBoxReverseBand:      drawSquatBoxReverseBand(ctx: &ctx, tint: tint)
        case .splitSquatBulgarian:      drawSplitSquatBulgarian(ctx: &ctx, tint: tint)
        case .walkingLunge:             drawWalkingLunge(ctx: &ctx, tint: tint)
        case .legExtension:             drawLegExtension(ctx: &ctx, tint: tint)
        case .rdlBarbell:               drawRdlBarbell(ctx: &ctx, tint: tint)
        case .hipThrustBarbell:         drawHipThrustBarbell(ctx: &ctx, tint: tint)
        case .hamstringCurl:            drawHamstringCurl(ctx: &ctx, tint: tint)
        case .cablePullThrough:         drawCablePullThrough(ctx: &ctx, tint: tint)
        case .calfRaiseStanding:        drawCalfRaiseStanding(ctx: &ctx, tint: tint)
        case .calfRaiseSeated:          drawCalfRaiseSeated(ctx: &ctx, tint: tint)
        case .pistolSquat:              drawPistolSquat(ctx: &ctx, tint: tint)
        case .jumpSquat:                drawJumpSquat(ctx: &ctx, tint: tint)
        case .nordicHamCurl:            drawNordicHamCurl(ctx: &ctx, tint: tint)
        case .gluteBridgeSingleLeg:     drawGluteBridgeSingleLeg(ctx: &ctx, tint: tint)
        case .edgeRaise:                drawEdgeRaise(ctx: &ctx, tint: tint)
        case .wallSit:                  drawWallSit(ctx: &ctx, tint: tint)
        case .lowSquatHold:             drawLowSquatHold(ctx: &ctx, tint: tint)
        case .legExtensionIso:          drawLegExtensionIso(ctx: &ctx, tint: tint)
        case .gluteBridgeHold:          drawGluteBridgeHold(ctx: &ctx, tint: tint)
        case .staticLungeHold:          drawStaticLungeHold(ctx: &ctx, tint: tint)
        case .calfRaiseHold:            drawCalfRaiseHold(ctx: &ctx, tint: tint)

        // — Shoulders
        case .dumbbellLateralRaise:        drawDumbbellLateralRaise(ctx: &ctx, tint: tint)
        case .overheadPressBarbell:        drawOverheadPressBarbell(ctx: &ctx, tint: tint)
        case .overheadPressDumbbellSeated: drawOverheadPressDumbbellSeated(ctx: &ctx, tint: tint)
        case .zPress:                      drawZPress(ctx: &ctx, tint: tint)
        case .arnoldPress:                 drawArnoldPress(ctx: &ctx, tint: tint)
        case .shoulderPressMachine:        drawShoulderPressMachine(ctx: &ctx, tint: tint)
        case .cableLateralRaise:           drawCableLateralRaise(ctx: &ctx, tint: tint)
        case .frontRaises:                 drawFrontRaises(ctx: &ctx, tint: tint)
        case .uprightRow:                  drawUprightRow(ctx: &ctx, tint: tint)
        case .facePulls:                   drawFacePulls(ctx: &ctx, tint: tint)
        case .reversePecDeck:              drawReversePecDeck(ctx: &ctx, tint: tint)
        case .shrugs:                      drawShrugs(ctx: &ctx, tint: tint)
        case .pikePushUp:                  drawPikePushUp(ctx: &ctx, tint: tint)
        case .handstandPushUp:             drawHandstandPushUp(ctx: &ctx, tint: tint)
        case .lateralRaiseHold:            drawLateralRaiseHold(ctx: &ctx, tint: tint)
        case .overheadHold:                drawOverheadHold(ctx: &ctx, tint: tint)

        // — Arms
        case .bicepCurlBarbell:         drawBicepCurlBarbell(ctx: &ctx, tint: tint)
        case .bicepCurlDumbbellAlt:     drawBicepCurlDumbbellAlt(ctx: &ctx, tint: tint)
        case .bicepCurlCable:           drawBicepCurlCable(ctx: &ctx, tint: tint)
        case .hammerCurl:               drawHammerCurl(ctx: &ctx, tint: tint)
        case .preacherCurl:             drawPreacherCurl(ctx: &ctx, tint: tint)
        case .concentrationCurl:        drawConcentrationCurl(ctx: &ctx, tint: tint)
        case .tricepPushdown:           drawTricepPushdown(ctx: &ctx, tint: tint)
        case .tricepPushdownCable:      drawTricepPushdownCable(ctx: &ctx, tint: tint)
        case .skullcrushers:            drawSkullcrushers(ctx: &ctx, tint: tint)
        case .closeGripBench:           drawCloseGripBench(ctx: &ctx, tint: tint)
        case .tricepExtensionCable:     drawTricepExtensionCable(ctx: &ctx, tint: tint)
        case .tricepKickback:           drawTricepKickback(ctx: &ctx, tint: tint)
        case .dips:                     drawDips(ctx: &ctx, tint: tint)
        case .benchDips:                drawBenchDips(ctx: &ctx, tint: tint)
        case .pelicanCurl:              drawPelicanCurl(ctx: &ctx, tint: tint)
        case .tigerBendHold:            drawTigerBendHold(ctx: &ctx, tint: tint)
        case .bicepCurlIso:             drawBicepCurlIso(ctx: &ctx, tint: tint)
        case .tricepExtensionIso:       drawTricepExtensionIso(ctx: &ctx, tint: tint)
        case .fingertipPushUpHold:      drawFingertipPushUpHold(ctx: &ctx, tint: tint)

        // — Core
        case .forearmPlank:             drawForearmPlank(ctx: &ctx, tint: tint)
        case .cableCrunch:              drawCableCrunch(ctx: &ctx, tint: tint)
        case .woodchop:                 drawWoodchop(ctx: &ctx, tint: tint)
        case .declineSitUp:             drawDeclineSitUp(ctx: &ctx, tint: tint)
        case .russianTwist:             drawRussianTwist(ctx: &ctx, tint: tint)
        case .hangingLegRaise:          drawHangingLegRaise(ctx: &ctx, tint: tint)
        case .lyingLegRaise:            drawLyingLegRaise(ctx: &ctx, tint: tint)
        case .abWheelRollout:           drawAbWheelRollout(ctx: &ctx, tint: tint)
        case .vUp:                      drawVUp(ctx: &ctx, tint: tint)
        case .vSitJab:                  drawVSitJab(ctx: &ctx, tint: tint)
        case .bicycleCrunch:            drawBicycleCrunch(ctx: &ctx, tint: tint)
        case .crunch:                   drawCrunch(ctx: &ctx, tint: tint)
        case .straightArmPlank:         drawStraightArmPlank(ctx: &ctx, tint: tint)
        case .sidePlank:                drawSidePlank(ctx: &ctx, tint: tint)
        case .hollowBodyHold:           drawHollowBodyHold(ctx: &ctx, tint: tint)
        case .pallofPress:              drawPallofPress(ctx: &ctx, tint: tint)

        // — Full Body
        case .burpee:                   drawBurpee(ctx: &ctx, tint: tint)
        case .boxJump:                  drawBoxJump(ctx: &ctx, tint: tint)
        case .kettlebellSwing:          drawKettlebellSwing(ctx: &ctx, tint: tint)
        case .snatch:                   drawSnatch(ctx: &ctx, tint: tint)
        case .cleanAndJerk:             drawCleanAndJerk(ctx: &ctx, tint: tint)
        case .kettlebellWindmill:       drawKettlebellWindmill(ctx: &ctx, tint: tint)
        case .farmersWalk:              drawFarmersWalk(ctx: &ctx, tint: tint)
        case .suitcaseCarry:            drawSuitcaseCarry(ctx: &ctx, tint: tint)
        case .bottomsUpKBWalk:          drawBottomsUpKBWalk(ctx: &ctx, tint: tint)
        case .mountainClimber:          drawMountainClimber(ctx: &ctx, tint: tint)
        case .rowingMachine:            drawRowingMachine(ctx: &ctx, tint: tint)

        // — Archetypes
        case .archetypeChest:           drawArchetypeChest(ctx: &ctx, tint: tint)
        case .archetypeBack:            drawArchetypeBack(ctx: &ctx, tint: tint)
        case .archetypeLegs:            drawArchetypeLegs(ctx: &ctx, tint: tint)
        case .archetypeShoulders:       drawArchetypeShoulders(ctx: &ctx, tint: tint)
        case .archetypeArms:            drawArchetypeArms(ctx: &ctx, tint: tint)
        case .archetypeCore:            drawArchetypeCore(ctx: &ctx, tint: tint)
        case .archetypeFullBody:        drawArchetypeFullBody(ctx: &ctx, tint: tint)
        }
    }
}

// MARK: - ExerciseIllustration value type

/// The unit of "picture of an exercise". Resolves a name to either a bespoke
/// illustration (`.named`) or a muscle-group archetype (`.archetype`).
struct ExerciseIllustration: Hashable {

    enum Source: Hashable {
        case named(ExerciseIllustrationKind)
        case archetype(MuscleGroup)
    }

    let source: Source
    let muscleGroup: MuscleGroup
    let exerciseType: ExerciseType
    let displayName: String

    /// Default factory: looks up the catalog, falls back to muscle-group archetype.
    static func resolve(name: String,
                        muscleGroup: MuscleGroup? = nil,
                        exerciseType: ExerciseType? = nil) -> ExerciseIllustration {
        let metadata = ExerciseMetadataResolver.metadata(
            for: name,
            type: exerciseType,
            muscleGroup: muscleGroup,
            systemImage: nil
        )
        if let kind = IllustrationCatalog.kind(forExerciseName: name) {
            return ExerciseIllustration(
                source: .named(kind),
                muscleGroup: metadata.muscleGroup,
                exerciseType: metadata.type,
                displayName: name
            )
        }
        return ExerciseIllustration(
            source: .archetype(metadata.muscleGroup),
            muscleGroup: metadata.muscleGroup,
            exerciseType: metadata.type,
            displayName: name
        )
    }

    /// The resolved kind (named or archetype-mapped).
    var kind: ExerciseIllustrationKind {
        switch source {
        case .named(let k): return k
        case .archetype(let group):
            switch group {
            case .chest:     return .archetypeChest
            case .back:      return .archetypeBack
            case .legs:      return .archetypeLegs
            case .shoulders: return .archetypeShoulders
            case .arms:      return .archetypeArms
            case .core:      return .archetypeCore
            case .fullBody:  return .archetypeFullBody
            }
        }
    }
}

// MARK: - Illustration catalog (name → kind mapping)

/// Maps catalog exercise names to bespoke illustration kinds. PM extends this
/// during Wave 3 integration.
///
/// The lookup is case-insensitive whitespace-trimmed. Aliases let multiple
/// names map to the same illustration (e.g. "Barbell Bench Press" and
/// "Bench Press").
enum IllustrationCatalog {

    /// Authoritative mapping from normalized exercise name to illustration kind.
    /// Covers every name in `ExerciseDatabase.all` plus the most common aliases.
    private static let nameToKind: [String: ExerciseIllustrationKind] = [
        // — Chest
        "barbell bench press":          .benchPressBarbell,
        "bench press":                  .benchPressBarbell,
        "dumbbell bench press":         .benchPressDumbbell,
        "incline barbell press":        .inclinePressBarbell,
        "incline dumbbell press":       .inclinePressDumbbell,
        "incline db press":             .inclinePressDumbbell,
        "decline dumbbell press":       .declinePressDumbbell,
        "machine chest press":          .machineChestPress,
        "cable crossover / fly":        .cableCrossover,
        "cable crossover":              .cableCrossover,
        "cable fly":                    .cableCrossover,
        "machine chest fly":            .machineChestFly,
        "dumbbell flyes":               .dumbbellFlyes,
        "standard push-up":             .pushUpStandard,
        "push-up":                      .pushUpStandard,
        "decline push-up":              .pushUpDecline,
        "diamond push-up":              .pushUpDiamond,
        "archer push-up":               .pushUpArcher,
        "chest dips":                   .chestDips,
        "isometric chest squeeze":      .isometricChestSqueeze,
        "static hold push-up":          .staticHoldPushUp,

        // — Back
        "pull-ups":                     .pullUpsBodyweight,
        "pull-up":                      .pullUpsBodyweight,
        "weighted pull-ups or lat pulldown": .pullUpsBodyweight,
        "barbell deadlift":             .deadliftBarbell,
        "deadlift":                     .deadliftBarbell,
        "romanian deadlift":            .rdlBarbell,
        "bent-over barbell row":        .rowBarbellBentOver,
        "barbell bent-over row":        .rowBarbellBentOver,
        "t-bar row":                    .rowTBar,
        "seal row / pendlay row":       .rowSeal,
        "seal row":                     .rowSeal,
        "pendlay row":                  .rowSeal,
        "dumbbell row":                 .rowDumbbell,
        "db single-arm row":            .rowDumbbell,
        "cable lat pulldown":           .latPulldown,
        "lat pulldown":                 .latPulldown,
        "seated cable row":             .rowCableSeated,
        "machine row":                  .rowMachine,
        "chin-ups":                     .chinUpsBodyweight,
        "chin-up":                      .chinUpsBodyweight,
        "inverted bodyweight row":      .rowInverted,
        "back extensions":              .backExtensions,
        "superman hold":                .supermanHold,
        "dead hang":                    .deadHang,
        "flexed-arm hang":              .flexedArmHang,
        "batwing hold":                 .batwingHold,

        // — Legs
        "barbell high-bar squat":       .squatBarbellHighBar,
        "back squat":                   .squatBarbellHighBar,
        "goblet squat":                 .squatGoblet,
        "machine leg press":            .legPress,
        "leg press":                    .legPress,
        "reverse band box squat":       .squatBoxReverseBand,
        "bulgarian split squat":        .splitSquatBulgarian,
        "walking lunges":               .walkingLunge,
        "walking lunge":                .walkingLunge,
        "machine leg extension":        .legExtension,
        "romanian deadlift (rdl)":      .rdlBarbell,
        "barbell hip thrust":           .hipThrustBarbell,
        "lying hamstring curl":         .hamstringCurl,
        "leg curl":                     .hamstringCurl,
        "cable pull-through":           .cablePullThrough,
        "standing calf raise":          .calfRaiseStanding,
        "calf raise single-leg":        .calfRaiseStanding,
        "seated calf raise":            .calfRaiseSeated,
        "pistol squat":                 .pistolSquat,
        "bodyweight jump squat":        .jumpSquat,
        "nordic hamstring curl":        .nordicHamCurl,
        "single-leg glute bridge":      .gluteBridgeSingleLeg,
        "bodyweight edge raise":        .edgeRaise,
        "tibialis anterior raise":      .edgeRaise,
        "wall sit":                     .wallSit,
        "wall sit at 45 degrees":       .wallSit,
        "low squat hold":               .lowSquatHold,
        "isometric leg extension":      .legExtensionIso,
        "glute bridge hold":            .gluteBridgeHold,
        "static lunge hold":            .staticLungeHold,
        "calf raise hold":              .calfRaiseHold,
        "step-ups":                     .splitSquatBulgarian, // fallback to closest archetype
        "eccentric step-down":          .pistolSquat,
        "terminal knee extension":     .legExtensionIso,
        "clamshells with band":         .gluteBridgeSingleLeg,
        "lateral band walk":            .walkingLunge,

        // — Shoulders
        "lateral raises":               .dumbbellLateralRaise,
        "db lateral raise":             .dumbbellLateralRaise,
        "barbell overhead press":       .overheadPressBarbell,
        "seated dumbbell press":        .overheadPressDumbbellSeated,
        "z press":                      .zPress,
        "arnold press":                 .arnoldPress,
        "machine shoulder press":       .shoulderPressMachine,
        "cable lateral raise":          .cableLateralRaise,
        "front raises":                 .frontRaises,
        "upright row":                  .uprightRow,
        "cable face pulls":             .facePulls,
        "face pulls":                   .facePulls,
        "reverse pec deck":             .reversePecDeck,
        "rear delt fly":                .reversePecDeck,
        "shrugs":                       .shrugs,
        "db shrugs":                    .shrugs,
        "pike push-up":                 .pikePushUp,
        "handstand push-up":            .handstandPushUp,
        "lateral raise hold":           .lateralRaiseHold,
        "overhead hold":                .overheadHold,

        // — Arms
        "barbell bicep curls":          .bicepCurlBarbell,
        "barbell or db curl":           .bicepCurlBarbell,
        "dumbbell alternating curl":    .bicepCurlDumbbellAlt,
        "cable bicep curl":             .bicepCurlCable,
        "hammer curls":                 .hammerCurl,
        "hammer curl":                  .hammerCurl,
        "preacher curls":               .preacherCurl,
        "concentration curls":          .concentrationCurl,
        "tricep pushdown":              .tricepPushdown,
        "cable triceps pushdown":       .tricepPushdownCable,
        "barbell skullcrushers":        .skullcrushers,
        "close-grip bench press":       .closeGripBench,
        "cable tricep extension":       .tricepExtensionCable,
        "overhead tricep extension":    .tricepExtensionCable,
        "tricep kickbacks":              .tricepKickback,
        "dips":                          .dips,
        "bench dips":                    .benchDips,
        "bodyweight pelican curl":      .pelicanCurl,
        "tiger bend hold":               .tigerBendHold,
        "isometric bicep curl":          .bicepCurlIso,
        "triceps extension hold":        .tricepExtensionIso,
        "fingertip push-up hold":        .fingertipPushUpHold,

        // — Core
        "forearm plank":                .forearmPlank,
        "plank":                        .forearmPlank,
        "weighted cable crunch":         .cableCrunch,
        "cable woodchop":                .woodchop,
        "decline bar press sit-up":      .declineSitUp,
        "russian twists":                .russianTwist,
        "russian twist":                 .russianTwist,
        "hanging leg raise":              .hangingLegRaise,
        "hanging knee raise":             .hangingLegRaise,
        "lying leg raises":               .lyingLegRaise,
        "ab wheel rollout":               .abWheelRollout,
        "v-ups":                          .vUp,
        "v-sit cross jab":                .vSitJab,
        "bicycle crunches":               .bicycleCrunch,
        "crunches":                       .crunch,
        "straight arm plank":             .straightArmPlank,
        "side plank":                     .sidePlank,
        "hollow body hold":               .hollowBodyHold,
        "cable pallof press":             .pallofPress,
        "pallof press":                   .pallofPress,
        "dead bug":                       .hollowBodyHold,
        "bird dog":                       .supermanHold,

        // — Full body
        "burpees":                        .burpee,
        "burpee":                         .burpee,
        "box jumps":                      .boxJump,
        "kettlebell swings":              .kettlebellSwing,
        "snatch":                         .snatch,
        "clean and jerk":                 .cleanAndJerk,
        "kettlebell windmill":            .kettlebellWindmill,
        "farmer's walk":                  .farmersWalk,
        "farmers walk":                   .farmersWalk,
        "suitcase carry":                 .suitcaseCarry,
        "bottoms-up kettlebell walk":     .bottomsUpKBWalk,
        "mountain climbers":              .mountainClimber,
        "rowing machine":                 .rowingMachine,
    ]

    static func kind(forExerciseName name: String) -> ExerciseIllustrationKind? {
        nameToKind[normalize(name)]
    }

    @inline(__always)
    private static func normalize(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}

// MARK: - Renderable canvas view

/// Renders any illustration into an arbitrary frame. Uses a normalized 64×64
/// drawing space: the Canvas closure pre-translates and scales so all draw
/// functions can use 0…64 coordinates regardless of the rendered size.
struct IllustrationCanvas: View {
    let kind: ExerciseIllustrationKind
    let tint: Color

    /// Fixed inset between badge edge and the working drawing area.
    /// All drawing functions assume a `Coord.canvas` × `Coord.canvas` space
    /// (52 × 52 by construction). Visual breathing-room at small sizes is
    /// handled by the badge's outer corner radius, not by varying this inset.
    static let inset: CGFloat = 6

    var body: some View {
        Canvas { ctx, size in
            // Square-fit: scale so 64×64 logical fits inside the smaller dimension.
            let target = min(size.width, size.height)
            let scale = target / 64.0
            // Center inside the available rect.
            ctx.translateBy(
                x: (size.width  - 64 * scale) / 2,
                y: (size.height - 64 * scale) / 2
            )
            ctx.scaleBy(x: scale, y: scale)
            // Inset by 6 so drawings target a 52×52 working canvas (Coord.canvas).
            ctx.translateBy(x: Self.inset, y: Self.inset)
            kind.draw(in: &ctx, tint: tint)
        }
    }
}

// MARK: - Coordinate helpers
//
// All draw functions operate on a 52×52 working canvas after the
// IllustrationCanvas translates by the fixed inset. Coordinates use the
// origin at top-left, x grows right, y grows down. Use these helpers to
// keep proportions consistent across the catalog.

enum Coord {
    /// Working canvas size after the IllustrationCanvas inset.
    static let canvas: CGFloat = 52
    /// Geometric center.
    static let center = CGPoint(x: canvas / 2, y: canvas / 2)
    /// Top edge of the working canvas.
    static let top: CGFloat = 0
    /// Bottom edge.
    static let bottom: CGFloat = canvas
    /// Standard floor reference line (where feet rest).
    static let floor: CGFloat = 49
    /// X-coordinate of the canvas left margin.
    static let leftMargin: CGFloat = 4
    /// X-coordinate of the canvas right margin.
    static let rightMargin: CGFloat = 48
    /// Default head radius.
    static let headRadius: CGFloat = 3
    /// Default joint dot radius.
    static let jointRadius: CGFloat = 1.6
}

// MARK: - Drawing primitives
//
// Reusable building blocks. Every illustration function should compose these
// rather than computing paths from scratch — that's what enforces visual
// consistency across all 118 exercises.

extension GraphicsContext {

    /// Stroke a line with the body stroke width (2.4) using `tint`.
    mutating func bodyLine(from a: CGPoint, to b: CGPoint, tint: Color) {
        var p = Path()
        p.move(to: a)
        p.addLine(to: b)
        stroke(p, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.body,
                                  lineCap: .round, lineJoin: .round))
    }

    /// Stroke a polyline (jointed limb) with body stroke and round joints.
    mutating func bodyPolyline(_ points: [CGPoint], tint: Color) {
        guard points.count >= 2 else { return }
        var p = Path()
        p.move(to: points[0])
        for pt in points.dropFirst() { p.addLine(to: pt) }
        stroke(p, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.body,
                                  lineCap: .round, lineJoin: .round))
    }

    /// Stroke an arc (used for curved torso, bent figures).
    mutating func bodyArc(center: CGPoint, radius: CGFloat,
                          start: Angle, end: Angle, tint: Color) {
        var p = Path()
        p.addArc(center: center, radius: radius,
                 startAngle: start, endAngle: end, clockwise: false)
        stroke(p, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.body,
                                  lineCap: .round, lineJoin: .round))
    }

    /// Filled head circle at `center`, default Ø 6 (proportions per spec).
    mutating func head(center: CGPoint, radius: CGFloat = 3, tint: Color) {
        let rect = CGRect(x: center.x - radius, y: center.y - radius,
                          width: radius * 2, height: radius * 2)
        fill(Path(ellipseIn: rect), with: .color(tint))
    }

    /// Filled joint circle at a bend point. Default radius 1.6.
    mutating func joint(at p: CGPoint, radius: CGFloat = 1.6, tint: Color) {
        let rect = CGRect(x: p.x - radius, y: p.y - radius,
                          width: radius * 2, height: radius * 2)
        fill(Path(ellipseIn: rect), with: .color(tint))
    }

    /// A horizontal barbell: a line with a 6×6 plate at each end.
    /// `center` is the bar's midpoint; `length` is bar length not including plates.
    /// Spec §3.3 prescribes 36pt at native 64×64 (≈29 in this 52 working canvas).
    /// `plateTint` defaults to the same color as the bar; pass a paler tone
    /// (e.g. `tint.opacity(0.7)`) if a hierarchy between bar and plates helps.
    mutating func barbell(center: CGPoint,
                          length: CGFloat = 28,
                          tint: Color,
                          plateTint: Color? = nil) {
        let halfL = length / 2
        let leftEnd  = CGPoint(x: center.x - halfL, y: center.y)
        let rightEnd = CGPoint(x: center.x + halfL, y: center.y)

        // Bar
        var bar = Path()
        bar.move(to: leftEnd); bar.addLine(to: rightEnd)
        stroke(bar, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round, lineJoin: .round))

        // Plates (rounded squares centered on bar tips)
        let plateSize: CGFloat = 6
        let resolvedPlateTint = plateTint ?? tint
        for end in [leftEnd, rightEnd] {
            let r = CGRect(x: end.x - plateSize / 2,
                           y: end.y - plateSize / 2,
                           width: plateSize, height: plateSize)
            fill(Path(roundedRect: r, cornerRadius: 1.2), with: .color(resolvedPlateTint))
        }
    }

    /// A horizontal dumbbell drawn at `center` (single dumbbell). Use twice
    /// for a pair when both arms are visible. Spec §3.3 prescribes ~16pt at
    /// native 64×64 (≈13 in this 52 working canvas).
    mutating func dumbbell(center: CGPoint, length: CGFloat = 13, tint: Color) {
        let halfL = length / 2
        let leftEnd  = CGPoint(x: center.x - halfL, y: center.y)
        let rightEnd = CGPoint(x: center.x + halfL, y: center.y)

        var bar = Path()
        bar.move(to: leftEnd); bar.addLine(to: rightEnd)
        stroke(bar, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round, lineJoin: .round))

        let plateSize: CGFloat = 5
        for end in [leftEnd, rightEnd] {
            let r = CGRect(x: end.x - plateSize / 2,
                           y: end.y - plateSize / 2,
                           width: plateSize, height: plateSize)
            fill(Path(roundedRect: r, cornerRadius: 1), with: .color(tint))
        }
    }

    /// A horizontal bench: a slim rounded rectangle.
    mutating func bench(center: CGPoint, length: CGFloat, thickness: CGFloat = 3, tint: Color) {
        let r = CGRect(x: center.x - length / 2,
                       y: center.y - thickness / 2,
                       width: length, height: thickness)
        fill(Path(roundedRect: r, cornerRadius: 1.2), with: .color(tint))
    }

    /// A horizontal floor / bar reference line at a given y.
    mutating func floorLine(y: CGFloat, fromX: CGFloat = 4, toX: CGFloat = 48, tint: Color) {
        var p = Path()
        p.move(to: CGPoint(x: fromX, y: y))
        p.addLine(to: CGPoint(x: toX, y: y))
        stroke(p, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
    }

    /// A horizontal pull-up bar at the top of the canvas.
    mutating func pullUpBar(y: CGFloat = 6, tint: Color) {
        var p = Path()
        p.move(to: CGPoint(x: 4, y: y))
        p.addLine(to: CGPoint(x: 48, y: y))
        stroke(p, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))
        // Mounting attachments
        var attach = Path()
        attach.move(to: CGPoint(x: 8, y: y - 2)); attach.addLine(to: CGPoint(x: 8, y: y))
        attach.move(to: CGPoint(x: 44, y: y - 2)); attach.addLine(to: CGPoint(x: 44, y: y))
        stroke(attach, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
    }

    /// A cable handle (small filled circle at the line's end).
    mutating func cableHandle(at p: CGPoint, tint: Color) {
        let r: CGFloat = 1.8
        fill(
            Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
            with: .color(tint)
        )
    }
}

// MARK: - Wave-1 reference illustrations
//
// These five illustrations live in their own files (ChestIllustrations.swift,
// BackIllustrations.swift, etc.) and are forward-declared here only via
// the switch in ExerciseIllustrationKind.draw(in:tint:).
//
// Wave-1 archetype illustrations live in FallbackIllustrations.swift.

// MARK: 5.1 Arms
//
//  ArmIllustrations.swift
//  Fitness tracker
//
//  Bespoke illustrations for arm (bicep + tricep) exercises. Wave 3.
//


// MARK: - Local helpers
//
// A small vertical-dumbbell helper, kept fileprivate to avoid leaking into
// the global namespace (mirrors the pattern in ShoulderIllustrations.swift).

fileprivate func drawVerticalDumbbellArm(ctx: inout GraphicsContext,
                                         center: CGPoint,
                                         tint: Color) {
    let half: CGFloat = 4
    var path = Path()
    path.move(to: CGPoint(x: center.x, y: center.y - half))
    path.addLine(to: CGPoint(x: center.x, y: center.y + half))
    ctx.stroke(path, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    let plateW: CGFloat = 5
    let plateH: CGFloat = 2.4
    for offset in [-half, half] {
        let r = CGRect(x: center.x - plateW / 2,
                       y: center.y + offset - plateH / 2,
                       width: plateW, height: plateH)
        ctx.fill(Path(roundedRect: r, cornerRadius: 0.6), with: .color(tint))
    }
}

/// Front-view standing scaffold reused across the arm catalog. Mirrors the
/// scaffold used in ShoulderIllustrations.swift but kept local so this file
/// stays self-contained.
fileprivate struct ArmStandingFront {
    let head: CGPoint
    let lShoulder: CGPoint
    let rShoulder: CGPoint
    let shoulderMid: CGPoint
    let hip: CGPoint
}

fileprivate func drawArmStandingFront(ctx: inout GraphicsContext,
                                      tint: Color) -> ArmStandingFront {
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    let head        = CGPoint(x: 26, y: 14)
    let lShoulder   = CGPoint(x: 22, y: 21)
    let rShoulder   = CGPoint(x: 30, y: 21)
    let shoulderMid = CGPoint(x: 26, y: 21)
    let hip         = CGPoint(x: 26, y: 32)
    let lKnee       = CGPoint(x: 23, y: 40)
    let rKnee       = CGPoint(x: 29, y: 40)
    let lFoot       = CGPoint(x: 22, y: 48)
    let rFoot       = CGPoint(x: 30, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: shoulderMid, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    return ArmStandingFront(head: head,
                            lShoulder: lShoulder,
                            rShoulder: rShoulder,
                            shoulderMid: shoulderMid,
                            hip: hip)
}

// MARK: - 1. Bicep Curl (Barbell)
//
// Front, standing, both arms in mid-curl. Elbows tucked at sides, forearms
// angled up to chest holding a horizontal barbell.

func drawBicepCurlBarbell(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawArmStandingFront(ctx: &ctx, tint: tint)

    // Elbows tucked at sides (just below shoulder, close to torso)
    let lElbow = CGPoint(x: 21, y: 30)
    let rElbow = CGPoint(x: 31, y: 30)

    // Hands meet at chest height holding the bar
    let lHand = CGPoint(x: 22, y: 24)
    let rHand = CGPoint(x: 30, y: 24)

    ctx.bodyPolyline([kp.lShoulder, lElbow, lHand], tint: tint)
    ctx.bodyPolyline([kp.rShoulder, rElbow, rHand], tint: tint)
    ctx.joint(at: lElbow, tint: tint)
    ctx.joint(at: rElbow, tint: tint)

    // Horizontal barbell across the hands
    ctx.barbell(center: CGPoint(x: 26, y: 24), length: 22, tint: tint)
}

// MARK: - 2. Bicep Curl (Dumbbell, Alternating)
//
// Front, standing. ONE arm fully curled up to shoulder with vertical dumbbell
// at hand; OTHER arm extended down at side with vertical dumbbell.

func drawBicepCurlDumbbellAlt(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawArmStandingFront(ctx: &ctx, tint: tint)

    // Right arm: fully curled — elbow tucked at side, hand up at shoulder
    let rElbow = CGPoint(x: 31, y: 30)
    let rHand  = CGPoint(x: 30, y: 22)
    ctx.bodyPolyline([kp.rShoulder, rElbow, rHand], tint: tint)
    ctx.joint(at: rElbow, tint: tint)
    drawVerticalDumbbellArm(ctx: &ctx, center: rHand, tint: tint)

    // Left arm: extended down at side
    let lHand = CGPoint(x: 21, y: 33)
    ctx.bodyLine(from: kp.lShoulder, to: lHand, tint: tint)
    drawVerticalDumbbellArm(ctx: &ctx, center: lHand, tint: tint)
}

// MARK: - 3. Bicep Curl (Cable)
//
// Front, standing, one arm curling. Cable runs from a low pulley (off-canvas
// bottom-right) up to the working hand.

func drawBicepCurlCable(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawArmStandingFront(ctx: &ctx, tint: tint)

    // Working (right) arm in mid-curl
    let rElbow = CGPoint(x: 31, y: 30)
    let rHand  = CGPoint(x: 30, y: 25)
    ctx.bodyPolyline([kp.rShoulder, rElbow, rHand], tint: tint)
    ctx.joint(at: rElbow, tint: tint)

    // Free (left) arm hangs at side
    let lHand = CGPoint(x: 21, y: 33)
    ctx.bodyLine(from: kp.lShoulder, to: lHand, tint: tint)

    // Cable from low pulley anchor (off-canvas bottom-right) up to working hand
    let anchor = CGPoint(x: 47, y: 47)
    var cable = Path()
    cable.move(to: anchor); cable.addLine(to: rHand)
    ctx.stroke(cable, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
    ctx.cableHandle(at: rHand, tint: tint)

    // Small pulley marker at anchor
    let r = CGRect(x: anchor.x - 1.5, y: anchor.y - 1.5, width: 3, height: 3)
    ctx.fill(Path(ellipseIn: r), with: .color(tint.opacity(0.7)))
}

// MARK: - 4. Hammer Curl
//
// Front, standing, both arms in mid-curl with vertical dumbbells (neutral grip).

func drawHammerCurl(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawArmStandingFront(ctx: &ctx, tint: tint)

    let lElbow = CGPoint(x: 21, y: 30)
    let rElbow = CGPoint(x: 31, y: 30)
    let lHand  = CGPoint(x: 20, y: 24)
    let rHand  = CGPoint(x: 32, y: 24)

    ctx.bodyPolyline([kp.lShoulder, lElbow, lHand], tint: tint)
    ctx.bodyPolyline([kp.rShoulder, rElbow, rHand], tint: tint)
    ctx.joint(at: lElbow, tint: tint)
    ctx.joint(at: rElbow, tint: tint)

    drawVerticalDumbbellArm(ctx: &ctx, center: lHand, tint: tint)
    drawVerticalDumbbellArm(ctx: &ctx, center: rHand, tint: tint)
}

// MARK: - 5. Preacher Curl
//
// Profile, seated on bench. Arm draped over an angled preacher pad (pad goes
// from hip up at ~30°), forearm curling up.

func drawPreacherCurl(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Seat (small bench under lifter)
    ctx.bench(center: CGPoint(x: 14, y: 38), length: 14, thickness: 3, tint: tint.opacity(0.7))

    // Lifter (profile, seated, facing right)
    let head     = CGPoint(x: 12, y: 17)
    let shoulder = CGPoint(x: 14, y: 23)
    let hip      = CGPoint(x: 14, y: 36)
    let knee     = CGPoint(x: 22, y: 42)
    let foot     = CGPoint(x: 26, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Preacher pad: angled line from near hip up at ~30° to the right
    let padBase = CGPoint(x: 20, y: 36)
    let padTop  = CGPoint(x: 38, y: 26)
    var pad = Path()
    pad.move(to: padBase); pad.addLine(to: padTop)
    ctx.stroke(pad, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))
    // Pad upright support
    ctx.bodyLine(from: padBase, to: CGPoint(x: padBase.x, y: 48), tint: tint.opacity(0.55))

    // Upper arm draped along pad (shoulder → elbow at top of pad)
    let elbow = padTop
    ctx.bodyLine(from: shoulder, to: elbow, tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Forearm curling UP from elbow toward chest/face
    let hand = CGPoint(x: 30, y: 16)
    ctx.bodyLine(from: elbow, to: hand, tint: tint)

    // Small dumbbell at hand
    ctx.dumbbell(center: CGPoint(x: 30, y: 14), length: 11, tint: tint)
}

// MARK: - 6. Concentration Curl
//
// Profile, seated on bench. Elbow rests on inner thigh; dumbbell curling up.

func drawConcentrationCurl(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Bench under seated lifter
    ctx.bench(center: CGPoint(x: 26, y: 38), length: 24, thickness: 3, tint: tint.opacity(0.7))

    // Lifter seated, leaning slightly forward (profile, facing right)
    let head     = CGPoint(x: 18, y: 16)
    let shoulder = CGPoint(x: 20, y: 22)
    let hip      = CGPoint(x: 22, y: 36)
    let knee     = CGPoint(x: 34, y: 42)
    let foot     = CGPoint(x: 40, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Working arm: shoulder → elbow resting on inner thigh → hand curled up
    let elbow = CGPoint(x: 28, y: 38)
    let hand  = CGPoint(x: 26, y: 24)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Dumbbell at hand
    ctx.dumbbell(center: CGPoint(x: 26, y: 22), length: 11, tint: tint)
}

// MARK: - 7. Tricep Pushdown (Cable Bar)
//
// Profile, standing. Elbow tucked tight at side; forearm pushing DOWN from
// near-90° flexion to extension at hip height. Cable runs UP from the bar
// off-canvas-top.

func drawTricepPushdown(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Profile keypoints (subject facing right)
    let foot     = CGPoint(x: 22, y: 48)
    let toe      = CGPoint(x: 28, y: 48)
    let knee     = CGPoint(x: 25, y: 38)
    let hip      = CGPoint(x: 24, y: 30)
    let shoulder = CGPoint(x: 23, y: 20)
    let head     = CGPoint(x: 23, y: 14)

    ctx.bodyLine(from: foot, to: toe, tint: tint)
    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arm: elbow tucked at side, forearm pushed down to bar at hip height.
    let elbow = CGPoint(x: 28, y: 24)
    let hand  = CGPoint(x: 28, y: 32)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Horizontal cable bar at the hand
    var bar = Path()
    bar.move(to: CGPoint(x: 24, y: 32))
    bar.addLine(to: CGPoint(x: 34, y: 32))
    ctx.stroke(bar, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Cable goes UP from bar center, off-canvas-top
    var cable = Path()
    cable.move(to: CGPoint(x: 29, y: 32)); cable.addLine(to: CGPoint(x: 29, y: 2))
    ctx.stroke(cable, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}

// MARK: - 8. Tricep Pushdown (Rope Cable)
//
// Same profile pose as drawTricepPushdown but with a rope handle: two
// short parallel strands ending in tied ends below the hand.

func drawTricepPushdownCable(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    let foot     = CGPoint(x: 22, y: 48)
    let toe      = CGPoint(x: 28, y: 48)
    let knee     = CGPoint(x: 25, y: 38)
    let hip      = CGPoint(x: 24, y: 30)
    let shoulder = CGPoint(x: 23, y: 20)
    let head     = CGPoint(x: 23, y: 14)

    ctx.bodyLine(from: foot, to: toe, tint: tint)
    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    let elbow = CGPoint(x: 28, y: 24)
    let hand  = CGPoint(x: 28, y: 32)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Rope tails extending below hand (two short parallel lines).
    var rope = Path()
    rope.move(to: CGPoint(x: 27, y: 32)); rope.addLine(to: CGPoint(x: 26, y: 38))
    rope.move(to: CGPoint(x: 29, y: 32)); rope.addLine(to: CGPoint(x: 30, y: 38))
    ctx.stroke(rope, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Cable goes UP from hand, off-canvas-top.
    var cable = Path()
    cable.move(to: CGPoint(x: 28, y: 32)); cable.addLine(to: CGPoint(x: 28, y: 2))
    ctx.stroke(cable, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}

// MARK: - 9. Skullcrushers
//
// Profile, lying supine on bench. Upper arms vertical; forearms bent back so
// barbell is near the forehead.

func drawSkullcrushers(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor + 1, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)
    ctx.bench(center: CGPoint(x: 26, y: 40), length: 30, thickness: 3, tint: tint)

    // Lifter supine (head left, feet right)
    let head     = CGPoint(x: 11, y: 33)
    let shoulder = CGPoint(x: 16, y: 35)
    let hip      = CGPoint(x: 33, y: 35)
    let knee     = CGPoint(x: 36, y: 41)
    let foot     = CGPoint(x: 38, y: 49)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)

    // Upper arm vertical: shoulder up to elbow over chest
    let elbow = CGPoint(x: 16, y: 22)
    ctx.bodyLine(from: shoulder, to: elbow, tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Forearm bent back toward forehead (left, where head is)
    let hand = CGPoint(x: 11, y: 26)
    ctx.bodyLine(from: elbow, to: hand, tint: tint)

    // Barbell near forehead
    ctx.barbell(center: CGPoint(x: 11, y: 24), length: 20, tint: tint)
}

// MARK: - 10. Close-Grip Bench Press
//
// Profile, supine on bench. Elbows tucked CLOSE to torso (not flared like
// regular bench), barbell pressed straight up.

func drawCloseGripBench(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor + 1, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)
    ctx.bench(center: CGPoint(x: 26, y: 40), length: 30, thickness: 3, tint: tint)

    // Lifter supine (head left, feet right)
    let head     = CGPoint(x: 11, y: 33)
    let shoulder = CGPoint(x: 16, y: 35)
    let hip      = CGPoint(x: 33, y: 35)
    let knee     = CGPoint(x: 36, y: 41)
    let foot     = CGPoint(x: 38, y: 49)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)

    // Arm pressed up. Elbow stays close to torso (just above the body line)
    // rather than flaring out — i.e. the upper arm runs nearly along the torso
    // before the forearm extends straight up.
    let elbow = CGPoint(x: 20, y: 30)
    let hand  = CGPoint(x: 22, y: 19)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Barbell at lockout
    ctx.barbell(center: CGPoint(x: 22, y: 19), length: 22, tint: tint)
}

// MARK: - 11. Tricep Extension (Cable, Overhead Rope)
//
// Profile, standing. Both arms overhead extending, holding rope behind head/neck
// (cable from below). Rope shown as small parallel lines below the hands.

func drawTricepExtensionCable(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Profile keypoints (subject facing right)
    let foot     = CGPoint(x: 22, y: 48)
    let knee     = CGPoint(x: 23, y: 39)
    let hip      = CGPoint(x: 22, y: 30)
    let shoulder = CGPoint(x: 22, y: 19)

    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 22, y: 13), radius: Coord.headRadius, tint: tint)

    // Both arms overhead extended (in profile they overlap → single arm).
    // Hands held just above the head.
    let hand = CGPoint(x: 22, y: 7)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)

    // Small parallel rope strands BELOW the hand (the rope dangles below the
    // grip toward the cable origin)
    var rope = Path()
    rope.move(to: CGPoint(x: 20, y: 7)); rope.addLine(to: CGPoint(x: 19, y: 12))
    rope.move(to: CGPoint(x: 24, y: 7)); rope.addLine(to: CGPoint(x: 25, y: 12))
    ctx.stroke(rope, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Cable from below up to the rope (off-canvas at bottom)
    var cable = Path()
    cable.move(to: CGPoint(x: 36, y: 49)); cable.addLine(to: CGPoint(x: 22, y: 7))
    ctx.stroke(cable, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}

// MARK: - 12. Tricep Kickback
//
// Profile, bent over at hip ~45°, upper arm horizontal, forearm extending back
// behind the torso holding a dumbbell.

func drawTricepKickback(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Subject facing right but bent forward at hip (~45°)
    let foot     = CGPoint(x: 28, y: 48)
    let knee     = CGPoint(x: 28, y: 39)
    let hip      = CGPoint(x: 28, y: 30)
    let shoulder = CGPoint(x: 14, y: 22)
    let head     = CGPoint(x: 9, y: 19)

    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    // Bent torso: hip → shoulder along ~45° angle
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Upper arm horizontal: shoulder → elbow back along torso line
    let elbow = CGPoint(x: 24, y: 24)
    // Forearm extending back behind torso (kickback — arm extended)
    let hand  = CGPoint(x: 36, y: 22)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Dumbbell at the extended hand
    ctx.dumbbell(center: CGPoint(x: 40, y: 22), length: 11, tint: tint)
}

// MARK: - 13. Dips
//
// Front view. Body suspended between two parallel bars (vertical lines at
// x=12 and x=40, each ending at y=10 with a small horizontal cap). Arms
// straight, body lowered slightly, knees bent up behind.

func drawDips(ctx: inout GraphicsContext, tint: Color) {

    // Two parallel bars: vertical posts ending at the top with a small cap.
    var bars = Path()
    // Left bar
    bars.move(to: CGPoint(x: 12, y: 49)); bars.addLine(to: CGPoint(x: 12, y: 10))
    bars.move(to: CGPoint(x: 9,  y: 10)); bars.addLine(to: CGPoint(x: 15, y: 10))
    // Right bar
    bars.move(to: CGPoint(x: 40, y: 49)); bars.addLine(to: CGPoint(x: 40, y: 10))
    bars.move(to: CGPoint(x: 37, y: 10)); bars.addLine(to: CGPoint(x: 43, y: 10))
    ctx.stroke(bars, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Figure (front), suspended between bars. Arms straight to grip points.
    let head      = CGPoint(x: 26, y: 16)
    let lShoulder = CGPoint(x: 22, y: 22)
    let rShoulder = CGPoint(x: 30, y: 22)
    let hip       = CGPoint(x: 26, y: 32)
    // Knees bent up behind body
    let lKnee     = CGPoint(x: 22, y: 38)
    let rKnee     = CGPoint(x: 30, y: 38)
    let lFoot     = CGPoint(x: 19, y: 33)
    let rFoot     = CGPoint(x: 33, y: 33)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: CGPoint(x: 26, y: 22), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    // Straight arms: shoulder up to grip on the bar caps (y=10)
    ctx.bodyLine(from: lShoulder, to: CGPoint(x: 12, y: 10), tint: tint)
    ctx.bodyLine(from: rShoulder, to: CGPoint(x: 40, y: 10), tint: tint)
}

// MARK: - 14. Bench Dips
//
// Profile. Hands on bench behind body, legs extended forward on floor, body
// lowered with elbows bent.

func drawBenchDips(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Bench behind the lifter (left side), at y=36
    ctx.bench(center: CGPoint(x: 12, y: 36), length: 14, thickness: 3, tint: tint)
    // Bench leg
    ctx.bodyLine(from: CGPoint(x: 12, y: 38), to: CGPoint(x: 12, y: 48), tint: tint.opacity(0.7))

    // Lifter (profile, facing right). Hips lowered between bench and floor.
    let head     = CGPoint(x: 22, y: 22)
    let shoulder = CGPoint(x: 22, y: 28)
    let hip      = CGPoint(x: 26, y: 38)
    let knee     = CGPoint(x: 36, y: 42)
    let foot     = CGPoint(x: 44, y: 47)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Arm bent: shoulder → elbow (back, up high) → hand on bench
    let elbow = CGPoint(x: 18, y: 26)
    let hand  = CGPoint(x: 12, y: 35)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)
}

// MARK: - 15. Pelican Curl
//
// Front, body suspended on rings/bar. Hands above shoulders, mid-curl
// position. High horizontal bar at y=8; both hands grip then arms curling.

func drawPelicanCurl(ctx: inout GraphicsContext, tint: Color) {

    // High horizontal bar at y=8
    var bar = Path()
    bar.move(to: CGPoint(x: 4, y: 8)); bar.addLine(to: CGPoint(x: 48, y: 8))
    ctx.stroke(bar, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))
    // Mounting attachments
    var attach = Path()
    attach.move(to: CGPoint(x: 8,  y: 6)); attach.addLine(to: CGPoint(x: 8,  y: 8))
    attach.move(to: CGPoint(x: 44, y: 6)); attach.addLine(to: CGPoint(x: 44, y: 8))
    ctx.stroke(attach, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))

    // Suspended figure: hands grip the bar; arms in a mid-curl bend (elbows
    // wide, shoulders below hands).
    let lHand     = CGPoint(x: 18, y: 8)
    let rHand     = CGPoint(x: 34, y: 8)
    let lElbow    = CGPoint(x: 14, y: 16)
    let rElbow    = CGPoint(x: 38, y: 16)
    let lShoulder = CGPoint(x: 22, y: 22)
    let rShoulder = CGPoint(x: 30, y: 22)
    let hip       = CGPoint(x: 26, y: 34)
    let lKnee     = CGPoint(x: 22, y: 42)
    let rKnee     = CGPoint(x: 30, y: 42)
    let lFoot     = CGPoint(x: 22, y: 48)
    let rFoot     = CGPoint(x: 30, y: 48)

    // Arms: shoulder → elbow → hand on bar (mid-curl bend)
    ctx.bodyPolyline([lShoulder, lElbow, lHand], tint: tint)
    ctx.bodyPolyline([rShoulder, rElbow, rHand], tint: tint)
    ctx.joint(at: lElbow, tint: tint)
    ctx.joint(at: rElbow, tint: tint)

    // Shoulder line + joints
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)

    // Head between/below shoulders
    ctx.head(center: CGPoint(x: 26, y: 16), radius: Coord.headRadius, tint: tint)

    // Torso + legs
    ctx.bodyLine(from: CGPoint(x: 26, y: 22), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)
}

// MARK: - 16. Tiger Bend Hold
//
// Profile. Forearms touching the floor (similar to forearm plank) but body
// curled forward in a tighter arch — head closer to forearms.

func drawTigerBendHold(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    // Forearms flat on floor (left). Elbow under shoulder, hand forward.
    let elbow = CGPoint(x: 14, y: 46)
    let hand  = CGPoint(x: 22, y: 46)

    var forearm = Path()
    forearm.move(to: elbow); forearm.addLine(to: hand)
    ctx.stroke(forearm, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.body,
                                  lineCap: .round, lineJoin: .round))
    ctx.joint(at: elbow, tint: tint)
    ctx.joint(at: hand, tint: tint)

    // Tight arched body: shoulder above elbow, hips raised forward, head
    // lowered toward the forearms (tighter arch than a forearm plank).
    let shoulder = CGPoint(x: 14, y: 36)
    let hip      = CGPoint(x: 26, y: 24)
    let knee     = CGPoint(x: 38, y: 34)
    let foot     = CGPoint(x: 44, y: 46)

    // Upper arm: shoulder down to elbow
    ctx.bodyLine(from: shoulder, to: elbow, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Torso arches up to high hip
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Legs from hip down to floor
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Head: pulled in close to forearms (tight arch — head near hand level)
    ctx.head(center: CGPoint(x: 18, y: 40), radius: Coord.headRadius, tint: tint)
}

// MARK: - 17. Bicep Curl Iso (Held Position)
//
// Front, standing. Both arms in mid-curl held position. Same pose as
// drawBicepCurlBarbell but with no barbell.

func drawBicepCurlIso(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawArmStandingFront(ctx: &ctx, tint: tint)

    let lElbow = CGPoint(x: 21, y: 30)
    let rElbow = CGPoint(x: 31, y: 30)
    let lHand  = CGPoint(x: 22, y: 24)
    let rHand  = CGPoint(x: 30, y: 24)

    ctx.bodyPolyline([kp.lShoulder, lElbow, lHand], tint: tint)
    ctx.bodyPolyline([kp.rShoulder, rElbow, rHand], tint: tint)
    ctx.joint(at: lElbow, tint: tint)
    ctx.joint(at: rElbow, tint: tint)

    // Hold ticks at the hands (isometric, no weights)
    var holdMarks = Path()
    holdMarks.move(to: CGPoint(x: lHand.x - 2, y: lHand.y - 2))
    holdMarks.addLine(to: CGPoint(x: lHand.x - 2, y: lHand.y + 2))
    holdMarks.move(to: CGPoint(x: rHand.x + 2, y: rHand.y - 2))
    holdMarks.addLine(to: CGPoint(x: rHand.x + 2, y: rHand.y + 2))
    ctx.stroke(holdMarks, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}

// MARK: - 18. Tricep Extension Iso (Overhead Hold)
//
// Profile, standing. Both arms extended overhead together; hands holding (or
// touching) above the head. Iso hold — no weight.

func drawTricepExtensionIso(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Profile keypoints (subject facing right)
    let foot     = CGPoint(x: 22, y: 48)
    let knee     = CGPoint(x: 23, y: 39)
    let hip      = CGPoint(x: 22, y: 30)
    let shoulder = CGPoint(x: 22, y: 19)

    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 22, y: 13), radius: Coord.headRadius, tint: tint)

    // Both arms overhead together (in profile the two arms overlap → single
    // line up to a held hand position above the head).
    let hand = CGPoint(x: 22, y: 7)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)

    // Iso hold mark: short horizontal tick at the hand
    var holdMarks = Path()
    holdMarks.move(to: CGPoint(x: hand.x - 3, y: hand.y))
    holdMarks.addLine(to: CGPoint(x: hand.x + 3, y: hand.y))
    ctx.stroke(holdMarks, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}

// MARK: - 19. Fingertip Push-Up Hold
//
// Profile, top-of-pushup pose with arms straight; hands shown as tiny dots at
// the fingertips (joint radius 1.2 instead of 1.6 to suggest fingertips).

func drawFingertipPushUpHold(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    // Body line (top of pushup)
    let shoulder = CGPoint(x: 14, y: 28)
    let hip      = CGPoint(x: 30, y: 28)
    let ankle    = CGPoint(x: 46, y: 28)
    ctx.bodyPolyline([shoulder, hip, ankle], tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 11, y: 24), radius: Coord.headRadius, tint: tint)

    // Straight arm: shoulder down to fingertip on floor
    let fingertip = CGPoint(x: 14, y: 46)
    ctx.bodyLine(from: shoulder, to: fingertip, tint: tint)

    // Fingertip dot — smaller than a normal joint to suggest just the tips
    ctx.joint(at: fingertip, radius: 1.2, tint: tint)

    // Foot wedge on floor
    var foot = Path()
    foot.move(to: ankle)
    foot.addLine(to: CGPoint(x: ankle.x + 3, y: 46))
    foot.addLine(to: CGPoint(x: ankle.x - 1, y: 46))
    foot.closeSubpath()
    ctx.fill(foot, with: .color(tint))
}

// MARK: 5.2 Back
//
//  BackIllustrations.swift
//  Fitness tracker
//
//  Bespoke illustrations for back exercises. Wave 1 reference: Pull-Ups.
//  Wave 3 fills the rest of the back catalog using this style template.
//


// MARK: - Reference: Pull-Ups (Bodyweight)
//
// Front view, hanging from bar, mid-pull (chin near bar). Two parallel arms
// reach up to grip the bar; torso vertical; legs together with slight forward
// drift to convey hang dynamics.

func drawPullUpsBodyweight(ctx: inout GraphicsContext, tint: Color) {

    // Pull-up bar across the top (uses default y per framework helper)
    ctx.pullUpBar(tint: tint)

    // Hand grips on the bar
    let leftGrip  = CGPoint(x: 18, y: 6)
    let rightGrip = CGPoint(x: 34, y: 6)

    // Shoulders below bar (chin-over-bar position implies head at bar level,
    // shoulders slightly below)
    let leftShoulder  = CGPoint(x: 21, y: 17)
    let rightShoulder = CGPoint(x: 31, y: 17)

    // Arms — slight outward angle from shoulder up to grip
    ctx.bodyPolyline([leftShoulder,  leftGrip],  tint: tint)
    ctx.bodyPolyline([rightShoulder, rightGrip], tint: tint)

    // Joints
    ctx.joint(at: leftShoulder,  tint: tint)
    ctx.joint(at: rightShoulder, tint: tint)

    // Implicit shoulder line for torso top
    ctx.bodyLine(from: leftShoulder, to: rightShoulder, tint: tint)

    // Head: between shoulders, chin near bar
    ctx.head(center: CGPoint(x: 26, y: 11), radius: Coord.headRadius, tint: tint)

    // Torso midline
    let shoulderMid = CGPoint(x: 26, y: 17)
    let hip         = CGPoint(x: 26, y: 32)
    ctx.bodyLine(from: shoulderMid, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Legs hanging together with slight forward bend
    let leftKnee  = CGPoint(x: 23, y: 41)
    let rightKnee = CGPoint(x: 29, y: 41)
    let leftFoot  = CGPoint(x: 22, y: 49)
    let rightFoot = CGPoint(x: 30, y: 49)
    ctx.bodyPolyline([hip, leftKnee,  leftFoot],  tint: tint)
    ctx.bodyPolyline([hip, rightKnee, rightFoot], tint: tint)
    ctx.joint(at: leftKnee,  tint: tint)
    ctx.joint(at: rightKnee, tint: tint)
}

// MARK: - Wave 3: Barbell Deadlift (Lockout)
//
// Profile view, lockout position: bar held at hip level, body upright,
// shoulders pulled back, knees soft, bar across the front of thighs.

func drawDeadliftBarbell(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Profile keypoints (subject facing right)
    let foot     = CGPoint(x: 22, y: 48)
    let ankle    = CGPoint(x: 24, y: 46)
    let knee     = CGPoint(x: 25, y: 38)
    let hip      = CGPoint(x: 24, y: 30)
    let shoulder = CGPoint(x: 23, y: 18)
    let head     = CGPoint(x: 23, y: 13)

    // Foot detail (heel + toe)
    ctx.bodyLine(from: foot, to: CGPoint(x: 28, y: 48), tint: tint)

    // Lower leg + thigh
    ctx.bodyPolyline([ankle, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)

    // Torso (upright)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arm hanging straight down to bar at hip level
    let hand = CGPoint(x: 27, y: 30)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)

    // Barbell at hip level, in front of body
    ctx.barbell(center: CGPoint(x: 30, y: 30), length: 24, tint: tint)
}

// MARK: - Wave 3: Bent-Over Barbell Row
//
// Profile view, torso bent ~45° forward at hip, knees soft, barbell pulled
// up to belly height (mid-row).

func drawRowBarbellBentOver(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Profile keypoints (subject facing right, torso hinged forward)
    let foot     = CGPoint(x: 18, y: 48)
    let ankle    = CGPoint(x: 20, y: 46)
    let knee     = CGPoint(x: 22, y: 39)
    let hip      = CGPoint(x: 20, y: 31)
    // Bent torso: shoulder shifts forward (right) and up — ~45° hinge
    let shoulder = CGPoint(x: 33, y: 22)
    let head     = CGPoint(x: 38, y: 19)

    // Foot
    ctx.bodyLine(from: foot, to: CGPoint(x: 24, y: 48), tint: tint)

    // Legs
    ctx.bodyPolyline([ankle, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)

    // Bent torso
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arm: shoulder → elbow → bar (pulled up to belly)
    let elbow = CGPoint(x: 36, y: 29)
    let hand  = CGPoint(x: 32, y: 32)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Barbell at belly height (in front, under torso)
    ctx.barbell(center: CGPoint(x: 30, y: 33), length: 22, tint: tint)
}

// MARK: - Wave 3: T-Bar Row
//
// Profile view, one end of bar pivoted on floor, other end loaded with
// plate; lifter straddles bar bent over, pulling handle to chest.

func drawRowTBar(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Pivot end of T-bar on floor (left side)
    let pivot = CGPoint(x: 6, y: 47)
    let barEnd = CGPoint(x: 32, y: 34) // loaded end, pulled up to chest

    // T-bar shaft (equipment stroke)
    var shaft = Path()
    shaft.move(to: pivot)
    shaft.addLine(to: barEnd)
    ctx.stroke(shaft, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round, lineJoin: .round))

    // Plate at the loaded end
    let plateSize: CGFloat = 6
    let plateRect = CGRect(x: barEnd.x - plateSize / 2,
                           y: barEnd.y - plateSize / 2,
                           width: plateSize, height: plateSize)
    ctx.fill(Path(roundedRect: plateRect, cornerRadius: 1.2), with: .color(tint))

    // Lifter — standing astride bar, bent forward
    let foot     = CGPoint(x: 26, y: 48)
    let ankle    = CGPoint(x: 28, y: 46)
    let knee     = CGPoint(x: 32, y: 40)
    let hip      = CGPoint(x: 28, y: 32)
    let shoulder = CGPoint(x: 38, y: 22)
    let head     = CGPoint(x: 43, y: 19)

    // Foot
    ctx.bodyLine(from: foot, to: CGPoint(x: 32, y: 48), tint: tint)

    // Legs
    ctx.bodyPolyline([ankle, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)

    // Bent torso
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arm pulling handle to chest
    let elbow = CGPoint(x: 40, y: 29)
    ctx.bodyPolyline([shoulder, elbow, barEnd], tint: tint)
    ctx.joint(at: elbow, tint: tint)
}

// MARK: - Wave 3: Seal Row / Pendlay Row
//
// Profile view, lifter lies chest-down on a high bench; arms hang down
// then pull bar up toward bench underside.

func drawRowSeal(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // High bench (raised so arms can hang)
    ctx.bench(center: CGPoint(x: 26, y: 28), length: 36, thickness: 3, tint: tint)

    // Bench supports (legs)
    var supports = Path()
    supports.move(to: CGPoint(x: 12, y: 30)); supports.addLine(to: CGPoint(x: 12, y: 47))
    supports.move(to: CGPoint(x: 40, y: 30)); supports.addLine(to: CGPoint(x: 40, y: 47))
    ctx.stroke(supports, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Lifter — face-down on bench, head left, feet right
    let head     = CGPoint(x: 10, y: 24)
    let shoulder = CGPoint(x: 15, y: 25)
    let hip      = CGPoint(x: 32, y: 25)
    let knee     = CGPoint(x: 40, y: 25)
    let foot     = CGPoint(x: 46, y: 25)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyPolyline([shoulder, hip, knee, foot], tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)

    // Arm hanging from edge of bench, pulling bar up toward bench underside
    let elbow = CGPoint(x: 18, y: 34)
    let hand  = CGPoint(x: 20, y: 38)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Barbell pulled up under bench
    ctx.barbell(center: CGPoint(x: 22, y: 39), length: 22, tint: tint)
}

// MARK: - Wave 3: Dumbbell Row (One-Arm)
//
// Profile view, one knee + one hand on bench, opposite arm pulling
// dumbbell up beside torso.

func drawRowDumbbell(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Bench (lifter braces on it)
    ctx.bench(center: CGPoint(x: 14, y: 35), length: 18, thickness: 3, tint: tint)

    // Lifter: torso parallel to floor over bench, working side facing right
    let head     = CGPoint(x: 10, y: 28)
    let shoulder = CGPoint(x: 16, y: 30)
    let hip      = CGPoint(x: 30, y: 30)
    // Bracing arm + bracing knee on bench (left/inside)
    let braceElbow = CGPoint(x: 16, y: 35)
    // Standing leg (right side)
    let knee     = CGPoint(x: 34, y: 40)
    let foot     = CGPoint(x: 36, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Bracing arm down to bench
    ctx.bodyLine(from: shoulder, to: braceElbow, tint: tint)

    // Standing leg
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.bodyLine(from: foot, to: CGPoint(x: 40, y: 48), tint: tint)

    // Bracing knee on bench (small stub from hip down to bench)
    ctx.bodyLine(from: hip, to: CGPoint(x: 24, y: 34), tint: tint)

    // Working arm pulling dumbbell up beside torso
    // Working shoulder = same as shoulder; elbow drawn higher (pulled up)
    let workElbow = CGPoint(x: 22, y: 25)
    let workHand  = CGPoint(x: 24, y: 32)
    ctx.bodyPolyline([shoulder, workElbow, workHand], tint: tint)
    ctx.joint(at: workElbow, tint: tint)

    // Dumbbell at hand
    ctx.dumbbell(center: workHand, tint: tint)
}

// MARK: - Wave 3: Cable Lat Pulldown
//
// Front view, seated, both arms reaching up wide to a bar overhead with
// cable running up to a pulley.

func drawLatPulldown(ctx: inout GraphicsContext, tint: Color) {

    // Overhead bar (pulldown bar) — wider grip than pull-up bar
    var bar = Path()
    bar.move(to: CGPoint(x: 10, y: 6))
    bar.addLine(to: CGPoint(x: 42, y: 6))
    ctx.stroke(bar, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Cable from bar center up to pulley housing (off-canvas implied)
    var cable = Path()
    cable.move(to: CGPoint(x: 26, y: 6))
    cable.addLine(to: CGPoint(x: 26, y: 2))
    ctx.stroke(cable, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))

    // Hand grips on the bar
    let leftGrip  = CGPoint(x: 14, y: 6)
    let rightGrip = CGPoint(x: 38, y: 6)

    // Seated figure (front view)
    let leftShoulder  = CGPoint(x: 22, y: 24)
    let rightShoulder = CGPoint(x: 30, y: 24)
    let head          = CGPoint(x: 26, y: 18)

    // Arms angled outward and up to grips
    ctx.bodyPolyline([leftShoulder, leftGrip],  tint: tint)
    ctx.bodyPolyline([rightShoulder, rightGrip], tint: tint)
    ctx.joint(at: leftShoulder,  tint: tint)
    ctx.joint(at: rightShoulder, tint: tint)
    ctx.bodyLine(from: leftShoulder, to: rightShoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Torso midline
    let hip = CGPoint(x: 26, y: 36)
    ctx.bodyLine(from: CGPoint(x: 26, y: 24), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Seated thighs — horizontal (knees forward out of plane, but in front
    // view we draw thighs splayed slightly outward, then lower legs down)
    let leftKnee  = CGPoint(x: 20, y: 40)
    let rightKnee = CGPoint(x: 32, y: 40)
    let leftFoot  = CGPoint(x: 19, y: 48)
    let rightFoot = CGPoint(x: 33, y: 48)
    ctx.bodyPolyline([hip, leftKnee, leftFoot], tint: tint)
    ctx.bodyPolyline([hip, rightKnee, rightFoot], tint: tint)
    ctx.joint(at: leftKnee, tint: tint)
    ctx.joint(at: rightKnee, tint: tint)

    // Seat pad below hips
    ctx.bench(center: CGPoint(x: 26, y: 38), length: 14, thickness: 2, tint: tint)
}

// MARK: - Wave 3: Seated Cable Row
//
// Profile view, seated on low bench, cable runs from low pulley (left)
// to handle at belly; arms pulled to belly with elbows back.

func drawRowCableSeated(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Low pulley point on the left (small attachment to floor)
    let pulley = CGPoint(x: 6, y: 42)
    var anchor = Path()
    anchor.move(to: CGPoint(x: 6, y: 42)); anchor.addLine(to: CGPoint(x: 6, y: 47))
    ctx.stroke(anchor, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))

    // Lifter (subject facing left toward pulley)
    let head     = CGPoint(x: 30, y: 18)
    let shoulder = CGPoint(x: 30, y: 24)
    let hip      = CGPoint(x: 30, y: 34)
    let knee     = CGPoint(x: 22, y: 36)
    let ankle    = CGPoint(x: 14, y: 40)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Legs extended forward (toward pulley)
    ctx.bodyPolyline([hip, knee, ankle], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Seat under hips
    ctx.bench(center: CGPoint(x: 32, y: 37), length: 12, thickness: 2, tint: tint)

    // Arm: shoulder → elbow (drawn back) → handle at belly
    let elbow = CGPoint(x: 33, y: 27)
    let hand  = CGPoint(x: 26, y: 30)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Cable from pulley to handle
    var cable = Path()
    cable.move(to: pulley)
    cable.addLine(to: hand)
    ctx.stroke(cable, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
    ctx.cableHandle(at: hand, tint: tint)
}

// MARK: - Wave 3: Machine Row
//
// Profile view, seated at chest-supported row machine: chest pad in front,
// seat below, handles pulled back toward torso.

func drawRowMachine(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Machine frame: vertical post + chest pad (in front of lifter)
    var frame = Path()
    frame.move(to: CGPoint(x: 14, y: 47)); frame.addLine(to: CGPoint(x: 14, y: 18))
    frame.addLine(to: CGPoint(x: 22, y: 18))
    ctx.stroke(frame, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round, lineJoin: .round))

    // Chest pad (vertical pad)
    let padRect = CGRect(x: 18, y: 22, width: 3, height: 12)
    ctx.fill(Path(roundedRect: padRect, cornerRadius: 1), with: .color(tint))

    // Seat
    ctx.bench(center: CGPoint(x: 28, y: 38), length: 14, thickness: 2, tint: tint)

    // Lifter (subject facing left, chest braced against pad)
    let head     = CGPoint(x: 30, y: 19)
    let shoulder = CGPoint(x: 28, y: 25)
    let hip      = CGPoint(x: 30, y: 35)
    let knee     = CGPoint(x: 38, y: 39)
    let foot     = CGPoint(x: 44, y: 47)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Leg
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Arm: shoulder → elbow (pulled back) → handle (at side of chest pad)
    let elbow = CGPoint(x: 33, y: 26)
    let hand  = CGPoint(x: 26, y: 28)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Machine handle
    ctx.cableHandle(at: hand, tint: tint)
}

// MARK: - Wave 3: Chin-Ups (Bodyweight, Underhand Grip)
//
// Front view; identical body shape to pull-ups but underhand grip cue is
// shown by hands rotated inward (grips closer + small inward palm dots).

func drawChinUpsBodyweight(ctx: inout GraphicsContext, tint: Color) {

    // Pull-up bar
    ctx.pullUpBar(tint: tint)

    // Underhand grip — narrower than pull-ups
    let leftGrip  = CGPoint(x: 21, y: 6)
    let rightGrip = CGPoint(x: 31, y: 6)

    // Palm cue (small filled dots just under bar at grip points indicating
    // supinated grip — palms facing lifter)
    ctx.joint(at: CGPoint(x: leftGrip.x,  y: 8.5), radius: 1.2, tint: tint)
    ctx.joint(at: CGPoint(x: rightGrip.x, y: 8.5), radius: 1.2, tint: tint)

    // Shoulders below bar
    let leftShoulder  = CGPoint(x: 22, y: 17)
    let rightShoulder = CGPoint(x: 30, y: 17)

    // Arms — narrow, slight inward angle from shoulder up to grip
    ctx.bodyPolyline([leftShoulder,  leftGrip],  tint: tint)
    ctx.bodyPolyline([rightShoulder, rightGrip], tint: tint)
    ctx.joint(at: leftShoulder,  tint: tint)
    ctx.joint(at: rightShoulder, tint: tint)

    // Shoulder line
    ctx.bodyLine(from: leftShoulder, to: rightShoulder, tint: tint)

    // Head — chin-over-bar position
    ctx.head(center: CGPoint(x: 26, y: 11), radius: Coord.headRadius, tint: tint)

    // Torso
    let shoulderMid = CGPoint(x: 26, y: 17)
    let hip         = CGPoint(x: 26, y: 32)
    ctx.bodyLine(from: shoulderMid, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Legs hanging together
    let leftKnee  = CGPoint(x: 23, y: 41)
    let rightKnee = CGPoint(x: 29, y: 41)
    let leftFoot  = CGPoint(x: 22, y: 49)
    let rightFoot = CGPoint(x: 30, y: 49)
    ctx.bodyPolyline([hip, leftKnee,  leftFoot],  tint: tint)
    ctx.bodyPolyline([hip, rightKnee, rightFoot], tint: tint)
    ctx.joint(at: leftKnee,  tint: tint)
    ctx.joint(at: rightKnee, tint: tint)
}

// MARK: - Wave 3: Inverted Bodyweight Row
//
// Profile view, body inclined under a low bar, feet on floor, arms pulling
// chest up toward bar (mid-row position).

func drawRowInverted(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Low horizontal bar (~mid-canvas height)
    var bar = Path()
    bar.move(to: CGPoint(x: 8,  y: 22))
    bar.addLine(to: CGPoint(x: 44, y: 22))
    ctx.stroke(bar, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))
    // Bar uprights
    var posts = Path()
    posts.move(to: CGPoint(x: 8, y: 22)); posts.addLine(to: CGPoint(x: 8, y: 47))
    posts.move(to: CGPoint(x: 44, y: 22)); posts.addLine(to: CGPoint(x: 44, y: 47))
    ctx.stroke(posts, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))

    // Lifter inclined: feet at right on floor, body up at left toward bar
    let foot     = CGPoint(x: 44, y: 47)
    let knee     = CGPoint(x: 40, y: 38)
    let hip      = CGPoint(x: 32, y: 32)
    let shoulder = CGPoint(x: 20, y: 28)
    let head     = CGPoint(x: 14, y: 26)

    // Body line inclined
    ctx.bodyPolyline([foot, knee, hip, shoulder], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arm reaching up to bar (mid-row, elbow bent back)
    let elbow = CGPoint(x: 22, y: 22)
    let hand  = CGPoint(x: 20, y: 22)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)
}

// MARK: - Wave 3: Back Extensions
//
// Profile view, lifter on 45° hyperextension bench, body lifted to neutral
// (or slightly past), legs locked behind pads.

func drawBackExtensions(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Hyperextension bench: a 45° pad + foot platform.
    // Pad: rounded rectangle from lower-right (hip support) up to mid-left.
    var pad = Path()
    pad.move(to: CGPoint(x: 32, y: 36))
    pad.addLine(to: CGPoint(x: 18, y: 30))
    ctx.stroke(pad, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Bench frame (foot platform / vertical post)
    var frame = Path()
    frame.move(to: CGPoint(x: 36, y: 47)); frame.addLine(to: CGPoint(x: 36, y: 38))
    frame.move(to: CGPoint(x: 30, y: 47)); frame.addLine(to: CGPoint(x: 32, y: 36))
    ctx.stroke(frame, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Ankle pads (small dots above foot platform)
    ctx.joint(at: CGPoint(x: 33, y: 40), radius: 1.6, tint: tint)

    // Lifter (subject facing left, body lifted level)
    let foot     = CGPoint(x: 38, y: 41)
    let knee     = CGPoint(x: 34, y: 36)
    let hip      = CGPoint(x: 28, y: 30)
    let shoulder = CGPoint(x: 14, y: 24)
    let head     = CGPoint(x: 9,  y: 22)

    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)

    // Torso lifted (slightly above horizontal, hyperextension peak)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms crossed at chest (small line near shoulder)
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 18, y: 28), tint: tint)
}

// MARK: - Wave 3: Superman Hold
//
// Profile view, lifter face-down on floor, arms extended forward and
// legs lifted off floor in arched "superman" position.

func drawSupermanHold(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Body arched: head up-left, hips at center (lowest point near floor),
    // feet up-right.
    let handTip  = CGPoint(x: 6,  y: 26)
    let elbow    = CGPoint(x: 11, y: 30)
    let shoulder = CGPoint(x: 17, y: 33)
    let hip      = CGPoint(x: 28, y: 38)
    let knee     = CGPoint(x: 38, y: 35)
    let foot     = CGPoint(x: 46, y: 30)

    // Arm extended forward
    ctx.bodyPolyline([handTip, elbow, shoulder], tint: tint)
    ctx.joint(at: elbow,    tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Torso (arched)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Legs lifted (arched up)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Head — above shoulder, looking forward
    ctx.head(center: CGPoint(x: 18, y: 27), radius: Coord.headRadius, tint: tint)
}

// MARK: - Wave 3: Dead Hang
//
// Front view, hanging from bar with arms straight down, full body relaxed
// in vertical line.

func drawDeadHang(ctx: inout GraphicsContext, tint: Color) {

    // Pull-up bar
    ctx.pullUpBar(tint: tint)

    // Grips on bar (shoulder-width)
    let leftGrip  = CGPoint(x: 22, y: 6)
    let rightGrip = CGPoint(x: 30, y: 6)

    // Shoulders directly below grips (arms fully extended, straight down)
    let leftShoulder  = CGPoint(x: 22, y: 18)
    let rightShoulder = CGPoint(x: 30, y: 18)

    // Straight arms
    ctx.bodyLine(from: leftShoulder,  to: leftGrip,  tint: tint)
    ctx.bodyLine(from: rightShoulder, to: rightGrip, tint: tint)
    ctx.joint(at: leftShoulder,  tint: tint)
    ctx.joint(at: rightShoulder, tint: tint)

    // Shoulder line
    ctx.bodyLine(from: leftShoulder, to: rightShoulder, tint: tint)

    // Head — below the bar (not chin-over-bar; arms are extended overhead)
    ctx.head(center: CGPoint(x: 26, y: 23), radius: Coord.headRadius, tint: tint)

    // Torso midline
    let shoulderMid = CGPoint(x: 26, y: 18)
    let hip         = CGPoint(x: 26, y: 36)
    ctx.bodyLine(from: shoulderMid, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Legs hanging straight down
    let leftKnee  = CGPoint(x: 24, y: 43)
    let rightKnee = CGPoint(x: 28, y: 43)
    let leftFoot  = CGPoint(x: 24, y: 49)
    let rightFoot = CGPoint(x: 28, y: 49)
    ctx.bodyPolyline([hip, leftKnee,  leftFoot],  tint: tint)
    ctx.bodyPolyline([hip, rightKnee, rightFoot], tint: tint)
    ctx.joint(at: leftKnee,  tint: tint)
    ctx.joint(at: rightKnee, tint: tint)
}

// MARK: - Wave 3: Flexed-Arm Hang
//
// Front view, isometric chin-over-bar position (top of pull-up held).
// Bent elbows visible; chin level with bar.

func drawFlexedArmHang(ctx: inout GraphicsContext, tint: Color) {

    // Pull-up bar
    ctx.pullUpBar(tint: tint)

    // Grips on bar
    let leftGrip  = CGPoint(x: 19, y: 6)
    let rightGrip = CGPoint(x: 33, y: 6)

    // Bent elbows beside head (top of pull-up)
    let leftElbow  = CGPoint(x: 17, y: 14)
    let rightElbow = CGPoint(x: 35, y: 14)

    // Shoulders below elbows
    let leftShoulder  = CGPoint(x: 22, y: 18)
    let rightShoulder = CGPoint(x: 30, y: 18)

    // Bent arms: shoulder → elbow → grip
    ctx.bodyPolyline([leftShoulder,  leftElbow,  leftGrip],  tint: tint)
    ctx.bodyPolyline([rightShoulder, rightElbow, rightGrip], tint: tint)
    ctx.joint(at: leftElbow,  tint: tint)
    ctx.joint(at: rightElbow, tint: tint)
    ctx.joint(at: leftShoulder,  tint: tint)
    ctx.joint(at: rightShoulder, tint: tint)

    // Shoulder line
    ctx.bodyLine(from: leftShoulder, to: rightShoulder, tint: tint)

    // Head — chin-over-bar
    ctx.head(center: CGPoint(x: 26, y: 11), radius: Coord.headRadius, tint: tint)

    // Torso
    let shoulderMid = CGPoint(x: 26, y: 18)
    let hip         = CGPoint(x: 26, y: 33)
    ctx.bodyLine(from: shoulderMid, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Legs hanging together
    let leftKnee  = CGPoint(x: 23, y: 41)
    let rightKnee = CGPoint(x: 29, y: 41)
    let leftFoot  = CGPoint(x: 22, y: 49)
    let rightFoot = CGPoint(x: 30, y: 49)
    ctx.bodyPolyline([hip, leftKnee,  leftFoot],  tint: tint)
    ctx.bodyPolyline([hip, rightKnee, rightFoot], tint: tint)
    ctx.joint(at: leftKnee,  tint: tint)
    ctx.joint(at: rightKnee, tint: tint)
}

// MARK: - Wave 3: Batwing Hold
//
// Profile view, mid-row isometric: lifter bent forward holding dumbbells
// at top of row position (elbows pulled back and high, retracted scapulae).

func drawBatwingHold(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Profile keypoints (subject facing right, hinged forward)
    let foot     = CGPoint(x: 18, y: 48)
    let ankle    = CGPoint(x: 20, y: 46)
    let knee     = CGPoint(x: 22, y: 39)
    let hip      = CGPoint(x: 20, y: 31)
    let shoulder = CGPoint(x: 33, y: 22)
    let head     = CGPoint(x: 38, y: 19)

    // Foot
    ctx.bodyLine(from: foot, to: CGPoint(x: 24, y: 48), tint: tint)

    // Legs
    ctx.bodyPolyline([ankle, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)

    // Bent torso
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arm pulled into hard "batwing" — elbow high and back, hand at hip
    let elbow = CGPoint(x: 38, y: 18)
    let hand  = CGPoint(x: 30, y: 26)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Dumbbell at hand (held statically)
    ctx.dumbbell(center: hand, tint: tint)
}

// MARK: 5.3 Chest
//
//  ChestIllustrations.swift
//  Fitness tracker
//
//  Bespoke illustrations for chest exercises. Drawing functions take a
//  GraphicsContext pre-scaled to a 52×52 canvas (post-inset) — see
//  IllustrationFramework.swift for the contract.
//
//  Wave 1 reference: Bench Press (Barbell). Wave 3 fills the rest of the
//  chest catalog using this as the style template.
//


// MARK: - Reference: Bench Press (Barbell)
//
// Profile view, supine on bench, barbell pressed up at lockout (arms
// extended). Floor → bench → body laid horizontal → arms straight up →
// barbell across top.

func drawBenchPressBarbell(ctx: inout GraphicsContext, tint: Color) {

    // Floor reference (faint)
    ctx.floorLine(y: Coord.floor + 1, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Bench: rounded rectangle below body
    ctx.bench(center: CGPoint(x: 26, y: 40),
              length: 30, thickness: 3,
              tint: tint)

    // Lifter — head left, feet right, lying supine
    let head      = CGPoint(x: 11, y: 33)
    let shoulder  = CGPoint(x: 16, y: 35)
    let chestMid  = CGPoint(x: 22, y: 35)
    let hip       = CGPoint(x: 33, y: 35)
    let knee      = CGPoint(x: 36, y: 41)
    let foot      = CGPoint(x: 38, y: 49)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Body line (shoulder → hip)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)

    // Joint dots at shoulder, hip, knee
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.joint(at: knee,     tint: tint)

    // Right leg: hip → knee → foot (bent, foot on floor)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)

    // Arms — pressed straight up at lockout (no elbow bend per spec §3.4).
    let barGrip = CGPoint(x: chestMid.x, y: 19)
    ctx.bodyLine(from: shoulder, to: barGrip, tint: tint)

    // Barbell across the top (over chest)
    ctx.barbell(center: CGPoint(x: chestMid.x, y: 19),
                length: 28,
                tint: tint)
}

// MARK: - Bench Press (Dumbbell)
//
// Profile, supine on bench, a dumbbell pressed straight up over each shoulder
// at lockout. We see both dumbbells stacked in profile, so a single horizontal
// dumbbell at the lockout height communicates the pose.

func drawBenchPressDumbbell(ctx: inout GraphicsContext, tint: Color) {

    // Floor + bench
    ctx.floorLine(y: Coord.floor + 1, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)
    ctx.bench(center: CGPoint(x: 26, y: 40), length: 30, thickness: 3, tint: tint)

    // Lifter (head left, feet right)
    let head     = CGPoint(x: 11, y: 33)
    let shoulder = CGPoint(x: 16, y: 35)
    let chestMid = CGPoint(x: 22, y: 35)
    let hip      = CGPoint(x: 33, y: 35)
    let knee     = CGPoint(x: 36, y: 41)
    let foot     = CGPoint(x: 38, y: 49)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.joint(at: knee,     tint: tint)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)

    // Arm pressed up
    let hand = CGPoint(x: chestMid.x, y: 21)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)

    // Single dumbbell drawn horizontally at the hand (in profile, both
    // dumbbells stack into one silhouette).
    ctx.dumbbell(center: CGPoint(x: chestMid.x, y: 19), length: 13, tint: tint)
}

// MARK: - Incline Press (Barbell)
//
// Profile, bench inclined ~30° (head end higher than feet end), barbell pressed
// up. Body sits along an upward-sloped bench; arms extend roughly perpendicular
// to the bench plane to a barbell over the chest.

func drawInclinePressBarbell(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor + 1, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Inclined bench: a sloped rectangle from low-right to high-left.
    // Two parallel lines suggest the bench surface; head end (left) higher.
    let benchHeadEnd = CGPoint(x: 9,  y: 28)
    let benchFootEnd = CGPoint(x: 39, y: 44)
    var seat = Path()
    seat.move(to: benchHeadEnd); seat.addLine(to: benchFootEnd)
    ctx.stroke(seat, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))
    // Bench support leg
    ctx.bodyLine(from: CGPoint(x: 36, y: 44), to: CGPoint(x: 36, y: 49), tint: tint.opacity(0.7))

    // Lifter along the bench (head upper-left, hips/feet lower-right)
    let head     = CGPoint(x: 11, y: 23)
    let shoulder = CGPoint(x: 15, y: 28)
    let hip      = CGPoint(x: 28, y: 35)
    let knee     = CGPoint(x: 35, y: 39)
    let foot     = CGPoint(x: 40, y: 41)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)

    // Arm extends upward perpendicular-ish to bench plane → bar over upper chest
    let barCenter = CGPoint(x: 21, y: 14)
    ctx.bodyLine(from: shoulder, to: barCenter, tint: tint)
    ctx.barbell(center: barCenter, length: 24, tint: tint)
}

// MARK: - Incline Press (Dumbbell)
//
// Profile, inclined bench, dumbbell pressed up. Same pose as the incline
// barbell but with a dumbbell at the hand instead of a long bar.

func drawInclinePressDumbbell(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor + 1, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Inclined bench (head end raised on left)
    let benchHeadEnd = CGPoint(x: 9,  y: 28)
    let benchFootEnd = CGPoint(x: 39, y: 44)
    var seat = Path()
    seat.move(to: benchHeadEnd); seat.addLine(to: benchFootEnd)
    ctx.stroke(seat, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))
    ctx.bodyLine(from: CGPoint(x: 36, y: 44), to: CGPoint(x: 36, y: 49), tint: tint.opacity(0.7))

    let head     = CGPoint(x: 11, y: 23)
    let shoulder = CGPoint(x: 15, y: 28)
    let hip      = CGPoint(x: 28, y: 35)
    let knee     = CGPoint(x: 35, y: 39)
    let foot     = CGPoint(x: 40, y: 41)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)

    // Arm + dumbbell at lockout
    let hand = CGPoint(x: 21, y: 16)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)
    ctx.dumbbell(center: CGPoint(x: 21, y: 14), length: 13, tint: tint)
}

// MARK: - Decline Press (Dumbbell)
//
// Profile, declined bench (head end LOWER than feet end), dumbbell pressed up.
// Mirror of the incline: bench slopes downward toward the head.

func drawDeclinePressDumbbell(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor + 1, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Declined bench: head end (left) is LOWER than feet end (right)
    let benchHeadEnd = CGPoint(x: 9,  y: 42)
    let benchFootEnd = CGPoint(x: 39, y: 28)
    var seat = Path()
    seat.move(to: benchHeadEnd); seat.addLine(to: benchFootEnd)
    ctx.stroke(seat, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))
    // Bench leg under head end
    ctx.bodyLine(from: CGPoint(x: 12, y: 42), to: CGPoint(x: 12, y: 49), tint: tint.opacity(0.7))

    // Lifter — head lower-left, hips & legs upper-right (knees hooked over pad)
    let head     = CGPoint(x: 11, y: 38)
    let shoulder = CGPoint(x: 15, y: 38)
    let hip      = CGPoint(x: 28, y: 32)
    let knee     = CGPoint(x: 36, y: 28)
    let foot     = CGPoint(x: 41, y: 32)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: knee, tint: tint)
    // Knees bent over the high end of the bench
    ctx.bodyPolyline([hip, knee, foot], tint: tint)

    // Arms pressed straight up from the (lower) shoulder → dumbbell over chest
    let hand = CGPoint(x: 17, y: 22)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)
    ctx.dumbbell(center: CGPoint(x: 17, y: 20), length: 13, tint: tint)
}

// MARK: - Machine Chest Press
//
// Front view. Seated on a machine, both arms pushed forward (in front view we
// see a foreshortened forearm — render as forearms angled outward to handles
// flanking the torso). A simple seat back and base communicate "machine".

func drawMachineChestPress(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Seat back: a vertical line behind the figure
    var seatBack = Path()
    seatBack.move(to: CGPoint(x: 26, y: 18))
    seatBack.addLine(to: CGPoint(x: 26, y: 42))
    ctx.stroke(seatBack, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))

    // Seat base
    ctx.bodyLine(from: CGPoint(x: 19, y: 42), to: CGPoint(x: 33, y: 42), tint: tint.opacity(0.55))

    // Figure (front)
    let head      = CGPoint(x: 26, y: 14)
    let lShoulder = CGPoint(x: 22, y: 21)
    let rShoulder = CGPoint(x: 30, y: 21)
    let hip       = CGPoint(x: 26, y: 33)
    let lKnee     = CGPoint(x: 22, y: 42)
    let rKnee     = CGPoint(x: 30, y: 42)
    let lFoot     = CGPoint(x: 22, y: 48)
    let rFoot     = CGPoint(x: 30, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: CGPoint(x: 26, y: 21), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    // Arms angled forward+out to handles (in front view: shoulder → elbow → handle)
    let lElbow = CGPoint(x: 17, y: 25)
    let rElbow = CGPoint(x: 35, y: 25)
    let lHandle = CGPoint(x: 9,  y: 23)
    let rHandle = CGPoint(x: 43, y: 23)
    ctx.bodyPolyline([lShoulder, lElbow, lHandle], tint: tint)
    ctx.bodyPolyline([rShoulder, rElbow, rHandle], tint: tint)
    ctx.joint(at: lElbow, tint: tint)
    ctx.joint(at: rElbow, tint: tint)

    // Machine handles (small vertical bars)
    var handles = Path()
    handles.move(to: CGPoint(x: 9,  y: 19)); handles.addLine(to: CGPoint(x: 9,  y: 27))
    handles.move(to: CGPoint(x: 43, y: 19)); handles.addLine(to: CGPoint(x: 43, y: 27))
    ctx.stroke(handles, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))
}

// MARK: - Cable Crossover
//
// Front view, figure pulling cables down/in from high pulleys to chest. Two
// faint cables originate at top corners and converge at the hands.

func drawCableCrossover(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // High pulley anchors
    let lAnchor = CGPoint(x: 5,  y: 6)
    let rAnchor = CGPoint(x: 47, y: 6)

    // Figure (front)
    let head      = CGPoint(x: 26, y: 14)
    let lShoulder = CGPoint(x: 22, y: 21)
    let rShoulder = CGPoint(x: 30, y: 21)
    let hip       = CGPoint(x: 26, y: 32)
    let lKnee     = CGPoint(x: 23, y: 40)
    let rKnee     = CGPoint(x: 29, y: 40)
    let lFoot     = CGPoint(x: 22, y: 48)
    let rFoot     = CGPoint(x: 30, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: CGPoint(x: 26, y: 21), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    // Arms swept across the body to hands meeting at chest center
    let lHand = CGPoint(x: 24, y: 26)
    let rHand = CGPoint(x: 28, y: 26)
    let lElbow = CGPoint(x: 17, y: 27)
    let rElbow = CGPoint(x: 35, y: 27)
    ctx.bodyPolyline([lShoulder, lElbow, lHand], tint: tint)
    ctx.bodyPolyline([rShoulder, rElbow, rHand], tint: tint)
    ctx.joint(at: lElbow, tint: tint)
    ctx.joint(at: rElbow, tint: tint)

    // Cables: anchor → hand (faint detail)
    var cables = Path()
    cables.move(to: lAnchor); cables.addLine(to: lHand)
    cables.move(to: rAnchor); cables.addLine(to: rHand)
    ctx.stroke(cables, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
    ctx.cableHandle(at: lHand, tint: tint)
    ctx.cableHandle(at: rHand, tint: tint)
}

// MARK: - Machine Chest Fly (Pec Deck)
//
// Front view. Seated, arms swept together at chest height with elbows bent
// ~90° so forearms are vertical-ish and pads/handles meet near the midline.

func drawMachineChestFly(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Seat back + base (pec deck frame)
    var seat = Path()
    seat.move(to: CGPoint(x: 26, y: 16)); seat.addLine(to: CGPoint(x: 26, y: 42))
    ctx.stroke(seat, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
    ctx.bodyLine(from: CGPoint(x: 19, y: 42), to: CGPoint(x: 33, y: 42), tint: tint.opacity(0.55))

    let head      = CGPoint(x: 26, y: 14)
    let lShoulder = CGPoint(x: 22, y: 21)
    let rShoulder = CGPoint(x: 30, y: 21)
    let hip       = CGPoint(x: 26, y: 33)
    let lKnee     = CGPoint(x: 22, y: 42)
    let rKnee     = CGPoint(x: 30, y: 42)
    let lFoot     = CGPoint(x: 22, y: 48)
    let rFoot     = CGPoint(x: 30, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: CGPoint(x: 26, y: 21), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    // Pec-deck arms: elbows bent 90°, forearms vertical, pads near midline
    let lElbow = CGPoint(x: 18, y: 22)
    let rElbow = CGPoint(x: 34, y: 22)
    let lPad   = CGPoint(x: 22, y: 14)
    let rPad   = CGPoint(x: 30, y: 14)
    ctx.bodyPolyline([lShoulder, lElbow, lPad], tint: tint)
    ctx.bodyPolyline([rShoulder, rElbow, rPad], tint: tint)
    ctx.joint(at: lElbow, tint: tint)
    ctx.joint(at: rElbow, tint: tint)

    // Pad markers (small filled squares)
    for pad in [lPad, rPad] {
        let r = CGRect(x: pad.x - 1.6, y: pad.y - 1.6, width: 3.2, height: 3.2)
        ctx.fill(Path(roundedRect: r, cornerRadius: 0.6), with: .color(tint))
    }
}

// MARK: - Dumbbell Flyes
//
// Profile, lying on bench, arms wide at the bottom of the fly: arms reach
// outward (slightly above horizontal) holding dumbbells with elbows
// near-extended (small bend).

func drawDumbbellFlyes(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor + 1, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)
    ctx.bench(center: CGPoint(x: 26, y: 40), length: 30, thickness: 3, tint: tint)

    // Lifter (head left, feet right, supine)
    let head     = CGPoint(x: 11, y: 33)
    let shoulder = CGPoint(x: 16, y: 35)
    let hip      = CGPoint(x: 33, y: 35)
    let knee     = CGPoint(x: 36, y: 41)
    let foot     = CGPoint(x: 38, y: 49)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.joint(at: knee,     tint: tint)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)

    // Arms wide: shoulder → elbow (bent slightly) → hand at fly bottom
    // In profile, both arms project to the viewer; show one arm reaching
    // forward (toward viewer-right side, i.e. up on canvas) for clarity.
    let elbow = CGPoint(x: 18, y: 26)
    let hand  = CGPoint(x: 22, y: 18)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Dumbbell at hand
    ctx.dumbbell(center: CGPoint(x: 22, y: 16), length: 11, tint: tint)
}

// MARK: - Standard Push-Up
//
// Profile, top of pushup: arms straight, body in a rigid line from shoulders
// through hips to ankles. Hands and toes anchor on the floor.

func drawPushUpStandard(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    // Body line
    let shoulder = CGPoint(x: 14, y: 28)
    let hip      = CGPoint(x: 30, y: 28)
    let ankle    = CGPoint(x: 46, y: 28)
    ctx.bodyPolyline([shoulder, hip, ankle], tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)

    // Head: above shoulder, looking forward
    ctx.head(center: CGPoint(x: 11, y: 24), radius: Coord.headRadius, tint: tint)

    // Straight arm: shoulder down to hand on floor
    let hand = CGPoint(x: 14, y: 46)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)
    ctx.joint(at: hand, tint: tint)

    // Foot wedge on floor
    var foot = Path()
    foot.move(to: ankle)
    foot.addLine(to: CGPoint(x: ankle.x + 3, y: 46))
    foot.addLine(to: CGPoint(x: ankle.x - 1, y: 46))
    foot.closeSubpath()
    ctx.fill(foot, with: .color(tint))
}

// MARK: - Decline Push-Up
//
// Profile, feet elevated on a bench, hands on floor. Body angled head-down.

func drawPushUpDecline(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    // Bench (feet elevated on the right)
    ctx.bench(center: CGPoint(x: 40, y: 32), length: 14, thickness: 3, tint: tint)
    // Bench leg
    ctx.bodyLine(from: CGPoint(x: 40, y: 33), to: CGPoint(x: 40, y: 46), tint: tint.opacity(0.7))

    // Body line: head/shoulders low-left, hips middle, ankles up on bench (right)
    let shoulder = CGPoint(x: 13, y: 32)
    let hip      = CGPoint(x: 28, y: 30)
    let ankle    = CGPoint(x: 42, y: 30)
    ctx.bodyPolyline([shoulder, hip, ankle], tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 10, y: 28), radius: Coord.headRadius, tint: tint)

    // Arm: shoulder → hand on floor
    let hand = CGPoint(x: 13, y: 46)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)
    ctx.joint(at: hand, tint: tint)
}

// MARK: - Diamond Push-Up
//
// Profile, top of pushup with hands very close together directly under the
// chest (the "diamond"). We emphasize this by placing the single visible hand
// well behind the shoulder line so the arm slants backward.

func drawPushUpDiamond(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    let shoulder = CGPoint(x: 14, y: 28)
    let hip      = CGPoint(x: 30, y: 28)
    let ankle    = CGPoint(x: 46, y: 28)
    ctx.bodyPolyline([shoulder, hip, ankle], tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 11, y: 24), radius: Coord.headRadius, tint: tint)

    // Diamond hand: under the chest (below shoulder, slightly forward toward hip)
    let hand = CGPoint(x: 19, y: 46)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)

    // A small diamond shape at the hand to suggest hand-position
    var diamond = Path()
    diamond.move(to: CGPoint(x: hand.x,     y: hand.y - 2))
    diamond.addLine(to: CGPoint(x: hand.x + 2, y: hand.y))
    diamond.addLine(to: CGPoint(x: hand.x,     y: hand.y + 2))
    diamond.addLine(to: CGPoint(x: hand.x - 2, y: hand.y))
    diamond.closeSubpath()
    ctx.stroke(diamond, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round, lineJoin: .round))

    // Foot wedge
    var foot = Path()
    foot.move(to: ankle)
    foot.addLine(to: CGPoint(x: ankle.x + 3, y: 46))
    foot.addLine(to: CGPoint(x: ankle.x - 1, y: 46))
    foot.closeSubpath()
    ctx.fill(foot, with: .color(tint))
}

// MARK: - Archer Push-Up
//
// Profile, one arm extended sideways (locked, supporting weight on the other
// side). The active arm is bent under the chest; the extended arm reaches out
// straight, palm on the floor away from the body.

func drawPushUpArcher(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    let shoulder = CGPoint(x: 16, y: 30)
    let hip      = CGPoint(x: 30, y: 30)
    let ankle    = CGPoint(x: 46, y: 30)
    ctx.bodyPolyline([shoulder, hip, ankle], tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 13, y: 26), radius: Coord.headRadius, tint: tint)

    // Bent (active) arm under shoulder
    let elbow = CGPoint(x: 14, y: 38)
    let hand  = CGPoint(x: 16, y: 46)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Extended arm reaching far to the side (away from torso, palm on floor)
    let extHand = CGPoint(x: 4, y: 46)
    ctx.bodyLine(from: shoulder, to: extHand, tint: tint)

    // Foot wedge
    var foot = Path()
    foot.move(to: ankle)
    foot.addLine(to: CGPoint(x: ankle.x + 3, y: 46))
    foot.addLine(to: CGPoint(x: ankle.x - 1, y: 46))
    foot.closeSubpath()
    ctx.fill(foot, with: .color(tint))
}

// MARK: - Chest Dips
//
// Front view. Figure between two parallel bars, body leaned slightly forward,
// arms straight supporting body weight. Bars flank the figure at hand height.

func drawChestDips(ctx: inout GraphicsContext, tint: Color) {

    // Two parallel bars (vertical posts with horizontal grip end)
    var bars = Path()
    // Left bar: vertical post and horizontal top
    bars.move(to: CGPoint(x: 8,  y: 49)); bars.addLine(to: CGPoint(x: 8,  y: 18))
    bars.move(to: CGPoint(x: 5,  y: 18)); bars.addLine(to: CGPoint(x: 14, y: 18))
    // Right bar
    bars.move(to: CGPoint(x: 44, y: 49)); bars.addLine(to: CGPoint(x: 44, y: 18))
    bars.move(to: CGPoint(x: 38, y: 18)); bars.addLine(to: CGPoint(x: 47, y: 18))
    ctx.stroke(bars, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Figure (front), leaning slightly forward — head dropped forward
    let head      = CGPoint(x: 26, y: 13)
    let lShoulder = CGPoint(x: 22, y: 19)
    let rShoulder = CGPoint(x: 30, y: 19)
    let hip       = CGPoint(x: 26, y: 31)
    let lKnee     = CGPoint(x: 23, y: 40)
    let rKnee     = CGPoint(x: 29, y: 40)
    let lFoot     = CGPoint(x: 22, y: 46)
    let rFoot     = CGPoint(x: 30, y: 46)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: CGPoint(x: 26, y: 19), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    // Legs slightly bent (knees forward of feet for the lean)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    // Straight arms reaching down/out to grip the parallel bars at y=18
    ctx.bodyLine(from: lShoulder, to: CGPoint(x: 8,  y: 18), tint: tint)
    ctx.bodyLine(from: rShoulder, to: CGPoint(x: 44, y: 18), tint: tint)
}

// MARK: - Isometric Chest Squeeze
//
// Front, standing, hands together at chest height (palms pressed). Both arms
// bent ~90° so forearms angle inward to meet at the midline.

func drawIsometricChestSqueeze(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    let head      = CGPoint(x: 26, y: 14)
    let lShoulder = CGPoint(x: 22, y: 21)
    let rShoulder = CGPoint(x: 30, y: 21)
    let hip       = CGPoint(x: 26, y: 32)
    let lKnee     = CGPoint(x: 23, y: 40)
    let rKnee     = CGPoint(x: 29, y: 40)
    let lFoot     = CGPoint(x: 22, y: 48)
    let rFoot     = CGPoint(x: 30, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: CGPoint(x: 26, y: 21), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    // Arms: shoulder → elbow (out and slightly down) → hands together at chest
    let lElbow = CGPoint(x: 17, y: 27)
    let rElbow = CGPoint(x: 35, y: 27)
    let handsCenter = CGPoint(x: 26, y: 25)
    ctx.bodyPolyline([lShoulder, lElbow, handsCenter], tint: tint)
    ctx.bodyPolyline([rShoulder, rElbow, handsCenter], tint: tint)
    ctx.joint(at: lElbow, tint: tint)
    ctx.joint(at: rElbow, tint: tint)

    // Small "press" mark where the palms meet (two short tick marks)
    var press = Path()
    press.move(to: CGPoint(x: 22, y: 25)); press.addLine(to: CGPoint(x: 24, y: 25))
    press.move(to: CGPoint(x: 28, y: 25)); press.addLine(to: CGPoint(x: 30, y: 25))
    ctx.stroke(press, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}

// MARK: - Static Hold Push-Up
//
// Profile, push-up mid-position (arms bent ~90°). A subtle dashed mark beside
// the body conveys the isometric "hold".

func drawStaticHoldPushUp(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    // Body horizontal but lower than top-of-pushup
    let shoulder = CGPoint(x: 14, y: 34)
    let hip      = CGPoint(x: 30, y: 34)
    let ankle    = CGPoint(x: 46, y: 34)
    ctx.bodyPolyline([shoulder, hip, ankle], tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 11, y: 30), radius: Coord.headRadius, tint: tint)

    // Bent arm: shoulder → elbow (back+up) → hand on floor
    let elbow = CGPoint(x: 16, y: 40)
    let hand  = CGPoint(x: 14, y: 46)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)
    ctx.joint(at: hand,  tint: tint)

    // Foot wedge
    var foot = Path()
    foot.move(to: ankle)
    foot.addLine(to: CGPoint(x: ankle.x + 3, y: 46))
    foot.addLine(to: CGPoint(x: ankle.x - 1, y: 46))
    foot.closeSubpath()
    ctx.fill(foot, with: .color(tint))

    // Subtle "hold" indicator: short dashed segment above the back
    var holdMark = Path()
    holdMark.move(to: CGPoint(x: 26, y: 28)); holdMark.addLine(to: CGPoint(x: 28, y: 28))
    holdMark.move(to: CGPoint(x: 30, y: 28)); holdMark.addLine(to: CGPoint(x: 32, y: 28))
    holdMark.move(to: CGPoint(x: 34, y: 28)); holdMark.addLine(to: CGPoint(x: 36, y: 28))
    ctx.stroke(holdMark, with: .color(tint.opacity(0.6)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}

// MARK: 5.4 Core
//
//  CoreIllustrations.swift
//  Fitness tracker
//
//  Bespoke illustrations for core exercises. Wave 1 reference: Forearm Plank.
//  Wave 3 fills the rest using this style template.
//


// MARK: - Reference: Forearm Plank
//
// Profile view, body in a straight horizontal line from shoulders to ankles,
// forearms flat on the floor, head looking forward.

func drawForearmPlank(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    // Forearm flat on floor
    let elbow       = CGPoint(x: 9,  y: 46)
    let handForward = CGPoint(x: 22, y: 46)
    ctx.bodyLine(from: elbow, to: handForward, tint: tint)
    ctx.joint(at: elbow,        tint: tint)
    ctx.joint(at: handForward,  tint: tint)

    // Upper arm: vertical from elbow up to shoulder
    let shoulder = CGPoint(x: 12, y: 36)
    ctx.bodyLine(from: elbow, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head: above and slightly forward of shoulder (looking forward)
    ctx.head(center: CGPoint(x: 9, y: 32), radius: Coord.headRadius, tint: tint)

    // Body line: shoulder → hip → ankle in a STRAIGHT HORIZONTAL line
    let hip   = CGPoint(x: 30, y: 36)
    let ankle = CGPoint(x: 46, y: 36)
    ctx.bodyPolyline([shoulder, hip, ankle], tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Foot detail (small triangle to suggest toes on floor)
    var foot = Path()
    foot.move(to: ankle)
    foot.addLine(to: CGPoint(x: ankle.x + 3, y: 46))
    foot.addLine(to: CGPoint(x: ankle.x - 1, y: 46))
    foot.closeSubpath()
    ctx.fill(foot, with: .color(tint))
}

// MARK: - Wave 3: Cable Crunch
//
// Profile view, kneeling at right side on floor (knees on floor, butt on
// heels), cable runs from upper-left pulley down to hands at face/neck;
// torso crunched forward.

func drawCableCrunch(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // High pulley anchor (upper-left)
    let pulley = CGPoint(x: 6, y: 6)

    // Lifter — kneeling profile (subject facing left toward pulley),
    // butt on heels, torso crunched forward.
    let knee     = CGPoint(x: 32, y: 47)
    let hip      = CGPoint(x: 30, y: 38)
    let shoulder = CGPoint(x: 26, y: 28)
    let head     = CGPoint(x: 22, y: 24)

    // Lower leg flat on floor (from knee back to heel under butt)
    ctx.bodyLine(from: knee, to: CGPoint(x: 38, y: 47), tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Thigh (knee → hip)
    ctx.bodyLine(from: knee, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Crunched torso: hip → shoulder, leaning forward
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms reaching up beside face holding cable handle
    let elbow = CGPoint(x: 22, y: 22)
    let hand  = CGPoint(x: 20, y: 18)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Cable from pulley down to hands
    var cable = Path()
    cable.move(to: pulley)
    cable.addLine(to: hand)
    ctx.stroke(cable, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
    ctx.cableHandle(at: hand, tint: tint)
}

// MARK: - Wave 3: Woodchop
//
// Front view, standing, both arms holding a cable handle and sweeping
// diagonally from high-right to low-left. Body shows a slight twist.

func drawWoodchop(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // High pulley anchor (upper-right)
    let pulley = CGPoint(x: 47, y: 6)

    // Figure (front, slightly twisted left)
    let head      = CGPoint(x: 26, y: 14)
    let lShoulder = CGPoint(x: 21, y: 21)
    let rShoulder = CGPoint(x: 30, y: 21)
    let hip       = CGPoint(x: 26, y: 33)
    let lKnee     = CGPoint(x: 22, y: 41)
    let rKnee     = CGPoint(x: 30, y: 41)
    let lFoot     = CGPoint(x: 21, y: 48)
    let rFoot     = CGPoint(x: 31, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: CGPoint(x: 26, y: 21), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    // Both arms sweeping low-left holding handle together (chop end)
    let hands = CGPoint(x: 12, y: 36)
    ctx.bodyLine(from: lShoulder, to: hands, tint: tint)
    ctx.bodyLine(from: rShoulder, to: hands, tint: tint)

    // Cable from upper-right pulley diagonally down to hands
    var cable = Path()
    cable.move(to: pulley)
    cable.addLine(to: hands)
    ctx.stroke(cable, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
    ctx.cableHandle(at: hands, tint: tint)
}

// MARK: - Wave 3: Decline Sit-Up
//
// Profile, decline bench (head end LOWER on left). Torso curled up to ~45°,
// hands holding a small plate at chest.

func drawDeclineSitUp(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor + 1, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Declined bench: head end (left) LOWER than feet end (right)
    let benchHeadEnd = CGPoint(x: 9,  y: 42)
    let benchFootEnd = CGPoint(x: 39, y: 28)
    var seat = Path()
    seat.move(to: benchHeadEnd); seat.addLine(to: benchFootEnd)
    ctx.stroke(seat, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))
    // Bench leg under low (head) end
    ctx.bodyLine(from: CGPoint(x: 12, y: 42), to: CGPoint(x: 12, y: 49), tint: tint.opacity(0.7))

    // Lifter — hips at high (right) end, knees hooked over pad,
    // torso curled UP to ~45° (shoulders lifted off bench).
    let foot     = CGPoint(x: 41, y: 32)
    let knee     = CGPoint(x: 38, y: 28)
    let hip      = CGPoint(x: 30, y: 32)
    let shoulder = CGPoint(x: 22, y: 30)
    let head     = CGPoint(x: 18, y: 28)

    // Legs (bent over knee pad)
    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Curled torso (hip → shoulder, lifted ~45°)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms holding small plate at chest
    let hand = CGPoint(x: 22, y: 26)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)
    let plateRect = CGRect(x: hand.x - 3, y: hand.y - 2, width: 6, height: 4)
    ctx.fill(Path(roundedRect: plateRect, cornerRadius: 0.8), with: .color(tint))
}

// MARK: - Wave 3: Russian Twist
//
// Profile, seated on floor, knees bent, torso leaned back ~45°,
// both hands together to one side (twisted right).

func drawRussianTwist(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Lifter seated, hips on floor, torso reclined to ~45°
    let hip      = CGPoint(x: 24, y: 38)
    let shoulder = CGPoint(x: 16, y: 26)
    let head     = CGPoint(x: 12, y: 22)

    // Legs: bent knees, feet on floor (heels toward right)
    let knee = CGPoint(x: 34, y: 32)
    let foot = CGPoint(x: 42, y: 47)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Reclined torso
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms together, twisted to side (toward right/feet) at hip-ish height
    let hands = CGPoint(x: 28, y: 30)
    ctx.bodyLine(from: shoulder, to: hands, tint: tint)
    ctx.joint(at: hands, tint: tint)
}

// MARK: - Wave 3: Hanging Leg Raise
//
// Front view, hanging from bar, legs lifted to ~90° (knees straight,
// parallel to floor).

func drawHangingLegRaise(ctx: inout GraphicsContext, tint: Color) {

    // Profile view (sagittal): the leg lift is the icon's identity, so
    // showing it from the side communicates the movement most clearly.
    ctx.pullUpBar(tint: tint)

    // Single grip on the bar (profile shows both hands stacked)
    let grip     = CGPoint(x: 22, y: 6)
    let shoulder = CGPoint(x: 22, y: 18)
    ctx.bodyLine(from: shoulder, to: grip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head just below the bar at shoulder level
    ctx.head(center: CGPoint(x: 26, y: 14), radius: Coord.headRadius, tint: tint)

    // Torso hanging down from shoulder
    let hip = CGPoint(x: 24, y: 32)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Legs lifted to 90° — extending forward (right) at hip level
    let knee = CGPoint(x: 36, y: 32)
    let foot = CGPoint(x: 46, y: 32)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)
}

// MARK: - Wave 3: Lying Leg Raise
//
// Profile, lying flat on back on floor, both legs lifted to ~90° (vertical).

func drawLyingLegRaise(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Lifter — head left, hips right, on back on floor
    let head     = CGPoint(x: 9,  y: 44)
    let shoulder = CGPoint(x: 14, y: 47)
    let hip      = CGPoint(x: 30, y: 47)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Torso flat on floor
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Arms flat alongside torso
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 22, y: 47), tint: tint)

    // Legs lifted vertical (90°) up from hip
    let foot = CGPoint(x: 30, y: 18)
    ctx.bodyLine(from: hip, to: foot, tint: tint)
}

// MARK: - Wave 3: Ab Wheel Rollout
//
// Profile, kneeling at right (knees on floor), arms extended forward-left
// holding a small wheel (filled circle with horizontal handle), body extended.

func drawAbWheelRollout(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Lifter kneeling on right, body extended forward-left
    let knee     = CGPoint(x: 38, y: 47)
    let hip      = CGPoint(x: 36, y: 38)
    let shoulder = CGPoint(x: 26, y: 32)
    let head     = CGPoint(x: 22, y: 30)

    // Lower leg on floor (shin from knee back)
    ctx.bodyLine(from: knee, to: CGPoint(x: 44, y: 47), tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Thigh (knee → hip)
    ctx.bodyLine(from: knee, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Extended torso (hip → shoulder), reaching forward-left
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms extended forward-left to wheel
    let hand = CGPoint(x: 12, y: 44)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)

    // Ab wheel: filled circle with horizontal handle line through it
    let wheelR: CGFloat = 2.5
    let wheelRect = CGRect(x: hand.x - wheelR, y: hand.y - wheelR,
                           width: wheelR * 2, height: wheelR * 2)
    ctx.fill(Path(ellipseIn: wheelRect), with: .color(tint))
    var handle = Path()
    handle.move(to: CGPoint(x: hand.x - 5, y: hand.y))
    handle.addLine(to: CGPoint(x: hand.x + 5, y: hand.y))
    ctx.stroke(handle, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}

// MARK: - Wave 3: V-Up
//
// Profile, lying on floor with V shape: torso lifted at angle from hip,
// legs lifted at angle from hip, hands reaching toward feet.

func drawVUp(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Hip is the pivot (low, near floor); torso and legs both rise to apex.
    let hip      = CGPoint(x: 26, y: 44)
    let shoulder = CGPoint(x: 14, y: 30)
    let head     = CGPoint(x: 11, y: 26)
    let foot     = CGPoint(x: 40, y: 24)

    // Torso (hip → shoulder)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Legs (hip → foot, straight diagonal)
    ctx.bodyLine(from: hip, to: foot, tint: tint)

    // Arms reaching toward feet
    let hand = CGPoint(x: 28, y: 22)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)
}

// MARK: - Wave 3: V-Sit Jab
//
// Profile, V-position similar to vUp but one arm punching forward.

func drawVSitJab(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // V keypoints
    let hip      = CGPoint(x: 24, y: 44)
    let shoulder = CGPoint(x: 14, y: 28)
    let head     = CGPoint(x: 11, y: 24)
    let foot     = CGPoint(x: 42, y: 22)

    // Torso
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Legs
    ctx.bodyLine(from: hip, to: foot, tint: tint)

    // Punching arm forward (toward right, past chest level)
    let punchHand = CGPoint(x: 30, y: 22)
    ctx.bodyLine(from: shoulder, to: punchHand, tint: tint)
    ctx.joint(at: punchHand, tint: tint)
}

// MARK: - Wave 3: Bicycle Crunch
//
// Profile, lying on back, one knee drawn up to opposite elbow,
// other leg extended low.

func drawBicycleCrunch(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Lifter — head left, hips right; shoulders lifted slightly off floor
    let head     = CGPoint(x: 10, y: 38)
    let shoulder = CGPoint(x: 15, y: 41)
    let hip      = CGPoint(x: 30, y: 47)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Torso (slightly lifted from floor)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Drawn-up leg: knee tucked toward chest (high & left of hip)
    let upKnee = CGPoint(x: 24, y: 32)
    let upFoot = CGPoint(x: 30, y: 36)
    ctx.bodyPolyline([hip, upKnee, upFoot], tint: tint)
    ctx.joint(at: upKnee, tint: tint)

    // Extended leg: low, reaching forward (toward right)
    let extFoot = CGPoint(x: 46, y: 44)
    ctx.bodyLine(from: hip, to: extFoot, tint: tint)

    // Opposite elbow reaching up to meet upKnee (twist cue)
    let elbow = CGPoint(x: 20, y: 36)
    let hand  = CGPoint(x: 22, y: 32)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)
}

// MARK: - Wave 3: Crunch
//
// Profile, lying on back, shoulders lifted ~30° off floor, hands behind head.

func drawCrunch(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Lifter — head left, hips right, on back, shoulders lifted slightly
    let head     = CGPoint(x: 12, y: 38)
    let shoulder = CGPoint(x: 17, y: 41)
    let hip      = CGPoint(x: 30, y: 47)

    // Torso (lifted ~30° off floor)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Bent knees, feet on floor
    let knee = CGPoint(x: 38, y: 38)
    let foot = CGPoint(x: 44, y: 47)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms bent behind head (elbow up, hand near head)
    let elbow = CGPoint(x: 14, y: 34)
    let hand  = CGPoint(x: 12, y: 36)
    ctx.bodyPolyline([shoulder, elbow, hand], tint: tint)
    ctx.joint(at: elbow, tint: tint)
}

// MARK: - Wave 3: Straight-Arm Plank
//
// Profile, top-of-pushup hold. Like Forearm Plank but with STRAIGHT arms
// (hands on floor instead of forearms). Shoulder above hand at hand y=46.

func drawStraightArmPlank(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    // Hand on floor and shoulder directly above it
    let hand     = CGPoint(x: 12, y: 46)
    let shoulder = CGPoint(x: 12, y: 30)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hand, tint: tint)

    // Head: above and slightly forward of shoulder
    ctx.head(center: CGPoint(x: 9, y: 26), radius: Coord.headRadius, tint: tint)

    // Body line: shoulder → hip → ankle in a straight horizontal line
    let hip   = CGPoint(x: 30, y: 30)
    let ankle = CGPoint(x: 46, y: 30)
    ctx.bodyPolyline([shoulder, hip, ankle], tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Foot wedge on floor
    var foot = Path()
    foot.move(to: ankle)
    foot.addLine(to: CGPoint(x: ankle.x + 3, y: 46))
    foot.addLine(to: CGPoint(x: ankle.x - 1, y: 46))
    foot.closeSubpath()
    ctx.fill(foot, with: .color(tint))
}

// MARK: - Wave 3: Side Plank
//
// Profile, on one elbow (forearm on floor), body lifted in straight diagonal
// line, top arm reaching up to ceiling.

func drawSidePlank(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    // Forearm on floor (left side, supporting)
    let elbow       = CGPoint(x: 9,  y: 46)
    let handForward = CGPoint(x: 16, y: 46)
    ctx.bodyLine(from: elbow, to: handForward, tint: tint)
    ctx.joint(at: elbow, tint: tint)
    ctx.joint(at: handForward, tint: tint)

    // Upper arm vertical from elbow up to shoulder
    let shoulder = CGPoint(x: 12, y: 32)
    ctx.bodyLine(from: elbow, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head above shoulder
    ctx.head(center: CGPoint(x: 10, y: 26), radius: Coord.headRadius, tint: tint)

    // Body lifted in straight diagonal line: shoulder → hip → ankle
    let hip   = CGPoint(x: 28, y: 38)
    let ankle = CGPoint(x: 46, y: 44)
    ctx.bodyPolyline([shoulder, hip, ankle], tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Top arm reaching up to ceiling
    let topHand = CGPoint(x: 14, y: 14)
    ctx.bodyLine(from: shoulder, to: topHand, tint: tint)

    // Foot wedge on floor
    var foot = Path()
    foot.move(to: ankle)
    foot.addLine(to: CGPoint(x: ankle.x + 3, y: 46))
    foot.addLine(to: CGPoint(x: ankle.x - 1, y: 46))
    foot.closeSubpath()
    ctx.fill(foot, with: .color(tint))
}

// MARK: - Wave 3: Hollow Body Hold
//
// Profile, lying on back, both arms extended overhead (toward left/head end),
// legs lifted slightly, lower back pressed into floor (inverted-banana shape).

func drawHollowBodyHold(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Hips press down to floor; shoulders + feet lifted (banana inverted)
    let head     = CGPoint(x: 12, y: 30)
    let shoulder = CGPoint(x: 17, y: 36)
    let hip      = CGPoint(x: 30, y: 44)
    let foot     = CGPoint(x: 44, y: 36)

    // Torso (shoulder lifted off floor toward head end)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Legs (hip → foot, lifted slightly off floor)
    ctx.bodyLine(from: hip, to: foot, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms extended overhead (past head, toward left edge)
    let hand = CGPoint(x: 6, y: 26)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)
}

// MARK: - Wave 3: Pallof Press
//
// Front view, standing facing viewer, both hands together at chest pressing
// forward straight out. Cable from low-right side pulley behind.

func drawPallofPress(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Figure (front)
    let head      = CGPoint(x: 26, y: 14)
    let lShoulder = CGPoint(x: 22, y: 21)
    let rShoulder = CGPoint(x: 30, y: 21)
    let hip       = CGPoint(x: 26, y: 32)
    let lKnee     = CGPoint(x: 23, y: 40)
    let rKnee     = CGPoint(x: 29, y: 40)
    let lFoot     = CGPoint(x: 22, y: 48)
    let rFoot     = CGPoint(x: 30, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: CGPoint(x: 26, y: 21), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    // Both hands together at chest, pressed straight forward (toward viewer:
    // in front view this reads as hands meeting at midline, just below shoulder
    // line, with arms angled in from each shoulder).
    let hands = CGPoint(x: 26, y: 26)
    let lElbow = CGPoint(x: 23, y: 25)
    let rElbow = CGPoint(x: 29, y: 25)
    ctx.bodyPolyline([lShoulder, lElbow, hands], tint: tint)
    ctx.bodyPolyline([rShoulder, rElbow, hands], tint: tint)
    ctx.joint(at: lElbow, tint: tint)
    ctx.joint(at: rElbow, tint: tint)
    ctx.joint(at: hands, tint: tint)

    // Cable from off-canvas-right at hip height, curving in behind body
    // to the lifter's hands.
    var cable = Path()
    cable.move(to: CGPoint(x: 50, y: 32))
    cable.addQuadCurve(to: hands, control: CGPoint(x: 40, y: 24))
    ctx.stroke(cable, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}

// MARK: 5.5 Full body
//
//  FullBodyIllustrations.swift
//  Fitness tracker
//
//  Bespoke illustrations for full-body / explosive / loaded-carry exercises.
//  Wave 3.
//


// MARK: - Local helpers
//
// Two small helpers are used multiple times in this batch:
//   • drawKettlebell    — small filled rounded body with a thin handle arc
//   • drawMotionArc     — short curved motion line suggesting movement
//
// They live here (file-private) rather than in IllustrationFramework so the
// framework primitive surface stays minimal until other batches need them.

/// Small kettlebell drawn at `center`. A filled rounded shape with a thin handle arc on top.
fileprivate func drawKettlebell(ctx: inout GraphicsContext, center: CGPoint, tint: Color) {
    let body = CGRect(x: center.x - 3.5, y: center.y - 2.5, width: 7, height: 6)
    ctx.fill(Path(roundedRect: body, cornerRadius: 2.5), with: .color(tint))
    var handle = Path()
    handle.addArc(center: CGPoint(x: center.x, y: center.y - 2.5),
                  radius: 2,
                  startAngle: .degrees(200),
                  endAngle: .degrees(340),
                  clockwise: false)
    ctx.stroke(handle, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment, lineCap: .round))
}

/// Short curved motion line (a small arc) at `near`, suggesting movement.
fileprivate func drawMotionArc(ctx: inout GraphicsContext, near: CGPoint, radius: CGFloat = 3, tint: Color) {
    var arc = Path()
    arc.addArc(center: near, radius: radius, startAngle: .degrees(20), endAngle: .degrees(160), clockwise: false)
    ctx.stroke(arc, with: .color(tint.opacity(0.4)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail, lineCap: .round))
}

// MARK: - Burpee
//
// Profile, top of the jump phase: figure airborne with both arms straight up
// overhead. Two small motion arcs below the feet suggest takeoff. Floor at the
// bottom of the canvas.

func drawBurpee(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Airborne figure (feet above floor)
    let foot     = CGPoint(x: 22, y: 38)
    let toe      = CGPoint(x: 28, y: 38)
    let knee     = CGPoint(x: 26, y: 32)
    let hip      = CGPoint(x: 24, y: 24)
    let shoulder = CGPoint(x: 24, y: 14)
    let head     = CGPoint(x: 25, y: 8)

    ctx.bodyLine(from: foot, to: toe, tint: tint)
    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Both arms straight overhead at lockout
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 20, y: 4), tint: tint)
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 30, y: 4), tint: tint)

    // Two motion arcs below feet to suggest jump
    drawMotionArc(ctx: &ctx, near: CGPoint(x: 20, y: 47), radius: 3, tint: tint)
    drawMotionArc(ctx: &ctx, near: CGPoint(x: 30, y: 47), radius: 3, tint: tint)
}

// MARK: - Box Jump
//
// Profile, lifter standing on top of a small box, soft squat-landing pose.
// Floor at y=49, box surface at y=44, feet on box (y=42-43).

func drawBoxJump(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Box (use bench helper as a thicker block)
    ctx.bench(center: CGPoint(x: 28, y: 44), length: 16, thickness: 6, tint: tint.opacity(0.85))

    // Lifter on top of the box, soft squat landing
    let foot     = CGPoint(x: 24, y: 42)
    let toe      = CGPoint(x: 30, y: 42)
    let knee     = CGPoint(x: 30, y: 34)
    let hip      = CGPoint(x: 26, y: 28)
    let shoulder = CGPoint(x: 26, y: 18)
    let head     = CGPoint(x: 26, y: 12)

    ctx.bodyLine(from: foot, to: toe, tint: tint)
    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms forward for balance/landing
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 36, y: 22), tint: tint)
}

// MARK: - Kettlebell Swing
//
// Profile, body slightly hinged at hip, arms extended forward at chest level,
// kettlebell at the end of the arms (mid-swing front position).

func drawKettlebellSwing(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Hinged subject facing right
    let foot     = CGPoint(x: 18, y: 48)
    let toe      = CGPoint(x: 24, y: 48)
    let knee     = CGPoint(x: 22, y: 38)
    let hip      = CGPoint(x: 20, y: 30)
    let shoulder = CGPoint(x: 24, y: 22)
    let head     = CGPoint(x: 26, y: 16)

    ctx.bodyLine(from: foot, to: toe, tint: tint)
    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms extended forward at chest level
    let hands = CGPoint(x: 33, y: 27)
    ctx.bodyLine(from: shoulder, to: hands, tint: tint)

    // Short straight line from hands to kettlebell
    let kbCenter = CGPoint(x: 37, y: 27)
    ctx.bodyLine(from: hands, to: kbCenter, tint: tint)
    drawKettlebell(ctx: &ctx, center: kbCenter, tint: tint)
}

// MARK: - Snatch
//
// Profile, lockout overhead. Wide stance, torso vertical, both arms straight
// up holding a barbell overhead.

func drawSnatch(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Wide stance — feet at the canvas margins (subject squared in profile)
    let lFoot = CGPoint(x: 14, y: 48)
    let lToe  = CGPoint(x: 20, y: 48)
    let rFoot = CGPoint(x: 32, y: 48)
    let rToe  = CGPoint(x: 38, y: 48)

    let lKnee = CGPoint(x: 18, y: 38)
    let rKnee = CGPoint(x: 32, y: 38)
    let hip   = CGPoint(x: 26, y: 30)
    let shoulder = CGPoint(x: 26, y: 18)
    let head     = CGPoint(x: 26, y: 12)

    ctx.bodyLine(from: lFoot, to: lToe, tint: tint)
    ctx.bodyLine(from: rFoot, to: rToe, tint: tint)
    ctx.bodyPolyline([lFoot, lKnee, hip], tint: tint)
    ctx.bodyPolyline([rFoot, rKnee, hip], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)
    ctx.joint(at: hip,   tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Both arms straight up to overhead bar
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 26, y: 6), tint: tint)

    // Barbell overhead
    ctx.barbell(center: CGPoint(x: 26, y: 6), length: 30, tint: tint)
}

// MARK: - Clean and Jerk
//
// Profile, jerk lockout — split stance (one foot forward, one back), bar
// overhead similar to snatch but with the staggered foot position.

func drawCleanAndJerk(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Split stance: front foot at x=22, rear at x=32
    let frontFoot = CGPoint(x: 18, y: 48)
    let frontToe  = CGPoint(x: 24, y: 48)
    let frontKnee = CGPoint(x: 22, y: 40)

    let rearToe   = CGPoint(x: 36, y: 48)
    let rearKnee  = CGPoint(x: 32, y: 42)

    let hip      = CGPoint(x: 26, y: 30)
    let shoulder = CGPoint(x: 26, y: 18)
    let head     = CGPoint(x: 26, y: 12)

    ctx.bodyLine(from: frontFoot, to: frontToe, tint: tint)
    ctx.bodyPolyline([frontFoot, frontKnee, hip], tint: tint)
    ctx.bodyPolyline([rearToe,   rearKnee,  hip], tint: tint)
    ctx.joint(at: frontKnee, tint: tint)
    ctx.joint(at: rearKnee,  tint: tint)
    ctx.joint(at: hip,       tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Both arms straight up
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 26, y: 6), tint: tint)

    // Barbell overhead
    ctx.barbell(center: CGPoint(x: 26, y: 6), length: 30, tint: tint)
}

// MARK: - Kettlebell Windmill
//
// Front view, one arm overhead with kettlebell, other hand reaching to floor,
// torso side-bent.

func drawKettlebellWindmill(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Side-bent figure: head right-of-center, hip lower-right, body angled
    let head      = CGPoint(x: 30, y: 16)
    let rShoulder = CGPoint(x: 32, y: 22)   // top shoulder (kettlebell side)
    let lShoulder = CGPoint(x: 26, y: 24)   // lower shoulder (toward floor)
    let hip       = CGPoint(x: 30, y: 34)
    let lKnee     = CGPoint(x: 24, y: 42)
    let rKnee     = CGPoint(x: 36, y: 42)
    let lFoot     = CGPoint(x: 22, y: 48)
    let rFoot     = CGPoint(x: 38, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    // Torso angled (lShoulder ↔ rShoulder to hip → both shoulders line up via spine)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    // Spine from shoulder midpoint to hip
    ctx.bodyLine(from: CGPoint(x: 29, y: 23), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    // Top arm: rShoulder up to overhead kettlebell
    ctx.bodyLine(from: rShoulder, to: CGPoint(x: 32, y: 12), tint: tint)
    drawKettlebell(ctx: &ctx, center: CGPoint(x: 32, y: 8), tint: tint)

    // Bottom arm: lShoulder reaching toward floor (low-left)
    let lowHand = CGPoint(x: 14, y: 42)
    ctx.bodyLine(from: lShoulder, to: lowHand, tint: tint)
}

// MARK: - Farmer's Walk
//
// Front view, walking stance (one foot forward), a vertical dumbbell at each
// hand, hands at hip level. Subtle motion arc near the forward foot.

func drawFarmersWalk(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Walking stance — left foot slightly back (y=48), right foot forward (y=46)
    let head      = CGPoint(x: 26, y: 12)
    let lShoulder = CGPoint(x: 22, y: 19)
    let rShoulder = CGPoint(x: 30, y: 19)
    let hip       = CGPoint(x: 26, y: 30)
    let lKnee     = CGPoint(x: 22, y: 39)
    let rKnee     = CGPoint(x: 30, y: 39)
    let lFoot     = CGPoint(x: 22, y: 48)   // back foot
    let rFoot     = CGPoint(x: 32, y: 46)   // forward foot

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: CGPoint(x: 26, y: 19), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    // Arms straight down at sides → hands at hip level (y=30)
    let lHand = CGPoint(x: 18, y: 30)
    let rHand = CGPoint(x: 34, y: 30)
    ctx.bodyLine(from: lShoulder, to: lHand, tint: tint)
    ctx.bodyLine(from: rShoulder, to: rHand, tint: tint)

    // Vertical dumbbells at each hand: vertical bar with two stacked plates
    drawVerticalDumbbellFB(ctx: &ctx, center: lHand, tint: tint)
    drawVerticalDumbbellFB(ctx: &ctx, center: rHand, tint: tint)

    // Subtle motion arc near forward foot
    drawMotionArc(ctx: &ctx, near: CGPoint(x: 36, y: 47), radius: 3, tint: tint)
}

/// Vertical dumbbell helper used by carries: a vertical bar with two small
/// stacked plates above and below the hand. Centered on `center` (the hand).
fileprivate func drawVerticalDumbbellFB(ctx: inout GraphicsContext,
                                        center: CGPoint,
                                        tint: Color) {
    let halfH: CGFloat = 6
    var bar = Path()
    bar.move(to: CGPoint(x: center.x, y: center.y - halfH))
    bar.addLine(to: CGPoint(x: center.x, y: center.y + halfH))
    ctx.stroke(bar, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))
    let plateW: CGFloat = 5
    let plateH: CGFloat = 2.4
    for offset in [-halfH, halfH] {
        let r = CGRect(x: center.x - plateW / 2,
                       y: center.y + offset - plateH / 2,
                       width: plateW, height: plateH)
        ctx.fill(Path(roundedRect: r, cornerRadius: 0.6), with: .color(tint))
    }
}

// MARK: - Suitcase Carry
//
// Front view, walking stance, vertical dumbbell in ONE hand at right side,
// other hand free. Body slightly leaned to the opposite (left) side to balance.

func drawSuitcaseCarry(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Slight lean to the left: head shifted left of center, hip slightly right
    let head      = CGPoint(x: 24, y: 12)
    let lShoulder = CGPoint(x: 20, y: 19)
    let rShoulder = CGPoint(x: 28, y: 20)
    let hip       = CGPoint(x: 26, y: 30)
    let lKnee     = CGPoint(x: 22, y: 39)
    let rKnee     = CGPoint(x: 30, y: 39)
    let lFoot     = CGPoint(x: 22, y: 48)
    let rFoot     = CGPoint(x: 32, y: 46)   // forward foot

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: CGPoint(x: 24, y: 20), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    // Loaded arm (right): straight down to dumbbell at hip level
    let rHand = CGPoint(x: 32, y: 30)
    ctx.bodyLine(from: rShoulder, to: rHand, tint: tint)
    drawVerticalDumbbellFB(ctx: &ctx, center: rHand, tint: tint)

    // Free arm (left): hanging at side, no load
    let lHand = CGPoint(x: 17, y: 30)
    ctx.bodyLine(from: lShoulder, to: lHand, tint: tint)
}

// MARK: - Bottoms-Up Kettlebell Walk
//
// Front view, walking stance, one arm overhead with an INVERTED kettlebell
// (handle below the body). Drawn inline rather than via the helper since the
// orientation is unique to this exercise.

func drawBottomsUpKBWalk(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Walking stance
    let head      = CGPoint(x: 26, y: 18)
    let lShoulder = CGPoint(x: 22, y: 24)
    let rShoulder = CGPoint(x: 30, y: 24)
    let hip       = CGPoint(x: 26, y: 33)
    let lKnee     = CGPoint(x: 22, y: 41)
    let rKnee     = CGPoint(x: 30, y: 41)
    let lFoot     = CGPoint(x: 22, y: 48)
    let rFoot     = CGPoint(x: 32, y: 46)   // forward foot

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: CGPoint(x: 26, y: 24), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    // Right arm overhead, straight up to inverted kettlebell at y=8
    let kbCenter = CGPoint(x: 30, y: 8)
    ctx.bodyLine(from: rShoulder, to: CGPoint(x: 30, y: 12), tint: tint)

    // Inverted kettlebell: rounded body at the TOP, handle BELOW it.
    let body = CGRect(x: kbCenter.x - 3.5, y: kbCenter.y - 2.5, width: 7, height: 6)
    ctx.fill(Path(roundedRect: body, cornerRadius: 2.5), with: .color(tint))
    var handle = Path()
    handle.addArc(center: CGPoint(x: kbCenter.x, y: kbCenter.y + 3),
                  radius: 2,
                  startAngle: .degrees(20),
                  endAngle: .degrees(160),
                  clockwise: false)
    ctx.stroke(handle, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment, lineCap: .round))

    // Free left arm hanging at side
    ctx.bodyLine(from: lShoulder, to: CGPoint(x: 18, y: 33), tint: tint)
}

// MARK: - Mountain Climber
//
// Profile, plank position with one knee drawn up under the torso and the other
// leg extended back.

func drawMountainClimber(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    // Plank top: shoulders above hands (hands at left, x=10)
    let hand     = CGPoint(x: 10, y: 44)
    let shoulder = CGPoint(x: 12, y: 32)
    let hip      = CGPoint(x: 28, y: 32)

    // Head above shoulder
    ctx.head(center: CGPoint(x: 9, y: 28), radius: Coord.headRadius, tint: tint)

    // Arm: shoulder → hand (vertical-ish support)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hand,     tint: tint)

    // Torso: shoulder → hip
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Front leg: knee drawn up under torso, foot tucked
    let frontKnee = CGPoint(x: 24, y: 36)
    let frontFoot = CGPoint(x: 22, y: 42)
    ctx.bodyPolyline([hip, frontKnee, frontFoot], tint: tint)
    ctx.joint(at: frontKnee, tint: tint)

    // Back leg: extended straight back to right
    let backFoot = CGPoint(x: 46, y: 44)
    ctx.bodyLine(from: hip, to: backFoot, tint: tint)
}

// MARK: - Rowing Machine
//
// Profile, seated rowing machine. Long horizontal rail along the floor,
// flywheel housing at the left, lifter seated mid-rail with knees bent and
// both arms pulling a cable handle toward the chest.

func drawRowingMachine(ctx: inout GraphicsContext, tint: Color) {

    // Floor reference (faint, full width)
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Long horizontal rail
    var rail = Path()
    rail.move(to: CGPoint(x: 10, y: 42))
    rail.addLine(to: CGPoint(x: 42, y: 42))
    ctx.stroke(rail, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Flywheel housing: small filled rounded rect at the left end
    let flywheel = CGRect(x: 8, y: 38, width: 4, height: 6)
    ctx.fill(Path(roundedRect: flywheel, cornerRadius: 1), with: .color(tint))

    // Lifter seated on rail, profile facing left (toward flywheel)
    let head     = CGPoint(x: 30, y: 18)
    let shoulder = CGPoint(x: 28, y: 24)
    let hip      = CGPoint(x: 30, y: 36)
    let knee     = CGPoint(x: 24, y: 34)
    let foot     = CGPoint(x: 12, y: 42)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Both arms pulling cable handle toward chest (handle as horizontal segment)
    let handleLeft  = CGPoint(x: 20, y: 26)
    let handleRight = CGPoint(x: 26, y: 26)
    ctx.bodyLine(from: shoulder, to: handleRight, tint: tint)

    var handle = Path()
    handle.move(to: handleLeft); handle.addLine(to: handleRight)
    ctx.stroke(handle, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Cable from handle back toward flywheel
    var cable = Path()
    cable.move(to: handleLeft)
    cable.addLine(to: CGPoint(x: 12, y: 41))
    ctx.stroke(cable, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}

// MARK: 5.6 Legs
//
//  LegsIllustrations.swift
//  Fitness tracker
//
//  Bespoke illustrations for leg exercises. Wave 1 reference: High-Bar Squat.
//  Wave 3 fills the rest using this style template.
//


// MARK: - Reference: Barbell High-Bar Squat
//
// Profile view (sagittal-plane movement per spec §3.3). One foot, one knee,
// hip, shoulder, head visible; the barbell is depicted as a horizontal segment
// crossing the upper back at shoulder level.

func drawSquatBarbellHighBar(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Profile keypoints (subject facing right)
    let foot      = CGPoint(x: 22, y: 48)
    let ankle     = CGPoint(x: 24, y: 46)
    let knee      = CGPoint(x: 30, y: 38)
    let hip       = CGPoint(x: 24, y: 32)
    let shoulder  = CGPoint(x: 22, y: 22)
    let head      = CGPoint(x: 23, y: 16)

    // Foot detail (heel + toe)
    ctx.bodyLine(from: foot, to: CGPoint(x: 28, y: 48), tint: tint)

    // Lower leg: ankle → knee, then thigh: knee → hip
    ctx.bodyPolyline([ankle, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)

    // Torso: hip → shoulder (slight forward lean for high-bar squat)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Barbell: short horizontal segment crossing the upper back at shoulder
    // level (in profile we see the bar as a line across the shoulder).
    ctx.barbell(center: CGPoint(x: shoulder.x, y: 21), length: 22, tint: tint)
}

// MARK: - Wave 3 Legs batch
//
// All functions below append to the Wave 1 reference. They follow the §3.3
// drawing standards: 52×52 working canvas, body stroke 2.4 / equipment 2.0 /
// detail 1.4 (via framework primitives), round caps/joins, profile view for
// sagittal-plane movement, no faces/fingers/toes.

/// A vertical dumbbell — used when the lifter grips one end vertically (e.g.
/// goblet squat). Centered on `center`. Local helper (not yet promoted to
/// the framework; consider promoting if multiple Wave 3 batches need it).
fileprivate func drawVerticalDumbbellLegs(ctx: inout GraphicsContext,
                                          center: CGPoint,
                                          height: CGFloat = 10,
                                          tint: Color) {
    let half = height / 2
    var path = Path()
    path.move(to: CGPoint(x: center.x, y: center.y - half))
    path.addLine(to: CGPoint(x: center.x, y: center.y + half))
    ctx.stroke(path, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))
    let plateW: CGFloat = 5
    let plateH: CGFloat = 2.4
    for offset in [-half, half] {
        let r = CGRect(x: center.x - plateW / 2,
                       y: center.y + offset - plateH / 2,
                       width: plateW, height: plateH)
        ctx.fill(Path(roundedRect: r, cornerRadius: 0.6), with: .color(tint))
    }
}

// MARK: Goblet Squat — profile, dumbbell vertical at chest
func drawSquatGoblet(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Subject facing right, parallel squat
    let foot     = CGPoint(x: 22, y: 48)
    let toe      = CGPoint(x: 28, y: 48)
    let ankle    = CGPoint(x: 24, y: 46)
    let knee     = CGPoint(x: 31, y: 38)
    let hip      = CGPoint(x: 23, y: 33)
    let shoulder = CGPoint(x: 22, y: 22)
    let head     = CGPoint(x: 22, y: 16)

    ctx.bodyLine(from: foot, to: toe, tint: tint)
    ctx.bodyPolyline([ankle, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms wrapping the dumbbell at chest level
    let elbow = CGPoint(x: 27, y: 27)
    let hands = CGPoint(x: 28, y: 24)
    ctx.bodyPolyline([shoulder, elbow, hands], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Dumbbell held vertically at chest
    drawVerticalDumbbellLegs(ctx: &ctx, center: CGPoint(x: 30, y: 24), height: 10, tint: tint)
}

// MARK: Leg Press — profile, seated leaning back, legs pushing platform
func drawLegPress(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Seat back (reclined, upper-left to lower-right slope)
    let seatBackTopLeft     = CGPoint(x: 6,  y: 28)
    let seatBackBottomRight = CGPoint(x: 18, y: 42)
    var seatBack = Path()
    seatBack.move(to: seatBackTopLeft)
    seatBack.addLine(to: seatBackBottomRight)
    ctx.stroke(seatBack, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Seat cushion on the floor (short horizontal)
    ctx.bodyLine(from: seatBackBottomRight, to: CGPoint(x: 24, y: 42), tint: tint.opacity(0.85))

    // Lifter — head upper left, hips lower, legs extended up-right pushing platform
    let head     = CGPoint(x: 9,  y: 24)
    let shoulder = CGPoint(x: 12, y: 30)
    let hip      = CGPoint(x: 20, y: 39)
    let knee     = CGPoint(x: 32, y: 30)
    let ankle    = CGPoint(x: 42, y: 22)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.bodyPolyline([hip, knee, ankle], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Foot platform (filled rectangle on the angled platform surface)
    let platform = CGRect(x: 41, y: 16, width: 6, height: 12)
    ctx.fill(Path(roundedRect: platform, cornerRadius: 1.2), with: .color(tint))
}

// MARK: Reverse Band Box Squat — profile, squat onto a small box
func drawSquatBoxReverseBand(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Box (uses bench helper as a thicker block)
    ctx.bench(center: CGPoint(x: 30, y: 42), length: 16, thickness: 7, tint: tint.opacity(0.85))

    // Lifter — seated lightly on box, profile facing right
    let foot     = CGPoint(x: 21, y: 48)
    let toe      = CGPoint(x: 27, y: 48)
    let ankle    = CGPoint(x: 23, y: 46)
    let knee     = CGPoint(x: 25, y: 40)
    let hip      = CGPoint(x: 30, y: 38)
    let shoulder = CGPoint(x: 27, y: 24)
    let head     = CGPoint(x: 27, y: 18)

    ctx.bodyLine(from: foot, to: toe, tint: tint)
    ctx.bodyPolyline([ankle, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Barbell on upper back
    ctx.barbell(center: CGPoint(x: shoulder.x, y: 23), length: 22, tint: tint)

    // Suggestion of band: dashed vertical line from above bar to ceiling area
    var band = Path()
    band.move(to: CGPoint(x: shoulder.x - 6, y: 4))
    band.addLine(to: CGPoint(x: shoulder.x - 6, y: 21))
    band.move(to: CGPoint(x: shoulder.x + 6, y: 4))
    band.addLine(to: CGPoint(x: shoulder.x + 6, y: 21))
    ctx.stroke(band, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round, dash: [1.5, 2]))
}

// MARK: Bulgarian Split Squat — profile, rear foot elevated on bench
func drawSplitSquatBulgarian(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Rear bench
    ctx.bench(center: CGPoint(x: 41, y: 38), length: 14, thickness: 3, tint: tint.opacity(0.85))

    // Front leg (planted, bent)
    let frontFoot = CGPoint(x: 16, y: 48)
    let frontToe  = CGPoint(x: 22, y: 48)
    let frontKnee = CGPoint(x: 18, y: 38)

    // Rear leg (foot up on bench, knee dropped low)
    let rearFoot = CGPoint(x: 41, y: 36)
    let rearKnee = CGPoint(x: 32, y: 44)

    let hip      = CGPoint(x: 22, y: 32)
    let shoulder = CGPoint(x: 22, y: 20)
    let head     = CGPoint(x: 22, y: 14)

    ctx.bodyLine(from: frontFoot, to: frontToe, tint: tint)
    ctx.bodyPolyline([frontFoot, frontKnee, hip], tint: tint)
    ctx.bodyPolyline([rearFoot,  rearKnee,  hip], tint: tint)
    ctx.joint(at: frontKnee, tint: tint)
    ctx.joint(at: rearKnee,  tint: tint)
    ctx.joint(at: hip,       tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
}

// MARK: Walking Lunge — profile, mid-lunge step
func drawWalkingLunge(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Front leg (forward, bent)
    let frontFoot = CGPoint(x: 38, y: 48)
    let frontToe  = CGPoint(x: 44, y: 48)
    let frontKnee = CGPoint(x: 36, y: 38)

    // Rear leg (back, knee low)
    let rearToe  = CGPoint(x: 8,  y: 48)
    let rearKnee = CGPoint(x: 16, y: 44)

    let hip      = CGPoint(x: 28, y: 32)
    let shoulder = CGPoint(x: 28, y: 20)
    let head     = CGPoint(x: 28, y: 14)

    ctx.bodyLine(from: frontFoot, to: frontToe, tint: tint)
    ctx.bodyPolyline([frontFoot, frontKnee, hip], tint: tint)
    ctx.bodyPolyline([rearToe,   rearKnee,  hip], tint: tint)
    ctx.joint(at: frontKnee, tint: tint)
    ctx.joint(at: rearKnee,  tint: tint)
    ctx.joint(at: hip,       tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
}

// MARK: Leg Extension — profile, seated, legs extended forward
func drawLegExtension(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Seat (back rest + cushion)
    var seat = Path()
    seat.move(to: CGPoint(x: 9, y: 22))
    seat.addLine(to: CGPoint(x: 9, y: 38))
    seat.addLine(to: CGPoint(x: 22, y: 38))
    ctx.stroke(seat, with: .color(tint.opacity(0.85)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round, lineJoin: .round))

    // Lifter
    let head     = CGPoint(x: 13, y: 18)
    let shoulder = CGPoint(x: 13, y: 24)
    let hip      = CGPoint(x: 19, y: 36)
    let knee     = CGPoint(x: 32, y: 36)
    let ankle    = CGPoint(x: 44, y: 36)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.bodyPolyline([hip, knee, ankle], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Roller pad on top of ankle
    let pad = CGRect(x: 41, y: 33, width: 6, height: 4)
    ctx.fill(Path(roundedRect: pad, cornerRadius: 1.2), with: .color(tint))
}

// MARK: Romanian Deadlift (Barbell) — profile, hinge at hip, bar at knees
func drawRdlBarbell(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Subject facing right; legs nearly straight, deep hip hinge
    let foot     = CGPoint(x: 18, y: 48)
    let toe      = CGPoint(x: 24, y: 48)
    let knee     = CGPoint(x: 22, y: 36)
    let hip      = CGPoint(x: 22, y: 24)
    // Torso hinged forward → shoulder ahead of hip
    let shoulder = CGPoint(x: 38, y: 26)
    let head     = CGPoint(x: 43, y: 25)

    ctx.bodyLine(from: foot, to: toe, tint: tint)
    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)
    // Flat back: hip → shoulder as a single line
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms straight down from shoulder to bar (at knee height)
    let barCenter = CGPoint(x: 32, y: 36)
    ctx.bodyLine(from: shoulder, to: barCenter, tint: tint)

    // Barbell at knee level
    ctx.barbell(center: barCenter, length: 26, tint: tint)
}

// MARK: Barbell Hip Thrust — profile, shoulders on bench, hips lifted
func drawHipThrustBarbell(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Bench under shoulders (left side)
    ctx.bench(center: CGPoint(x: 11, y: 30), length: 12, thickness: 3, tint: tint.opacity(0.85))

    // Lifter — shoulders on bench (left), hips lifted center, knees right, feet on floor
    let head     = CGPoint(x: 8,  y: 26)
    let shoulder = CGPoint(x: 12, y: 28)
    let hip      = CGPoint(x: 27, y: 28)
    let knee     = CGPoint(x: 36, y: 36)
    let foot     = CGPoint(x: 38, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    // Body line shoulder → hip horizontal (bridge top)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)
    // Foot detail
    ctx.bodyLine(from: foot, to: CGPoint(x: 42, y: 48), tint: tint)

    // Barbell across hips (perpendicular in profile = short horizontal segment)
    ctx.barbell(center: CGPoint(x: hip.x, y: 25), length: 18, tint: tint)
}

// MARK: Lying Hamstring Curl — profile, face-down on machine, legs curled
func drawHamstringCurl(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Machine bench (face-down pad)
    ctx.bench(center: CGPoint(x: 22, y: 36), length: 32, thickness: 3, tint: tint.opacity(0.85))

    // Lifter face-down: head left, hip right, then thigh on pad → knee bend → shin curled up
    let head     = CGPoint(x: 8,  y: 32)
    let shoulder = CGPoint(x: 12, y: 33)
    let hip      = CGPoint(x: 30, y: 33)
    let knee     = CGPoint(x: 38, y: 33)
    let ankle    = CGPoint(x: 36, y: 22)   // shin curled up toward butt

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.bodyPolyline([hip, knee, ankle], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Roller pad on lower shin
    let pad = CGRect(x: 33, y: 21, width: 6, height: 4)
    ctx.fill(Path(roundedRect: pad, cornerRadius: 1.2), with: .color(tint))
}

// MARK: Cable Pull-Through — profile, hinged hip, cable between legs to low pulley
func drawCablePullThrough(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Subject facing right (back to pulley on left), hip-hinged
    let foot     = CGPoint(x: 26, y: 48)
    let toe      = CGPoint(x: 32, y: 48)
    let knee     = CGPoint(x: 30, y: 38)
    let hip      = CGPoint(x: 32, y: 28)
    let shoulder = CGPoint(x: 44, y: 30)
    let head     = CGPoint(x: 47, y: 28)

    ctx.bodyLine(from: foot, to: toe, tint: tint)
    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms reaching down and back through legs to handle
    let elbow  = CGPoint(x: 36, y: 40)
    let handle = CGPoint(x: 22, y: 44)
    ctx.bodyPolyline([shoulder, elbow, handle], tint: tint)
    ctx.joint(at: elbow, tint: tint)

    // Cable from handle back to low pulley anchor on the left wall
    var cable = Path()
    cable.move(to: handle)
    cable.addLine(to: CGPoint(x: 6, y: 44))
    ctx.stroke(cable, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
    ctx.cableHandle(at: handle, tint: tint)
    // Pulley anchor
    ctx.joint(at: CGPoint(x: 6, y: 44), radius: 1.4, tint: tint.opacity(0.85))
}

// MARK: Standing Calf Raise — profile, heels off ground (on toes)
func drawCalfRaiseStanding(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Toes on floor, heel raised (foot diagonal)
    let toe   = CGPoint(x: 30, y: 48)
    let heel  = CGPoint(x: 22, y: 44)
    let ankle = CGPoint(x: 25, y: 42)
    let knee  = CGPoint(x: 26, y: 32)
    let hip   = CGPoint(x: 26, y: 22)
    let shoulder = CGPoint(x: 26, y: 12)
    let head     = CGPoint(x: 26, y: 7)

    // Foot from heel up to toe (diagonal indicates heel lifted)
    ctx.bodyLine(from: heel, to: toe, tint: tint)
    ctx.bodyPolyline([ankle, knee, hip, shoulder], tint: tint)
    ctx.joint(at: knee,     tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms hanging at sides
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 22, y: 24), tint: tint)
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 30, y: 24), tint: tint)
}

// MARK: Seated Calf Raise — profile, seated, machine pad on knees
func drawCalfRaiseSeated(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Seat (vertical back + cushion)
    var seat = Path()
    seat.move(to: CGPoint(x: 9, y: 16))
    seat.addLine(to: CGPoint(x: 9, y: 32))
    seat.addLine(to: CGPoint(x: 22, y: 32))
    ctx.stroke(seat, with: .color(tint.opacity(0.85)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round, lineJoin: .round))

    // Lifter
    let head     = CGPoint(x: 13, y: 12)
    let shoulder = CGPoint(x: 13, y: 18)
    let hip      = CGPoint(x: 19, y: 30)
    let knee     = CGPoint(x: 30, y: 30)
    let toe      = CGPoint(x: 36, y: 44)
    let heel     = CGPoint(x: 28, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    // Thigh horizontal then shin diagonal to toe (heel raised)
    ctx.bodyPolyline([hip, knee, toe], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.bodyLine(from: heel, to: toe, tint: tint)

    // Knee pad (machine load applied on top of thigh near knee)
    let pad = CGRect(x: 27, y: 24, width: 8, height: 4)
    ctx.fill(Path(roundedRect: pad, cornerRadius: 1.2), with: .color(tint))
}

// MARK: Pistol Squat — profile, one-leg squat, other leg extended forward
func drawPistolSquat(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Standing (squatted) leg
    let foot     = CGPoint(x: 20, y: 48)
    let toe      = CGPoint(x: 26, y: 48)
    let ankle    = CGPoint(x: 22, y: 46)
    let knee     = CGPoint(x: 28, y: 38)
    let hip      = CGPoint(x: 22, y: 34)
    let shoulder = CGPoint(x: 22, y: 22)
    let head     = CGPoint(x: 22, y: 16)

    // Extended (forward) leg — straight out from hip
    let extKnee = CGPoint(x: 38, y: 36)
    let extToe  = CGPoint(x: 47, y: 36)

    ctx.bodyLine(from: foot, to: toe, tint: tint)
    ctx.bodyPolyline([ankle, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)

    // Forward extended leg
    ctx.bodyPolyline([hip, extKnee, extToe], tint: tint)
    ctx.joint(at: extKnee, tint: tint)

    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms reaching forward for balance
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 36, y: 24), tint: tint)
}

// MARK: Jump Squat — profile, mid-air, knees slightly bent, motion line below feet
func drawJumpSquat(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Body lifted above floor (feet near y=40, floor at 49)
    let foot     = CGPoint(x: 22, y: 40)
    let toe      = CGPoint(x: 28, y: 40)
    let knee     = CGPoint(x: 28, y: 32)
    let hip      = CGPoint(x: 24, y: 26)
    let shoulder = CGPoint(x: 24, y: 14)
    let head     = CGPoint(x: 25, y: 8)

    ctx.bodyLine(from: foot, to: toe, tint: tint)
    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms swung up for momentum
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 34, y: 8), tint: tint)
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 16, y: 12), tint: tint)

    // Motion lines below feet (small dashes to suggest takeoff)
    var motion = Path()
    motion.move(to: CGPoint(x: 18, y: 46)); motion.addLine(to: CGPoint(x: 22, y: 46))
    motion.move(to: CGPoint(x: 26, y: 46)); motion.addLine(to: CGPoint(x: 30, y: 46))
    motion.move(to: CGPoint(x: 34, y: 46)); motion.addLine(to: CGPoint(x: 38, y: 46))
    ctx.stroke(motion, with: .color(tint.opacity(0.6)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}

// MARK: Nordic Hamstring Curl — profile, kneeling, body falling forward
func drawNordicHamCurl(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Anchored shins on floor (subject facing right, falling forward)
    let ankle = CGPoint(x: 14, y: 47)
    let knee  = CGPoint(x: 22, y: 44)
    // Body angled forward and down from knee
    let hip      = CGPoint(x: 28, y: 36)
    let shoulder = CGPoint(x: 38, y: 26)
    let head     = CGPoint(x: 44, y: 22)

    // Shin along floor
    ctx.bodyLine(from: ankle, to: knee, tint: tint)
    ctx.joint(at: knee, tint: tint)
    // Anchor strap on ankle
    var strap = Path()
    strap.move(to: CGPoint(x: 11, y: 44)); strap.addLine(to: CGPoint(x: 17, y: 44))
    ctx.stroke(strap, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))

    // Thigh + torso
    ctx.bodyLine(from: knee, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms held in front of chest
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 42, y: 32), tint: tint)
}

// MARK: Single-Leg Glute Bridge — profile, one leg lifted, hips up
func drawGluteBridgeSingleLeg(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Shoulders on floor (left), hips lifted, one foot planted, other extended
    let head     = CGPoint(x: 8,  y: 38)
    let shoulder = CGPoint(x: 12, y: 40)
    let hip      = CGPoint(x: 26, y: 30)
    // Planted leg (right foot on floor)
    let plantKnee = CGPoint(x: 36, y: 36)
    let plantFoot = CGPoint(x: 38, y: 48)
    // Lifted leg (extended up-forward)
    let liftKnee = CGPoint(x: 38, y: 24)
    let liftFoot = CGPoint(x: 46, y: 18)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.bodyPolyline([hip, plantKnee, plantFoot], tint: tint)
    ctx.joint(at: plantKnee, tint: tint)
    ctx.bodyPolyline([hip, liftKnee, liftFoot], tint: tint)
    ctx.joint(at: liftKnee, tint: tint)
    // Foot detail planted
    ctx.bodyLine(from: plantFoot, to: CGPoint(x: 42, y: 48), tint: tint)
}

// MARK: Bodyweight Edge Raise — profile, on edge of step, calves stretched/raised
func drawEdgeRaise(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Step edge (filled rect) — half the foot is on it, heels off
    let step = CGRect(x: 4, y: 42, width: 18, height: 7)
    ctx.fill(Path(roundedRect: step, cornerRadius: 1), with: .color(tint.opacity(0.85)))

    // Toes on step, heel hanging off (lifted into raise position)
    let toeLeft   = CGPoint(x: 14, y: 42)
    let ballRight = CGPoint(x: 22, y: 42)
    let heelOff   = CGPoint(x: 28, y: 38)   // heel raised above step level

    ctx.bodyLine(from: toeLeft, to: ballRight, tint: tint)
    ctx.bodyLine(from: ballRight, to: heelOff, tint: tint)

    // Standing body above
    let ankle    = CGPoint(x: 22, y: 40)
    let knee     = CGPoint(x: 24, y: 30)
    let hip      = CGPoint(x: 24, y: 22)
    let shoulder = CGPoint(x: 24, y: 12)
    let head     = CGPoint(x: 24, y: 7)

    ctx.bodyPolyline([ankle, knee, hip, shoulder], tint: tint)
    ctx.joint(at: knee,     tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms at sides
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 20, y: 24), tint: tint)
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 28, y: 24), tint: tint)
}

// MARK: Wall Sit — profile, seated against wall (vertical wall line)
func drawWallSit(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Wall (vertical line on the left)
    var wall = Path()
    wall.move(to: CGPoint(x: 8, y: 4))
    wall.addLine(to: CGPoint(x: 8, y: 49))
    ctx.stroke(wall, with: .color(tint.opacity(0.85)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Subject's back against wall: torso vertical, thigh horizontal at 90°
    let head     = CGPoint(x: 12, y: 18)
    let shoulder = CGPoint(x: 12, y: 24)
    let hip      = CGPoint(x: 12, y: 36)
    let knee     = CGPoint(x: 32, y: 36)
    let foot     = CGPoint(x: 32, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)
    // Foot detail
    ctx.bodyLine(from: foot, to: CGPoint(x: 36, y: 48), tint: tint)

    // Arms resting on thighs
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 22, y: 34), tint: tint)
}

// MARK: Low Squat Hold — profile, deep squat (below parallel), no weight
func drawLowSquatHold(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Deep squat — knees high, hips below knee level
    let foot     = CGPoint(x: 18, y: 48)
    let toe      = CGPoint(x: 24, y: 48)
    let ankle    = CGPoint(x: 20, y: 46)
    let knee     = CGPoint(x: 32, y: 36)
    let hip      = CGPoint(x: 22, y: 40)
    let shoulder = CGPoint(x: 22, y: 26)
    let head     = CGPoint(x: 22, y: 20)

    ctx.bodyLine(from: foot, to: toe, tint: tint)
    ctx.bodyPolyline([ankle, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.joint(at: hip,  tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms reach forward for balance (bodyweight, no equipment)
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 38, y: 28), tint: tint)
}

// MARK: Isometric Leg Extension — profile, seated leg-extended hold
func drawLegExtensionIso(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Seat (back rest + cushion)
    var seat = Path()
    seat.move(to: CGPoint(x: 9, y: 22))
    seat.addLine(to: CGPoint(x: 9, y: 38))
    seat.addLine(to: CGPoint(x: 22, y: 38))
    ctx.stroke(seat, with: .color(tint.opacity(0.85)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round, lineJoin: .round))

    // Lifter (mirror of legExtension but with hold dashes overlay to differentiate)
    let head     = CGPoint(x: 13, y: 18)
    let shoulder = CGPoint(x: 13, y: 24)
    let hip      = CGPoint(x: 19, y: 36)
    let knee     = CGPoint(x: 32, y: 36)
    let ankle    = CGPoint(x: 44, y: 36)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.bodyPolyline([hip, knee, ankle], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Roller pad
    let pad = CGRect(x: 41, y: 33, width: 6, height: 4)
    ctx.fill(Path(roundedRect: pad, cornerRadius: 1.2), with: .color(tint))

    // Hold indicator: dashed arc above extended leg
    var hold = Path()
    hold.addArc(center: CGPoint(x: 32, y: 36), radius: 14,
                startAngle: .degrees(-110), endAngle: .degrees(-40), clockwise: false)
    ctx.stroke(hold, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round, dash: [1.5, 2]))
}

// MARK: Glute Bridge Hold — profile, hips lifted hold, both feet on floor
func drawGluteBridgeHold(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Shoulders on floor (left), hips lifted, both feet planted
    let head     = CGPoint(x: 8,  y: 38)
    let shoulder = CGPoint(x: 12, y: 40)
    let hip      = CGPoint(x: 26, y: 30)
    let knee     = CGPoint(x: 36, y: 36)
    let foot     = CGPoint(x: 38, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)
    // Foot detail
    ctx.bodyLine(from: foot, to: CGPoint(x: 42, y: 48), tint: tint)

    // Hold indicator: dashed arc above bridge
    var hold = Path()
    hold.addArc(center: CGPoint(x: 26, y: 30), radius: 12,
                startAngle: .degrees(-150), endAngle: .degrees(-30), clockwise: false)
    ctx.stroke(hold, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round, dash: [1.5, 2]))
}

// MARK: Static Lunge Hold — profile, lunge held
func drawStaticLungeHold(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Front leg (forward, bent)
    let frontFoot = CGPoint(x: 36, y: 48)
    let frontToe  = CGPoint(x: 42, y: 48)
    let frontKnee = CGPoint(x: 34, y: 38)

    // Rear leg (back, knee low, near floor)
    let rearToe  = CGPoint(x: 8,  y: 48)
    let rearKnee = CGPoint(x: 16, y: 44)

    let hip      = CGPoint(x: 26, y: 32)
    let shoulder = CGPoint(x: 26, y: 20)
    let head     = CGPoint(x: 26, y: 14)

    ctx.bodyLine(from: frontFoot, to: frontToe, tint: tint)
    ctx.bodyPolyline([frontFoot, frontKnee, hip], tint: tint)
    ctx.bodyPolyline([rearToe,   rearKnee,  hip], tint: tint)
    ctx.joint(at: frontKnee, tint: tint)
    ctx.joint(at: rearKnee,  tint: tint)
    ctx.joint(at: hip,       tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Hold indicator: dashed arc over front knee
    var hold = Path()
    hold.addArc(center: CGPoint(x: 26, y: 32), radius: 14,
                startAngle: .degrees(-130), endAngle: .degrees(-50), clockwise: false)
    ctx.stroke(hold, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round, dash: [1.5, 2]))
}

// MARK: Calf Raise Hold — profile, on toes hold
func drawCalfRaiseHold(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Toes on floor, heel raised
    let toe   = CGPoint(x: 30, y: 48)
    let heel  = CGPoint(x: 22, y: 44)
    let ankle = CGPoint(x: 25, y: 42)
    let knee  = CGPoint(x: 26, y: 32)
    let hip   = CGPoint(x: 26, y: 22)
    let shoulder = CGPoint(x: 26, y: 12)
    let head     = CGPoint(x: 26, y: 7)

    ctx.bodyLine(from: heel, to: toe, tint: tint)
    ctx.bodyPolyline([ankle, knee, hip, shoulder], tint: tint)
    ctx.joint(at: knee,     tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.joint(at: shoulder, tint: tint)
    ctx.head(center: head, radius: Coord.headRadius, tint: tint)

    // Arms at sides
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 22, y: 24), tint: tint)
    ctx.bodyLine(from: shoulder, to: CGPoint(x: 30, y: 24), tint: tint)

    // Hold indicator: dashed arc near raised heel
    var hold = Path()
    hold.addArc(center: CGPoint(x: 26, y: 44), radius: 8,
                startAngle: .degrees(-160), endAngle: .degrees(-20), clockwise: false)
    ctx.stroke(hold, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round, dash: [1.5, 2]))
}

// MARK: 5.7 Shoulders
//
//  ShoulderIllustrations.swift
//  Fitness tracker
//
//  Bespoke illustrations for shoulder exercises. Wave 1 reference: Dumbbell
//  Lateral Raise. Wave 3 fills the rest using this style template.
//


// MARK: - Reference: Dumbbell Lateral Raise
//
// Front view, both arms abducted to ~90° (parallel to floor), dumbbells in
// hand. The classic "T" silhouette is the icon's identity.

func drawDumbbellLateralRaise(ctx: inout GraphicsContext, tint: Color) {

    // Floor
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Stance: feet shoulder-width
    let leftFoot  = CGPoint(x: 22, y: 48)
    let rightFoot = CGPoint(x: 30, y: 48)

    // Knees just above feet (subtle bend)
    let leftKnee  = CGPoint(x: 22, y: 39)
    let rightKnee = CGPoint(x: 30, y: 39)

    // Hip
    let hip = CGPoint(x: 26, y: 30)

    // Shoulders (the lateral-raise plane)
    let leftShoulder  = CGPoint(x: 21, y: 19)
    let rightShoulder = CGPoint(x: 31, y: 19)

    // Hands at shoulder level (90° abduction) — slightly inset so dumbbells fit
    let leftHand  = CGPoint(x: 11, y: 19)
    let rightHand = CGPoint(x: 41, y: 19)

    // Legs
    ctx.bodyPolyline([leftFoot,  leftKnee,  hip], tint: tint)
    ctx.bodyPolyline([rightFoot, rightKnee, hip], tint: tint)
    ctx.joint(at: leftKnee,  tint: tint)
    ctx.joint(at: rightKnee, tint: tint)
    ctx.joint(at: hip,       tint: tint)

    // Torso — single midline
    ctx.bodyLine(from: hip, to: CGPoint(x: 26, y: 19), tint: tint)

    // Shoulder line + joints
    ctx.bodyLine(from: leftShoulder, to: rightShoulder, tint: tint)
    ctx.joint(at: leftShoulder,  tint: tint)
    ctx.joint(at: rightShoulder, tint: tint)

    // Arms — straight out (lateral raise)
    ctx.bodyLine(from: leftShoulder,  to: leftHand,  tint: tint)
    ctx.bodyLine(from: rightShoulder, to: rightHand, tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 26, y: 14), radius: Coord.headRadius, tint: tint)

    // Dumbbells held vertical at hands (perpendicular to floor)
    drawVerticalDumbbell(ctx: &ctx, center: leftHand,  tint: tint)
    drawVerticalDumbbell(ctx: &ctx, center: rightHand, tint: tint)
}

/// A small dumbbell drawn vertically — used when the lifter holds it in the
/// "neutral" grip (lateral raise, hammer curl). Centered on `center`.
fileprivate func drawVerticalDumbbell(ctx: inout GraphicsContext,
                                      center: CGPoint,
                                      tint: Color) {
    let half: CGFloat = 4
    let bar = CGPoint(x: center.x, y: center.y)
    var path = Path()
    path.move(to: CGPoint(x: bar.x, y: bar.y - half))
    path.addLine(to: CGPoint(x: bar.x, y: bar.y + half))
    ctx.stroke(path, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    let plateW: CGFloat = 5
    let plateH: CGFloat = 2.4
    for offset in [-half, half] {
        let r = CGRect(x: bar.x - plateW / 2,
                       y: bar.y + offset - plateH / 2,
                       width: plateW, height: plateH)
        ctx.fill(Path(roundedRect: r, cornerRadius: 0.6), with: .color(tint))
    }
}

// MARK: - Shared front-view standing figure helper
//
// Many shoulder lifts use the same front-facing standing torso/legs/head
// scaffold. Returns the shoulder/hip keypoints so the per-exercise function
// can attach the appropriate arm geometry.
fileprivate struct StandingFrontKeypoints {
    let head: CGPoint
    let lShoulder: CGPoint
    let rShoulder: CGPoint
    let shoulderMid: CGPoint
    let hip: CGPoint
}

fileprivate func drawStandingFrontFigure(ctx: inout GraphicsContext,
                                         tint: Color,
                                         drawHead: Bool = true) -> StandingFrontKeypoints {
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    let head      = CGPoint(x: 26, y: 14)
    let lShoulder = CGPoint(x: 22, y: 21)
    let rShoulder = CGPoint(x: 30, y: 21)
    let shoulderMid = CGPoint(x: 26, y: 21)
    let hip       = CGPoint(x: 26, y: 32)
    let lKnee     = CGPoint(x: 23, y: 40)
    let rKnee     = CGPoint(x: 29, y: 40)
    let lFoot     = CGPoint(x: 22, y: 48)
    let rFoot     = CGPoint(x: 30, y: 48)

    if drawHead {
        ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    }
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: shoulderMid, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    return StandingFrontKeypoints(head: head,
                                  lShoulder: lShoulder,
                                  rShoulder: rShoulder,
                                  shoulderMid: shoulderMid,
                                  hip: hip)
}

/// Front-view seated-on-bench scaffold (used by the seated dumbbell press).
/// Returns shoulder/hip keypoints so the caller can place arms.
fileprivate struct SeatedFrontKeypoints {
    let head: CGPoint
    let lShoulder: CGPoint
    let rShoulder: CGPoint
    let hip: CGPoint
}

fileprivate func drawSeatedFrontFigure(ctx: inout GraphicsContext,
                                       tint: Color,
                                       drawSeatBack: Bool) -> SeatedFrontKeypoints {
    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    if drawSeatBack {
        var seatBack = Path()
        seatBack.move(to: CGPoint(x: 26, y: 18))
        seatBack.addLine(to: CGPoint(x: 26, y: 42))
        ctx.stroke(seatBack, with: .color(tint.opacity(0.55)),
                   style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                      lineCap: .round))
    }
    // Seat base
    ctx.bodyLine(from: CGPoint(x: 19, y: 42), to: CGPoint(x: 33, y: 42), tint: tint.opacity(0.55))

    let head      = CGPoint(x: 26, y: 14)
    let lShoulder = CGPoint(x: 22, y: 21)
    let rShoulder = CGPoint(x: 30, y: 21)
    let hip       = CGPoint(x: 26, y: 33)
    let lKnee     = CGPoint(x: 22, y: 42)
    let rKnee     = CGPoint(x: 30, y: 42)
    let lFoot     = CGPoint(x: 22, y: 48)
    let rFoot     = CGPoint(x: 30, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: CGPoint(x: 26, y: 21), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    return SeatedFrontKeypoints(head: head,
                                lShoulder: lShoulder,
                                rShoulder: rShoulder,
                                hip: hip)
}

// MARK: - Overhead Press (Barbell)
//
// Front view, standing, bar pressed overhead at lockout. Both arms straight
// up with hands shoulder-width on the bar. The barbell crosses the very top
// of the canvas above the head.

func drawOverheadPressBarbell(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawStandingFrontFigure(ctx: &ctx, tint: tint)

    // Hands directly above shoulders at lockout
    let lHand = CGPoint(x: kp.lShoulder.x, y: 8)
    let rHand = CGPoint(x: kp.rShoulder.x, y: 8)
    ctx.bodyLine(from: kp.lShoulder, to: lHand, tint: tint)
    ctx.bodyLine(from: kp.rShoulder, to: rHand, tint: tint)

    // Barbell across the hands
    ctx.barbell(center: CGPoint(x: 26, y: 8), length: 30, tint: tint)
}

// MARK: - Overhead Press (Seated Dumbbell)
//
// Front view, seated on bench, dumbbells pressed overhead. Bench seat back
// behind the lifter; arms straight up, dumbbells just above hands.

func drawOverheadPressDumbbellSeated(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawSeatedFrontFigure(ctx: &ctx, tint: tint, drawSeatBack: true)

    // Arms locked out overhead
    let lHand = CGPoint(x: kp.lShoulder.x, y: 9)
    let rHand = CGPoint(x: kp.rShoulder.x, y: 9)
    ctx.bodyLine(from: kp.lShoulder, to: lHand, tint: tint)
    ctx.bodyLine(from: kp.rShoulder, to: rHand, tint: tint)

    // Dumbbells held horizontally at the lockout position
    ctx.dumbbell(center: CGPoint(x: lHand.x, y: 7), length: 11, tint: tint)
    ctx.dumbbell(center: CGPoint(x: rHand.x, y: 7), length: 11, tint: tint)
}

// MARK: - Z-Press
//
// Profile view, seated on the floor with legs extended forward, dumbbell
// pressed straight up overhead. Subject faces right (legs extend to the
// right along the floor). One arm visible (the near arm) reaching up.

func drawZPress(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Legs extended forward along the floor
    let hip   = CGPoint(x: 16, y: 38)
    let knee  = CGPoint(x: 32, y: 46)
    let foot  = CGPoint(x: 44, y: 47)
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Vertical torso from hip up to shoulder
    let shoulder = CGPoint(x: 16, y: 22)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 16, y: 16), radius: Coord.headRadius, tint: tint)

    // Arm pressed straight up
    let hand = CGPoint(x: 16, y: 9)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)

    // Dumbbell at lockout (in profile, both stack into one silhouette)
    ctx.dumbbell(center: CGPoint(x: 16, y: 7), length: 12, tint: tint)
}

// MARK: - Arnold Press
//
// Front view, mid-rotation press: one dumbbell tucked low at the chest
// (start of the rep), the other extending up overhead (lockout). The asymmetry
// communicates rotation. The "tucked" arm bends ~90° in front of the chest;
// the "press" arm is straight up.

func drawArnoldPress(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawSeatedFrontFigure(ctx: &ctx, tint: tint, drawSeatBack: true)

    // Right arm: locked out overhead
    let rHand = CGPoint(x: kp.rShoulder.x, y: 9)
    ctx.bodyLine(from: kp.rShoulder, to: rHand, tint: tint)
    ctx.dumbbell(center: CGPoint(x: rHand.x, y: 7), length: 11, tint: tint)

    // Left arm: tucked at chest, palm in (vertical dumbbell), elbow bent ~90°
    let lElbow = CGPoint(x: 18, y: 27)
    let lHand  = CGPoint(x: 24, y: 24)
    ctx.bodyPolyline([kp.lShoulder, lElbow, lHand], tint: tint)
    ctx.joint(at: lElbow, tint: tint)
    drawVerticalDumbbell(ctx: &ctx, center: lHand, tint: tint)
}

// MARK: - Shoulder Press Machine
//
// Front view, seated at machine, both handles pressed up. Two vertical
// machine handles flank the figure; arms extend up-and-out to grip them.

func drawShoulderPressMachine(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawSeatedFrontFigure(ctx: &ctx, tint: tint, drawSeatBack: true)

    // Handles: vertical bars high, slightly outside the shoulders
    let lHandle = CGPoint(x: 14, y: 11)
    let rHandle = CGPoint(x: 38, y: 11)
    var handles = Path()
    handles.move(to: CGPoint(x: lHandle.x, y: 8));  handles.addLine(to: CGPoint(x: lHandle.x, y: 16))
    handles.move(to: CGPoint(x: rHandle.x, y: 8));  handles.addLine(to: CGPoint(x: rHandle.x, y: 16))
    ctx.stroke(handles, with: .color(tint),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Arms reach up-and-out to handles
    ctx.bodyLine(from: kp.lShoulder, to: lHandle, tint: tint)
    ctx.bodyLine(from: kp.rShoulder, to: rHandle, tint: tint)
}

// MARK: - Cable Lateral Raise
//
// Front view, one arm extended laterally (the working arm), cable from low
// pulley behind/under. Working arm to the right at shoulder height. Free
// arm hangs at the side. Low pulley anchor at floor on the opposite side.

func drawCableLateralRaise(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawStandingFrontFigure(ctx: &ctx, tint: tint)

    // Working (right) arm extended laterally at shoulder height
    let rHand = CGPoint(x: 44, y: 19)
    ctx.bodyLine(from: kp.rShoulder, to: rHand, tint: tint)

    // Free (left) arm hangs at side
    let lHand = CGPoint(x: kp.lShoulder.x - 2, y: 32)
    ctx.bodyLine(from: kp.lShoulder, to: lHand, tint: tint)

    // Cable: from low-pulley anchor on the lifter's left foot side, running
    // diagonally across the body, up to the working hand.
    let anchor = CGPoint(x: 6, y: 47)
    var cable = Path()
    cable.move(to: anchor); cable.addLine(to: rHand)
    ctx.stroke(cable, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
    ctx.cableHandle(at: rHand, tint: tint)

    // Small pulley marker at anchor
    let r = CGRect(x: anchor.x - 1.5, y: anchor.y - 1.5, width: 3, height: 3)
    ctx.fill(Path(ellipseIn: r), with: .color(tint.opacity(0.7)))
}

// MARK: - Front Raises
//
// Profile view, standing, arm raised forward to shoulder height holding a
// dumbbell. Subject faces right; the arm extends horizontally forward from
// the shoulder.

func drawFrontRaises(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Profile keypoints (subject facing right)
    let foot     = CGPoint(x: 22, y: 48)
    let knee     = CGPoint(x: 23, y: 39)
    let hip      = CGPoint(x: 22, y: 30)
    let shoulder = CGPoint(x: 22, y: 19)

    ctx.bodyPolyline([foot, knee, hip], tint: tint)
    ctx.joint(at: knee, tint: tint)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 22, y: 13), radius: Coord.headRadius, tint: tint)

    // Arm raised forward to shoulder height (toward viewer-right)
    let hand = CGPoint(x: 38, y: 19)
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)

    // Dumbbell at hand (held horizontally in front raise grip)
    ctx.dumbbell(center: CGPoint(x: 42, y: 19), length: 11, tint: tint)
}

// MARK: - Upright Row
//
// Front view, standing, bar pulled up to chin level with elbows flared
// outward and above the bar. The bar sits horizontal at neck/chin height;
// elbows are higher than the bar.

func drawUprightRow(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawStandingFrontFigure(ctx: &ctx, tint: tint)

    // Bar grip points (narrow, near body midline)
    let lGrip = CGPoint(x: 23, y: 16)
    let rGrip = CGPoint(x: 29, y: 16)

    // Elbows flared outward and ABOVE the bar
    let lElbow = CGPoint(x: 14, y: 13)
    let rElbow = CGPoint(x: 38, y: 13)

    ctx.bodyPolyline([kp.lShoulder, lElbow, lGrip], tint: tint)
    ctx.bodyPolyline([kp.rShoulder, rElbow, rGrip], tint: tint)
    ctx.joint(at: lElbow, tint: tint)
    ctx.joint(at: rElbow, tint: tint)

    // Bar across the grips
    ctx.barbell(center: CGPoint(x: 26, y: 16), length: 22, tint: tint)
}

// MARK: - Face Pulls
//
// Front view, cables pulled back to face level with elbows wide (high and
// outside the head). Two cables enter from above the head and end at hand
// positions flanking the face.

func drawFacePulls(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawStandingFrontFigure(ctx: &ctx, tint: tint)

    // High pulley anchors at the top corners
    let lAnchor = CGPoint(x: 5,  y: 6)
    let rAnchor = CGPoint(x: 47, y: 6)

    // Hands flanking the face at face level, elbows wide & high
    let lHand  = CGPoint(x: 19, y: 14)
    let rHand  = CGPoint(x: 33, y: 14)
    let lElbow = CGPoint(x: 13, y: 12)
    let rElbow = CGPoint(x: 39, y: 12)

    ctx.bodyPolyline([kp.lShoulder, lElbow, lHand], tint: tint)
    ctx.bodyPolyline([kp.rShoulder, rElbow, rHand], tint: tint)
    ctx.joint(at: lElbow, tint: tint)
    ctx.joint(at: rElbow, tint: tint)

    // Cables from high anchors down to hands
    var cables = Path()
    cables.move(to: lAnchor); cables.addLine(to: lHand)
    cables.move(to: rAnchor); cables.addLine(to: rHand)
    ctx.stroke(cables, with: .color(tint.opacity(0.55)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
    ctx.cableHandle(at: lHand, tint: tint)
    ctx.cableHandle(at: rHand, tint: tint)
}

// MARK: - Reverse Pec Deck
//
// Front view, seated facing the pad, arms swept back at shoulder height.
// In front view we see arms abducted to ~90° with elbows slightly behind
// the shoulder line — communicate the "reverse fly" by showing arms extended
// laterally with small pad markers at the hands.

func drawReversePecDeck(ctx: inout GraphicsContext, tint: Color) {

    // Seated facing the pad: render the bench/seat without a back-rest behind
    // (the lifter straddles the seat facing forward toward the pad).
    let kp = drawSeatedFrontFigure(ctx: &ctx, tint: tint, drawSeatBack: false)

    // Front pad uprights (the machine pad in front of the lifter, at chest
    // height) — two short vertical bars at the canvas left/right margins
    var pads = Path()
    pads.move(to: CGPoint(x: 7,  y: 17)); pads.addLine(to: CGPoint(x: 7,  y: 25))
    pads.move(to: CGPoint(x: 45, y: 17)); pads.addLine(to: CGPoint(x: 45, y: 25))
    ctx.stroke(pads, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.equipment,
                                  lineCap: .round))

    // Arms extended laterally at shoulder height with elbows slightly bent
    // and pulled back (reverse-fly).
    let lElbow = CGPoint(x: 16, y: 22)
    let rElbow = CGPoint(x: 36, y: 22)
    let lHand  = CGPoint(x: 8,  y: 21)
    let rHand  = CGPoint(x: 44, y: 21)
    ctx.bodyPolyline([kp.lShoulder, lElbow, lHand], tint: tint)
    ctx.bodyPolyline([kp.rShoulder, rElbow, rHand], tint: tint)
    ctx.joint(at: lElbow, tint: tint)
    ctx.joint(at: rElbow, tint: tint)

    // Pad markers at the hands
    for pad in [lHand, rHand] {
        let r = CGRect(x: pad.x - 1.6, y: pad.y - 1.6, width: 3.2, height: 3.2)
        ctx.fill(Path(roundedRect: r, cornerRadius: 0.6), with: .color(tint))
    }
}

// MARK: - Shrugs
//
// Front view, standing with weights at sides, shoulders elevated. A small
// upward motion line near the traps conveys the shrug. Shoulders sit higher
// than the standard scaffold.

func drawShrugs(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: Coord.floor, fromX: Coord.leftMargin, toX: Coord.rightMargin, tint: tint)

    // Elevated shoulders (raised higher than the default 21)
    let head      = CGPoint(x: 26, y: 12)
    let lShoulder = CGPoint(x: 22, y: 18)
    let rShoulder = CGPoint(x: 30, y: 18)
    let hip       = CGPoint(x: 26, y: 32)
    let lKnee     = CGPoint(x: 23, y: 40)
    let rKnee     = CGPoint(x: 29, y: 40)
    let lFoot     = CGPoint(x: 22, y: 48)
    let rFoot     = CGPoint(x: 30, y: 48)

    ctx.head(center: head, radius: Coord.headRadius, tint: tint)
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)
    ctx.bodyLine(from: CGPoint(x: 26, y: 18), to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)

    // Arms hanging straight down, dumbbells at sides
    let lHand = CGPoint(x: 18, y: 33)
    let rHand = CGPoint(x: 34, y: 33)
    ctx.bodyLine(from: lShoulder, to: lHand, tint: tint)
    ctx.bodyLine(from: rShoulder, to: rHand, tint: tint)
    drawVerticalDumbbell(ctx: &ctx, center: lHand, tint: tint)
    drawVerticalDumbbell(ctx: &ctx, center: rHand, tint: tint)

    // Upward motion arrows above each trap
    var arrows = Path()
    // Left arrow
    arrows.move(to: CGPoint(x: 19, y: 13)); arrows.addLine(to: CGPoint(x: 19, y: 9))
    arrows.move(to: CGPoint(x: 17, y: 11)); arrows.addLine(to: CGPoint(x: 19, y: 9))
    arrows.addLine(to: CGPoint(x: 21, y: 11))
    // Right arrow
    arrows.move(to: CGPoint(x: 33, y: 13)); arrows.addLine(to: CGPoint(x: 33, y: 9))
    arrows.move(to: CGPoint(x: 31, y: 11)); arrows.addLine(to: CGPoint(x: 33, y: 9))
    arrows.addLine(to: CGPoint(x: 35, y: 11))
    ctx.stroke(arrows, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round, lineJoin: .round))
}

// MARK: - Pike Push-Up
//
// Profile, body in inverted V (downward-dog), head lowering toward the floor
// between the hands. Hips at the apex of the V.

func drawPikePushUp(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    // Hands on floor (left), feet on floor (right), hips at apex
    let hand     = CGPoint(x: 10, y: 46)
    let shoulder = CGPoint(x: 16, y: 32)
    let hip      = CGPoint(x: 30, y: 16)
    let knee     = CGPoint(x: 38, y: 30)
    let foot     = CGPoint(x: 44, y: 46)

    // Arm: shoulder down to hand
    ctx.bodyLine(from: shoulder, to: hand, tint: tint)
    ctx.joint(at: hand, tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Torso: shoulder → hip (up-slope)
    ctx.bodyLine(from: shoulder, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Legs: hip → knee → foot (down-slope), slight bend at knee
    ctx.bodyPolyline([hip, knee, foot], tint: tint)
    ctx.joint(at: knee, tint: tint)

    // Head: lowered between hands (forward of shoulder, near floor)
    ctx.head(center: CGPoint(x: 12, y: 38), radius: Coord.headRadius, tint: tint)
}

// MARK: - Handstand Push-Up
//
// Front view, fully inverted: hands on floor, body line straight up, legs
// straight up to the top of the canvas.

func drawHandstandPushUp(ctx: inout GraphicsContext, tint: Color) {

    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    // Inverted figure: head LOW, feet HIGH
    let lHand = CGPoint(x: 22, y: 46)
    let rHand = CGPoint(x: 30, y: 46)
    let lShoulder = CGPoint(x: 22, y: 36)
    let rShoulder = CGPoint(x: 30, y: 36)
    let shoulderMid = CGPoint(x: 26, y: 36)
    let hip = CGPoint(x: 26, y: 22)
    let lKnee = CGPoint(x: 23, y: 14)
    let rKnee = CGPoint(x: 29, y: 14)
    let lFoot = CGPoint(x: 23, y: 6)
    let rFoot = CGPoint(x: 29, y: 6)

    // Arms (straight, supporting body): shoulder down to hand on floor
    ctx.bodyLine(from: lShoulder, to: lHand, tint: tint)
    ctx.bodyLine(from: rShoulder, to: rHand, tint: tint)
    ctx.joint(at: lHand, tint: tint)
    ctx.joint(at: rHand, tint: tint)

    // Shoulder line + joints
    ctx.bodyLine(from: lShoulder, to: rShoulder, tint: tint)
    ctx.joint(at: lShoulder, tint: tint)
    ctx.joint(at: rShoulder, tint: tint)

    // Head: BELOW shoulders (since inverted) — between shoulder and floor.
    ctx.head(center: CGPoint(x: 26, y: 41), radius: Coord.headRadius, tint: tint)

    // Torso: shoulderMid up to hip
    ctx.bodyLine(from: shoulderMid, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Legs straight up
    ctx.bodyPolyline([hip, lKnee, lFoot], tint: tint)
    ctx.bodyPolyline([hip, rKnee, rFoot], tint: tint)
    ctx.joint(at: lKnee, tint: tint)
    ctx.joint(at: rKnee, tint: tint)
}

// MARK: - Lateral Raise Hold (Isometric)
//
// Front view, lateral raise iso position (T-shape) with NO dumbbells. Small
// tick marks at the hands convey the held / isometric quality.

func drawLateralRaiseHold(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawStandingFrontFigure(ctx: &ctx, tint: tint)

    // Hands at shoulder height (T-pose)
    let lHand = CGPoint(x: 11, y: 21)
    let rHand = CGPoint(x: 41, y: 21)
    ctx.bodyLine(from: kp.lShoulder, to: lHand, tint: tint)
    ctx.bodyLine(from: kp.rShoulder, to: rHand, tint: tint)

    // Hold marks: short tick at each hand (isometric indicator, no weights)
    var holdMarks = Path()
    holdMarks.move(to: CGPoint(x: lHand.x - 2, y: lHand.y - 3))
    holdMarks.addLine(to: CGPoint(x: lHand.x - 2, y: lHand.y + 3))
    holdMarks.move(to: CGPoint(x: lHand.x + 2, y: lHand.y - 3))
    holdMarks.addLine(to: CGPoint(x: lHand.x + 2, y: lHand.y + 3))
    holdMarks.move(to: CGPoint(x: rHand.x - 2, y: rHand.y - 3))
    holdMarks.addLine(to: CGPoint(x: rHand.x - 2, y: rHand.y + 3))
    holdMarks.move(to: CGPoint(x: rHand.x + 2, y: rHand.y - 3))
    holdMarks.addLine(to: CGPoint(x: rHand.x + 2, y: rHand.y + 3))
    ctx.stroke(holdMarks, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}

// MARK: - Overhead Hold (Isometric)
//
// Front view, both arms extended overhead in a held position (no weight,
// just the figure). Arms straight up like the OHP lockout but empty hands;
// small tick marks at the hands convey the iso hold.

func drawOverheadHold(ctx: inout GraphicsContext, tint: Color) {

    let kp = drawStandingFrontFigure(ctx: &ctx, tint: tint)

    // Hands locked out overhead
    let lHand = CGPoint(x: kp.lShoulder.x, y: 8)
    let rHand = CGPoint(x: kp.rShoulder.x, y: 8)
    ctx.bodyLine(from: kp.lShoulder, to: lHand, tint: tint)
    ctx.bodyLine(from: kp.rShoulder, to: rHand, tint: tint)

    // Hold ticks at the hands (isometric, no weights)
    var holdMarks = Path()
    holdMarks.move(to: CGPoint(x: lHand.x - 3, y: lHand.y))
    holdMarks.addLine(to: CGPoint(x: lHand.x + 3, y: lHand.y))
    holdMarks.move(to: CGPoint(x: rHand.x - 3, y: rHand.y))
    holdMarks.addLine(to: CGPoint(x: rHand.x + 3, y: rHand.y))
    ctx.stroke(holdMarks, with: .color(tint.opacity(0.7)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}

// MARK: 5.8 Fallback
//
//  FallbackIllustrations.swift
//  Fitness tracker
//
//  Muscle-group archetype illustrations. Used as the fallback when an
//  exercise (typically a user-added custom) has no bespoke illustration.
//
//  Each archetype is intentionally a clean, generic pose representative of
//  the muscle group. They share style with the bespoke catalog so a user
//  never sees a "missing icon" — only a slightly more abstract pose.
//


// MARK: - Chest archetype: pushup hold silhouette
//
// Profile view, top of pushup (arms straight, body in plank line). Conveys
// "chest press" without depending on equipment.

func drawArchetypeChest(ctx: inout GraphicsContext, tint: Color) {
    ctx.floorLine(y: 47, fromX: Coord.leftMargin, toX: 50, tint: tint)

    // Hand on floor (front)
    let hand     = CGPoint(x: 12, y: 46)
    // Shoulder above hand (arm straight)
    let shoulder = CGPoint(x: 12, y: 30)
    ctx.bodyLine(from: hand, to: shoulder, tint: tint)
    ctx.joint(at: hand,     tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head above and slightly forward of shoulder
    ctx.head(center: CGPoint(x: 9, y: 26), radius: Coord.headRadius, tint: tint)

    // Body line: shoulder → hip → ankle, all on the plank line
    let hip   = CGPoint(x: 30, y: 30)
    let ankle = CGPoint(x: 46, y: 30)
    ctx.bodyPolyline([shoulder, hip, ankle], tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Foot detail
    var foot = Path()
    foot.move(to: ankle)
    foot.addLine(to: CGPoint(x: ankle.x + 3, y: 46))
    foot.addLine(to: CGPoint(x: ankle.x - 1, y: 46))
    foot.closeSubpath()
    ctx.fill(foot, with: .color(tint))
}

// MARK: - Back archetype: figure reaching up (lat-pulldown style)

func drawArchetypeBack(ctx: inout GraphicsContext, tint: Color) {
    ctx.floorLine(y: 49, fromX: 4, toX: 48, tint: tint)

    let leftFoot  = CGPoint(x: 22, y: 48)
    let rightFoot = CGPoint(x: 30, y: 48)
    let hip       = CGPoint(x: 26, y: 32)
    ctx.bodyLine(from: leftFoot,  to: hip, tint: tint)
    ctx.bodyLine(from: rightFoot, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Torso
    let shoulderMid = CGPoint(x: 26, y: 20)
    ctx.bodyLine(from: hip, to: shoulderMid, tint: tint)

    // Shoulders
    let leftShoulder  = CGPoint(x: 22, y: 20)
    let rightShoulder = CGPoint(x: 30, y: 20)
    ctx.bodyLine(from: leftShoulder, to: rightShoulder, tint: tint)
    ctx.joint(at: leftShoulder,  tint: tint)
    ctx.joint(at: rightShoulder, tint: tint)

    // Arms reaching up at outward angle (lat pulldown grip)
    ctx.bodyPolyline([leftShoulder,  CGPoint(x: 16, y: 12), CGPoint(x: 14, y: 6)], tint: tint)
    ctx.bodyPolyline([rightShoulder, CGPoint(x: 36, y: 12), CGPoint(x: 38, y: 6)], tint: tint)

    // Head between arms
    ctx.head(center: CGPoint(x: 26, y: 16), radius: 3, tint: tint)
}

// MARK: - Legs archetype: bodyweight squat hold

func drawArchetypeLegs(ctx: inout GraphicsContext, tint: Color) {
    ctx.floorLine(y: 49, fromX: 4, toX: 48, tint: tint)

    let leftFoot  = CGPoint(x: 18, y: 48)
    let rightFoot = CGPoint(x: 34, y: 48)
    let leftKnee  = CGPoint(x: 18, y: 38)
    let rightKnee = CGPoint(x: 34, y: 38)
    let hip       = CGPoint(x: 26, y: 33)

    ctx.bodyPolyline([leftFoot,  leftKnee,  hip], tint: tint)
    ctx.bodyPolyline([rightFoot, rightKnee, hip], tint: tint)
    ctx.joint(at: leftKnee,  tint: tint)
    ctx.joint(at: rightKnee, tint: tint)
    ctx.joint(at: hip,       tint: tint)

    // Torso upright
    let shoulderMid = CGPoint(x: 26, y: 20)
    ctx.bodyLine(from: hip, to: shoulderMid, tint: tint)

    // Arms forward for balance (front raise)
    ctx.bodyPolyline([CGPoint(x: 24, y: 20), CGPoint(x: 16, y: 24)], tint: tint)
    ctx.bodyPolyline([CGPoint(x: 28, y: 20), CGPoint(x: 36, y: 24)], tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 26, y: 15), radius: 3, tint: tint)
}

// MARK: - Shoulders archetype: lateral raise pose without weight

func drawArchetypeShoulders(ctx: inout GraphicsContext, tint: Color) {
    ctx.floorLine(y: 49, fromX: 4, toX: 48, tint: tint)

    let leftFoot  = CGPoint(x: 22, y: 48)
    let rightFoot = CGPoint(x: 30, y: 48)
    let hip       = CGPoint(x: 26, y: 30)
    ctx.bodyLine(from: leftFoot,  to: hip, tint: tint)
    ctx.bodyLine(from: rightFoot, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Torso
    ctx.bodyLine(from: hip, to: CGPoint(x: 26, y: 19), tint: tint)

    // Shoulders + lateral arms
    let leftShoulder  = CGPoint(x: 21, y: 19)
    let rightShoulder = CGPoint(x: 31, y: 19)
    ctx.bodyLine(from: leftShoulder, to: rightShoulder, tint: tint)
    ctx.joint(at: leftShoulder,  tint: tint)
    ctx.joint(at: rightShoulder, tint: tint)
    ctx.bodyLine(from: leftShoulder,  to: CGPoint(x: 11, y: 19), tint: tint)
    ctx.bodyLine(from: rightShoulder, to: CGPoint(x: 41, y: 19), tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 26, y: 14), radius: 3, tint: tint)
}

// MARK: - Arms archetype: bicep curl pose

func drawArchetypeArms(ctx: inout GraphicsContext, tint: Color) {
    ctx.floorLine(y: 49, fromX: 4, toX: 48, tint: tint)

    let leftFoot  = CGPoint(x: 22, y: 48)
    let rightFoot = CGPoint(x: 30, y: 48)
    let hip       = CGPoint(x: 26, y: 32)
    ctx.bodyLine(from: leftFoot,  to: hip, tint: tint)
    ctx.bodyLine(from: rightFoot, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Torso
    let shoulderMid = CGPoint(x: 26, y: 20)
    ctx.bodyLine(from: hip, to: shoulderMid, tint: tint)

    // Shoulders
    let leftShoulder  = CGPoint(x: 22, y: 20)
    let rightShoulder = CGPoint(x: 30, y: 20)
    ctx.bodyLine(from: leftShoulder, to: rightShoulder, tint: tint)
    ctx.joint(at: leftShoulder,  tint: tint)
    ctx.joint(at: rightShoulder, tint: tint)

    // Both arms in curl-up position (forearm angled up to chest level)
    let leftElbow  = CGPoint(x: 18, y: 28)
    let leftHand   = CGPoint(x: 22, y: 22)
    let rightElbow = CGPoint(x: 34, y: 28)
    let rightHand  = CGPoint(x: 30, y: 22)
    ctx.bodyPolyline([leftShoulder,  leftElbow,  leftHand],  tint: tint)
    ctx.bodyPolyline([rightShoulder, rightElbow, rightHand], tint: tint)
    ctx.joint(at: leftElbow,  tint: tint)
    ctx.joint(at: rightElbow, tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 26, y: 15), radius: 3, tint: tint)
}

// MARK: - Core archetype: V-up

func drawArchetypeCore(ctx: inout GraphicsContext, tint: Color) {
    ctx.floorLine(y: 47, fromX: 4, toX: 50, tint: tint)

    // Hip pivot on floor (slight inset)
    let hip = CGPoint(x: 25, y: 43)

    // Torso lifts up-left at angle
    let shoulder = CGPoint(x: 13, y: 30)
    ctx.bodyLine(from: hip, to: shoulder, tint: tint)
    ctx.joint(at: hip,      tint: tint)
    ctx.joint(at: shoulder, tint: tint)

    // Head above shoulder
    ctx.head(center: CGPoint(x: 10, y: 25), radius: 3, tint: tint)

    // Arms reaching forward toward feet
    ctx.bodyPolyline([shoulder, CGPoint(x: 22, y: 24), CGPoint(x: 30, y: 22)], tint: tint)

    // Legs lifted up-right at angle
    ctx.bodyPolyline([hip, CGPoint(x: 35, y: 32), CGPoint(x: 44, y: 22)], tint: tint)
    ctx.joint(at: CGPoint(x: 35, y: 32), tint: tint)
}

// MARK: - Full Body archetype: standing balanced figure with motion

func drawArchetypeFullBody(ctx: inout GraphicsContext, tint: Color) {
    ctx.floorLine(y: 49, fromX: 4, toX: 48, tint: tint)

    let leftFoot  = CGPoint(x: 23, y: 48)
    let rightFoot = CGPoint(x: 29, y: 48)
    let hip       = CGPoint(x: 26, y: 30)
    ctx.bodyLine(from: leftFoot,  to: hip, tint: tint)
    ctx.bodyLine(from: rightFoot, to: hip, tint: tint)
    ctx.joint(at: hip, tint: tint)

    // Torso
    let shoulderMid = CGPoint(x: 26, y: 18)
    ctx.bodyLine(from: hip, to: shoulderMid, tint: tint)

    // Arms slightly lifted to sides (dynamic stance)
    let leftShoulder  = CGPoint(x: 23, y: 18)
    let rightShoulder = CGPoint(x: 29, y: 18)
    ctx.bodyLine(from: leftShoulder, to: rightShoulder, tint: tint)
    ctx.joint(at: leftShoulder,  tint: tint)
    ctx.joint(at: rightShoulder, tint: tint)
    ctx.bodyLine(from: leftShoulder,  to: CGPoint(x: 16, y: 24), tint: tint)
    ctx.bodyLine(from: rightShoulder, to: CGPoint(x: 36, y: 24), tint: tint)

    // Head
    ctx.head(center: CGPoint(x: 26, y: 13), radius: 3, tint: tint)

    // Subtle motion lines (curved hint)
    var arc1 = Path()
    arc1.addArc(center: CGPoint(x: 6, y: 24), radius: 4,
                startAngle: .degrees(300), endAngle: .degrees(60),
                clockwise: false)
    ctx.stroke(arc1, with: .color(tint.opacity(0.4)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))

    var arc2 = Path()
    arc2.addArc(center: CGPoint(x: 46, y: 24), radius: 4,
                startAngle: .degrees(120), endAngle: .degrees(240),
                clockwise: false)
    ctx.stroke(arc2, with: .color(tint.opacity(0.4)),
               style: StrokeStyle(lineWidth: ExerciseIllustrationKind.Strokes.detail,
                                  lineCap: .round))
}


// ════════════════════════════════════════════════════════════════════════
// MARK: - 6. EXERCISE MEDIA CATALOG
//
// Maps exercise names → video file names in Resources/ExerciseVideos/.
// ════════════════════════════════════════════════════════════════════════

//
//  ExerciseMediaCatalog.swift
//  Fitness tracker
//
//  Strict media manifest for built-in exercise instruction videos.
//  Catalog exercises do not use generic video fallbacks: every item in
//  ExerciseDatabase.all must resolve to one bundled MP4.
//


struct ExerciseMedia: Hashable {
    let exerciseName: String
    let videoFilename: String
    let coachingText: String

    var videoResourceName: String {
        String(videoFilename.dropLast(".mp4".count))
    }

    var videoResourceExtension: String {
        "mp4"
    }

    func videoURL(in bundle: Bundle = .main) -> URL? {
        bundle.url(
            forResource: videoResourceName,
            withExtension: videoResourceExtension,
            subdirectory: ExerciseMediaCatalog.videoSubdirectory
        ) ?? bundle.url(
            forResource: videoResourceName,
            withExtension: videoResourceExtension
        )
    }
}

enum ExerciseMediaCatalog {
    static let videoSubdirectory = "Resources/ExerciseVideos"

    static let all: [ExerciseMedia] = ExerciseDatabase.all.map { exercise in
        ExerciseMedia(
            exerciseName: exercise.name,
            videoFilename: "\(slug(for: exercise.name)).mp4",
            coachingText: coachingText(for: exercise.name, muscleGroup: exercise.muscleGroup)
        )
    }

    private static let catalogByName: [String: ExerciseMedia] = {
        Dictionary(uniqueKeysWithValues: all.map { (normalizedName($0.exerciseName), $0) })
    }()

    private static let aliasTargets: [String: String] = [
        "Back Squat": "Barbell High-Bar Squat",
        "Leg Press": "Machine Leg Press",
        "Walking Lunge": "Walking Lunges",
        "Eccentric Step-Down": "Pistol Squat",
        "Terminal Knee Extension": "Isometric Leg Extension",
        "Clamshells with Band": "Single-Leg Glute Bridge",
        "Dead Bug": "Hollow Body Hold",
        "Plank": "Forearm Plank",
        "Deadlift": "Barbell Deadlift",
        "Romanian Deadlift": "Romanian Deadlift (RDL)",
        "Step-Ups": "Bulgarian Split Squat",
        "Leg Curl": "Lying Hamstring Curl",
        "Calf Raise Single-Leg": "Standing Calf Raise",
        "Tibialis Anterior Raise": "Bodyweight Edge Raise",
        "Wall Sit at 45 degrees": "Wall Sit",
        "Lateral Band Walk": "Walking Lunges",
        "Bird Dog": "Superman Hold",
        "Hanging Knee Raise": "Hanging Leg Raise",
        "Barbell Bent-Over Row": "Bent-Over Barbell Row",
        "Incline DB Press": "Incline Dumbbell Press",
        "DB Lateral Raise": "Lateral Raises",
        "Face Pulls": "Cable Face Pulls",
        "Barbell or DB Curl": "Barbell Bicep Curls",
        "Weighted Pull-Ups or Lat Pulldown": "Pull-Ups",
        "DB Single-Arm Row": "Dumbbell Row",
        "Rear Delt Fly": "Reverse Pec Deck",
        "Hammer Curl": "Hammer Curls",
        "Overhead Tricep Extension": "Cable Tricep Extension",
        "DB Shrugs": "Shrugs",
        "Pallof Press": "Cable Pallof Press",
        "Russian Twist": "Russian Twists"
    ]

    private static let byName: [String: ExerciseMedia] = {
        var lookup = catalogByName
        for (alias, target) in aliasTargets {
            if let media = catalogByName[normalizedName(target)] {
                lookup[normalizedName(alias)] = media
            }
        }
        return lookup
    }()

    static func media(forExerciseName name: String) -> ExerciseMedia? {
        byName[normalizedName(name)]
    }

    static func normalizedName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func slug(for name: String) -> String {
        let cleaned = name
            .lowercased()
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "&", with: " and ")

        let allowed = CharacterSet.alphanumerics
        let mapped = cleaned.unicodeScalars.map { scalar -> Character in
            allowed.contains(scalar) ? Character(String(scalar)) : "-"
        }

        return String(mapped)
            .split(separator: "-")
            .joined(separator: "-")
    }

    private static func coachingText(for name: String, muscleGroup: MuscleGroup) -> String {
        let n = normalizedName(name)

        if n.contains("squat") {
            return "Brace before you descend and keep knees tracking over toes. Drive through mid-foot without letting the chest collapse."
        }
        if n.contains("deadlift") || n.contains("rdl") {
            return "Hinge from the hips with a neutral spine and keep the bar close. Stand tall by driving the floor away, not by yanking with the back."
        }
        if n.contains("bench") || n.contains("press") && muscleGroup == .chest {
            return "Set your shoulder blades and keep wrists stacked over elbows. Lower under control, then press smoothly without bouncing."
        }
        if n.contains("row") {
            return "Keep the torso stable and pull through the elbows. Pause briefly at the top without shrugging or jerking."
        }
        if n.contains("pull-up") || n.contains("chin-up") || n.contains("pulldown") {
            return "Start from a controlled shoulder position and pull elbows down toward your ribs. Avoid kicking or craning the neck."
        }
        if n.contains("lunge") || n.contains("split squat") || n.contains("step") {
            return "Use a steady stance and keep the front knee aligned with the toes. Lower with control and push through the working leg."
        }
        if n.contains("curl") {
            return "Keep the upper arm quiet and curl without swinging. Control the lowering phase all the way down."
        }
        if n.contains("tricep") || n.contains("skullcrusher") || n.contains("dip") {
            return "Keep shoulders stable and move mainly at the elbows. Use a controlled range that does not irritate the shoulders."
        }
        if n.contains("raise") || n.contains("shrug") {
            return "Brace the torso and lift without momentum. Keep the movement smooth and stop before the shoulders roll forward."
        }
        if n.contains("plank") || n.contains("hold") || n.contains("sit") {
            return "Create full-body tension and breathe steadily. End the set when you can no longer hold the intended position."
        }
        if n.contains("crunch") || n.contains("twist") || n.contains("leg raise") || n.contains("v-up") {
            return "Brace first and move from the trunk, not the neck. Keep the rep controlled in both directions."
        }
        if n.contains("jump") || n.contains("burpee") || n.contains("mountain climber") {
            return "Land softly and keep the torso controlled. Move quickly only while you can keep clean positions."
        }
        if n.contains("carry") || n.contains("walk") {
            return "Stand tall with ribs stacked over hips. Walk under control without leaning or letting the weight pull you out of line."
        }

        switch muscleGroup {
        case .chest:
            return "Keep the shoulders set and move with control. Press or squeeze smoothly through the full intended range."
        case .back:
            return "Start from a stable torso and pull through the elbows. Keep the neck neutral and avoid using momentum."
        case .legs:
            return "Keep foot pressure balanced and knees tracking cleanly. Move through the target range with control."
        case .shoulders:
            return "Brace your ribs down and keep the shoulders moving cleanly. Avoid shrugging or swinging the weight."
        case .arms:
            return "Keep the working joint stable and control both directions. Use a full range without swinging."
        case .core:
            return "Brace before each rep and keep the spine controlled. Stop when you can no longer hold position."
        case .fullBody:
            return "Set a stable base before moving and keep the rep smooth. Coordinate the whole body without rushing."
        }
    }
}


// ════════════════════════════════════════════════════════════════════════
// MARK: - 7. SCREEN-EMBEDDED VIEW COMPONENTS
//
// Reusable visual components extracted from the screen files in Views/.
// The screen files compose these components and wire them to stores;
// every visual decision lives here. Sub-sections below match their
// originating screens.
// ════════════════════════════════════════════════════════════════════════


// MARK: 7.1 Today screen components
//
// HeroHeader, HomeMetricStrip, ProtectionBanner, UpNextCard,
// ExercisePreviewStrip, StepGoalCard, StepRing, StepGoalEditor, FlowChips,
// ActivityGoalsEditor, ActivityRingsCard, ProgressRing, RecentPRBanner,
// DailyActionsCard, ProgressCard, CompletedTodaySection.


// MARK: - Hero header

struct HeroHeader: View {
    let greeting: String
    let date: Date
    let focusTitle: String
    let estimatedMinutes: Int?
    let kind: WorkoutKind
    let streakDays: Int

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEE - MMM d"; return f
    }()

    private var badgeText: String {
        if streakDays > 0 {
            return "\(streakDays) day streak"
        }
        return kind == .rest ? "Recovery day" : "Ready"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                Text(Self.dateFormatter.string(from: date).uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.78))
                Spacer()
                HStack(spacing: 5) {
                    Image(systemName: streakDays > 0 ? "flame.fill" : "sparkle")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(streakDays > 0 ? DesignTokens.Status.pr : .white)
                    Text(badgeText)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(.white.opacity(0.16))
                        .overlay(Capsule().strokeBorder(.white.opacity(0.18), lineWidth: 0.5))
                )
            }
            .padding(.bottom, 22)

            Text(greeting)
                .font(.system(size: 13, weight: .medium))
                .tracking(0.2)
                .foregroundStyle(.white.opacity(0.78))
                .padding(.bottom, 4)

            Text(heroTitle)
                .font(.system(size: 32, weight: .bold))
                .tracking(-0.6)
                .lineSpacing(0)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            Text(headlineMetric)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(.white.opacity(0.78))
                .padding(.top, 8)

            HStack(spacing: 12) {
                HStack(spacing: -8) {
                    WorkoutFocusIcon(kind == .training ? .upper : nil, size: .small)
                    WorkoutFocusIcon(kind == .training ? .lower : nil, size: .small)
                    WorkoutFocusIcon(nil, size: .small)
                }
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(.white)
                    Image(systemName: "play.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(DesignTokens.Brand.blue700)
                        .offset(x: 1.5)
                }
                .frame(width: 52, height: 52)
                .shadow(color: .black.opacity(0.20), radius: 14, x: 0, y: 6)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(.white.opacity(0.10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(.white.opacity(0.14), lineWidth: 0.75)
                    )
            )
            .padding(.top, 22)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 22)
        .padding(.vertical, 22)
        .background(
            ZStack {
                LinearGradient(
                    colors: [
                        Color(light: 0x0E3FAA, dark: 0x102756),
                        Color(light: 0x2A6FF0, dark: 0x2451A8),
                        Color(light: 0xCB4516, dark: 0x6E2914)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                // A subtle radial highlight in the upper-left so the gradient
                // feels lit rather than printed.
                RadialGradient(
                    colors: [.white.opacity(0.18), .clear],
                    center: .topLeading,
                    startRadius: 10,
                    endRadius: 320
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.hero, style: .continuous))
        .shadow(color: DesignTokens.Brand.blue500.opacity(0.28), radius: 24, x: 0, y: 14)
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.top, DesignTokens.Spacing.s)
        .padding(.bottom, DesignTokens.Spacing.s)
    }

    private var heroTitle: String {
        kind == .rest ? "Recover.\nCome back strong." : "\(focusTitle).\nLet’s move."
    }

    private var headlineMetric: String {
        if kind == .rest {
            return "Rest day · recover well"
        }
        if let mins = estimatedMinutes {
            return "\(focusTitle) · ~\(mins) min"
        }
        return focusTitle
    }
}

struct HomeMetricStrip: View {
    let template: WorkoutTemplate
    let completedWorkouts: [WorkoutSession]
    @EnvironmentObject var workoutStore: WorkoutStore

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.s) {
            metricCard(title: "Vol - 7d", value: weeklyVolumeText, detail: "last 7 days", tint: DesignTokens.Muscle.chest)
            metricCard(title: "PRs", value: "\(weeklyPRCount)", detail: "this week", tint: DesignTokens.Status.pr)
            metricCard(title: "Workouts", value: "\(completedWorkouts.count)/\(targetCount)", detail: "today", tint: DesignTokens.Brand.orange500)
        }
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.top, DesignTokens.Spacing.s + 2)
    }

    private func metricCard(title: String, value: String, detail: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Circle().fill(tint).frame(width: 6, height: 6)
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(detail)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(DesignTokens.Surface.card)
        )
        .cardSurface(cornerRadius: 18)
    }

    private var targetCount: Int {
        template.kind == .training ? 1 : max(1, completedWorkouts.count)
    }

    private var sevenDaysAgo: Date {
        Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
    }

    private var weeklyVolumeText: String {
        let total = workoutStore.sessions
            .filter { $0.date >= sevenDaysAgo }
            .map(\.totalVolume)
            .reduce(0, +)
        if total >= 1000 { return String(format: "%.1fk", total / 1000) }
        return "\(Int(total))"
    }

    private var weeklyPRCount: Int {
        computePREvents(in: workoutStore.sessions)
            .filter { $0.date >= sevenDaysAgo }
            .count
    }
}

// MARK: - Protection banner

struct ProtectionBanner: View {
    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.m) {
            ZStack {
                Circle()
                    .fill(DesignTokens.Muscle.chest.opacity(0.16))
                    .frame(width: 28, height: 28)
                Image(systemName: "shield.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignTokens.Muscle.chest)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("Lower body protected")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                Text("Heavy activity detected. Showing an upper body session instead.")
                    .font(.footnoteMain)
                    .foregroundStyle(.secondary)
                    .lineSpacing(2)
            }
        }
        .padding(.vertical, DesignTokens.Spacing.m)
        .padding(.horizontal, DesignTokens.Spacing.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.m, style: .continuous)
                .fill(DesignTokens.Muscle.chest.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radius.m, style: .continuous)
                        .strokeBorder(DesignTokens.Muscle.chest.opacity(0.18), lineWidth: 0.5)
                )
        )
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.top, DesignTokens.Spacing.l)
    }
}

// MARK: - UpNextCard

struct UpNextCard: View {
    let template: WorkoutTemplate
    var swapCandidates: [WorkoutTemplate] = []
    var onSwap: ((WorkoutTemplate) -> Void)? = nil

    @EnvironmentObject var workoutStore: WorkoutStore

    private var focusColor: Color {
        DesignTokens.color(for: template.focus)
    }

    var body: some View {
        IOSCard {
            VStack(spacing: 0) {
                // Header row: focus illustration + title + swap menu
                HStack(spacing: DesignTokens.Spacing.m) {
                    WorkoutFocusIcon(template.focus, size: .medium)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(eyebrowText)
                            .eyebrowStyle(tint: focusColor)
                        Text(template.title)
                            .font(.system(size: 22, weight: .bold))
                            .tracking(-0.3)
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                        Text(subtitleText)
                            .font(.footnoteMain)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !swapCandidates.isEmpty {
                        Menu {
                            ForEach(swapCandidates) { candidate in
                                Button(action: { onSwap?(candidate) }) {
                                    Label(candidate.title, systemImage: "arrow.triangle.2.circlepath")
                                }
                            }
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(focusColor)
                                .frame(width: 32, height: 32)
                                .background(
                                    Circle().fill(focusColor.opacity(0.10))
                                )
                                .contentShape(Circle())
                        }
                        .accessibilityLabel("Swap workout")
                    }
                }
                .padding(.horizontal, DesignTokens.Spacing.l)
                .padding(.top, DesignTokens.Spacing.l)
                .padding(.bottom, template.exercises.isEmpty ? DesignTokens.Spacing.m : DesignTokens.Spacing.m)

                // Exercise preview: bespoke illustrations, never SF Symbols.
                if !template.exercises.isEmpty {
                    ExercisePreviewStrip(exercises: template.exercises)
                        .padding(.horizontal, DesignTokens.Spacing.l)
                        .padding(.bottom, DesignTokens.Spacing.m)
                }

                // Primary CTA — gradient on the focus color.
                NavigationLink(destination: WorkoutLoggingView(template: template,
                                                               sessions: workoutStore.sessions)) {
                    HStack(spacing: 8) {
                        Image(systemName: template.kind == .rest ? "leaf.fill" : "play.fill")
                            .font(.system(size: 14, weight: .bold))
                        Text(template.kind == .rest ? "Open rest day" : "Start workout")
                            .font(.system(size: 17, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(
                        RoundedRectangle(cornerRadius: DesignTokens.Radius.m, style: .continuous)
                            .fill(LinearGradient.energy(focusColor))
                    )
                    .ctaShadow(tint: focusColor)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, DesignTokens.Spacing.l)
                .padding(.bottom, DesignTokens.Spacing.l)
            }
        }
    }

    private var eyebrowText: String {
        if template.kind == .rest { return "REST DAY" }
        return template.focus == .lower ? "LOWER BODY" : "UPPER BODY"
    }

    private var subtitleText: String {
        if let mins = template.estimatedMinutes {
            if template.exercises.isEmpty {
                return "~\(mins) min"
            }
            return "~\(mins) min · \(template.exercises.count) exercises"
        }
        return template.exercises.isEmpty ? "" : "\(template.exercises.count) exercises"
    }
}

private struct ExercisePreviewStrip: View {
    let exercises: [ExerciseTemplate]

    /// Cap the inline preview so the card never grows unbounded — Hevy
    /// shows the first 4 with a "+N" overflow chip for the rest.
    private let maxShown = 4

    var body: some View {
        let shown = Array(exercises.prefix(maxShown))
        let overflow = max(0, exercises.count - shown.count)

        HStack(spacing: DesignTokens.Spacing.s) {
            ForEach(shown) { ex in
                ExerciseIcon(name: ex.name, size: .small)
                    .accessibilityLabel(Text(ex.name))
            }
            if overflow > 0 {
                Text("+\(overflow)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: DesignTokens.Radius.s, style: .continuous)
                            .fill(DesignTokens.Surface.muted)
                    )
            }
            Spacer(minLength: 0)
        }
    }
}

// MARK: - StepGoalCard

struct StepGoalCard: View {
    @EnvironmentObject var stepService: HealthKitStepService
    var date: Date = Date()
    var historicalSteps: Int? = nil

    @State private var animatedProgress: Double = 0
    @State private var showingGoalEditor: Bool = false

    private static let shortFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMM d"; return f
    }()

    var body: some View {
        let isToday = Calendar.current.isDateInToday(date)
        let displayedSteps = isToday ? stepService.todaySteps : (historicalSteps ?? 0)
        let progress = min(Double(displayedSteps) / Double(max(stepService.dailyGoal, 1)), 1.0)
        let pct = Int(progress * 100)

        IOSCard {
            Button {
                if isToday { showingGoalEditor = true }
            } label: {
                HStack(spacing: DesignTokens.Spacing.xl) {
                    StepRing(progress: animatedProgress, percent: pct)
                        .frame(width: 104, height: 104)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(isToday
                             ? "Steps Today"
                             : "Steps on \(Self.shortFormatter.string(from: date))")
                            .font(.subhead)
                            .foregroundStyle(.secondary)

                        Text("\(displayedSteps)")
                            .font(.metricLarge)
                            .foregroundStyle(.primary)
                            .monospacedDigit()
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)

                        Text("Goal: \(stepService.dailyGoal)")
                            .font(.footnoteMain)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    Spacer()
                    if isToday {
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(.horizontal, DesignTokens.Spacing.xl)
                .padding(.vertical, DesignTokens.Spacing.l + 2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .onAppear {
            withAnimation(DesignTokens.Motion.celebrate.delay(0.15)) {
                animatedProgress = progress
            }
        }
        .onChange(of: progress) { _, new in
            withAnimation(DesignTokens.Motion.snap) { animatedProgress = new }
        }
        .sheet(isPresented: $showingGoalEditor) {
            StepGoalEditor()
                .presentationDetents([.medium])
        }
    }
}

private struct StepRing: View {
    let progress: Double
    let percent: Int

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.secondary.opacity(0.15), lineWidth: 14)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    LinearGradient.energy(DesignTokens.Activity.hike),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: DesignTokens.Activity.hike.opacity(progress > 0.5 ? 0.45 : 0.15),
                        radius: 8)

            VStack(spacing: 2) {
                Image(systemName: "shoeprints.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(DesignTokens.Activity.hike)
                Text("\(percent)%")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(DesignTokens.Activity.hike)
                    .monospacedDigit()
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Steps progress \(percent) percent of goal"))
    }
}

private struct StepGoalEditor: View {
    @EnvironmentObject var stepService: HealthKitStepService
    @Environment(\.dismiss) private var dismiss
    @State private var draftGoal: Int = 8000

    private let presets: [Int] = [5_000, 7_500, 8_000, 10_000, 12_000, 15_000]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    SectionHeader(title: "Daily Step Goal")

                    IOSCard {
                        VStack(spacing: DesignTokens.Spacing.l) {
                            Text("\(draftGoal)")
                                .font(.metricLarge)
                                .foregroundStyle(.primary)
                                .monospacedDigit()
                                .padding(.top, DesignTokens.Spacing.l)

                            Stepper(value: $draftGoal, in: 1_000...30_000, step: 500) {
                                Text("Steps").font(.bodyMain)
                            }
                            .padding(.horizontal, DesignTokens.Spacing.l)

                            FlowChips(values: presets, selected: $draftGoal)
                                .padding(.horizontal, DesignTokens.Spacing.l)
                                .padding(.bottom, DesignTokens.Spacing.l)
                        }
                    }
                    Spacer(minLength: DesignTokens.Spacing.xxxl)
                }
            }
            .background(DesignTokens.Surface.background.ignoresSafeArea())
            .navigationTitle("Step Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        stepService.dailyGoal = draftGoal
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear { draftGoal = stepService.dailyGoal }
        }
    }
}

private struct FlowChips: View {
    let values: [Int]
    @Binding var selected: Int
    var tint: Color = DesignTokens.Activity.hike

    var body: some View {
        let columns = [GridItem(.adaptive(minimum: 84), spacing: DesignTokens.Spacing.s)]
        LazyVGrid(columns: columns, spacing: DesignTokens.Spacing.s) {
            ForEach(values, id: \.self) { v in
                Button {
                    selected = v
                } label: {
                    Text("\(v)")
                        .font(.footnoteMain)
                        .fontWeight(.semibold)
                        .monospacedDigit()
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(selected == v
                                    ? tint.opacity(0.18)
                                    : DesignTokens.Surface.elevated)
                        .foregroundStyle(selected == v
                                         ? tint
                                         : Color.primary)
                        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.s,
                                                    style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - ActivityGoalsEditor
//
// Three-in-one editor for the daily activity ring targets. Steps writes
// through HealthKitStepService (existing source-of-truth); Move and
// Exercise write through @AppStorage keys that mirror the ones read by
// ActivityRingsCard.

private struct ActivityGoalsEditor: View {
    @EnvironmentObject var stepService: HealthKitStepService
    @Environment(\.dismiss) private var dismiss

    @State private var draftSteps: Int = 8_000
    @State private var draftVolume: Int = 5_000
    @State private var draftMinutes: Int = 30

    @AppStorage("dailyVolumeGoal") private var storedVolumeGoal: Int = 5_000
    @AppStorage("dailyExerciseMinutesGoal") private var storedMinutesGoal: Int = 30

    private let stepPresets: [Int]    = [5_000, 7_500, 8_000, 10_000, 12_000, 15_000]
    private let volumePresets: [Int]  = [2_000, 3_000, 5_000, 7_000, 10_000]
    private let minutesPresets: [Int] = [15, 20, 30, 45, 60]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    goalCard(
                        title: "Daily Step Goal",
                        unit: "steps",
                        tint: DesignTokens.Brand.orange500,
                        range: 1_000...30_000,
                        step: 500,
                        value: $draftSteps,
                        presets: stepPresets
                    )

                    goalCard(
                        title: "Daily Volume Goal",
                        unit: "kg",
                        tint: DesignTokens.Brand.blue500,
                        range: 500...30_000,
                        step: 250,
                        value: $draftVolume,
                        presets: volumePresets
                    )

                    goalCard(
                        title: "Daily Exercise Goal",
                        unit: "minutes",
                        tint: DesignTokens.Muscle.arms,
                        range: 5...240,
                        step: 5,
                        value: $draftMinutes,
                        presets: minutesPresets
                    )

                    Spacer(minLength: DesignTokens.Spacing.xxxl)
                }
            }
            .background(DesignTokens.Surface.background.ignoresSafeArea())
            .navigationTitle("Activity Goals")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        stepService.dailyGoal = draftSteps
                        storedVolumeGoal = draftVolume
                        storedMinutesGoal = draftMinutes
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                draftSteps = stepService.dailyGoal
                draftVolume = storedVolumeGoal
                draftMinutes = storedMinutesGoal
            }
        }
    }

    @ViewBuilder
    private func goalCard(title: String,
                          unit: String,
                          tint: Color,
                          range: ClosedRange<Int>,
                          step: Int,
                          value: Binding<Int>,
                          presets: [Int]) -> some View {
        SectionHeader(title: title)
        IOSCard {
            VStack(spacing: DesignTokens.Spacing.l) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(value.wrappedValue)")
                        .font(.metricLarge)
                        .foregroundStyle(tint)
                        .monospacedDigit()
                    Text(unit)
                        .font(.subhead)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, DesignTokens.Spacing.l)

                Stepper(value: value, in: range, step: step) {
                    Text(unit.capitalized).font(.bodyMain)
                }
                .padding(.horizontal, DesignTokens.Spacing.l)

                FlowChips(values: presets, selected: value, tint: tint)
                    .padding(.horizontal, DesignTokens.Spacing.l)
                    .padding(.bottom, DesignTokens.Spacing.l)
            }
        }
    }
}

// MARK: - ActivityRingsCard
//
// Triple concentric ring (Steps / Move / Exercise) matching the App-onboarding
// home-bold mockup. Steps ring reads from HealthKit; Move ring sums today's
// completed-set volume from logged WorkoutSessions; Exercise ring sums logged
// activity durations plus the workout-timer elapsed time persisted on each
// WorkoutSession. All three goals are stored in @AppStorage and editable via
// the ActivityGoalsEditor sheet.

struct ActivityRingsCard: View {
    @EnvironmentObject var stepService: HealthKitStepService
    let workouts: [WorkoutSession]
    let activities: [ActivityLog]

    /// Daily training-volume target (kg). User-editable via the goals sheet.
    @AppStorage("dailyVolumeGoal") private var volumeGoal: Int = 5_000
    /// Daily exercise-minutes target. User-editable via the goals sheet.
    @AppStorage("dailyExerciseMinutesGoal") private var exerciseMinutesGoal: Int = 30

    @State private var animatedSteps: Double = 0
    @State private var animatedMove: Double = 0
    @State private var animatedExercise: Double = 0
    @State private var showingGoalEditor: Bool = false

    var body: some View {
        let stepsProgress = min(Double(stepService.todaySteps) / Double(max(stepService.dailyGoal, 1)), 1)
        let volume = todaysVolume
        let moveProgress = min(volume / Double(max(volumeGoal, 1)), 1)
        let minutes = todaysExerciseMinutes
        let exerciseProgress = min(minutes / Double(max(exerciseMinutesGoal, 1)), 1)

        IOSCard {
            Button { showingGoalEditor = true } label: {
                HStack(spacing: DesignTokens.Spacing.l) {
                    ZStack {
                        ProgressRing(progress: animatedSteps,
                                     color: DesignTokens.Brand.orange500,
                                     size: 110, stroke: 9)
                        ProgressRing(progress: animatedMove,
                                     color: DesignTokens.Brand.blue500,
                                     size: 86, stroke: 9)
                        ProgressRing(progress: animatedExercise,
                                     color: DesignTokens.Muscle.arms,
                                     size: 62, stroke: 9)
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(DesignTokens.Muscle.arms)
                    }
                    .frame(width: 110, height: 110)

                    VStack(spacing: 6) {
                        ringRow(label: "STEPS",
                                tint: DesignTokens.Brand.orange500,
                                value: "\(stepService.todaySteps)",
                                goal: "/ \(stepService.dailyGoal)")
                        Divider()
                        ringRow(label: "MOVE",
                                tint: DesignTokens.Brand.blue500,
                                value: volumeDisplay(volume),
                                goal: "/ \(volumeGoal) kg")
                        Divider()
                        ringRow(label: "EXERCISE",
                                tint: DesignTokens.Muscle.arms,
                                value: "\(Int(minutes))",
                                goal: "/ \(exerciseMinutesGoal) min")
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, DesignTokens.Spacing.l + 2)
                .padding(.vertical, DesignTokens.Spacing.l + 2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .onAppear {
            withAnimation(DesignTokens.Motion.celebrate.delay(0.15)) {
                animatedSteps = stepsProgress
                animatedMove = moveProgress
                animatedExercise = exerciseProgress
            }
        }
        .onChange(of: stepsProgress) { _, new in
            withAnimation(DesignTokens.Motion.snap) { animatedSteps = new }
        }
        .onChange(of: moveProgress) { _, new in
            withAnimation(DesignTokens.Motion.snap) { animatedMove = new }
        }
        .onChange(of: exerciseProgress) { _, new in
            withAnimation(DesignTokens.Motion.snap) { animatedExercise = new }
        }
        .sheet(isPresented: $showingGoalEditor) {
            ActivityGoalsEditor()
                .presentationDetents([.large])
        }
    }

    @ViewBuilder
    private func ringRow(label: String, tint: Color, value: String, goal: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 11, weight: .bold))
                .tracking(0.6)
                .foregroundStyle(tint)
            Spacer()
            HStack(spacing: 2) {
                Text(value)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                Text(goal)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var todaysVolume: Double {
        workouts.map(\.totalVolume).reduce(0, +)
    }

    private var todaysExerciseMinutes: Double {
        let activityMinutes = activities.reduce(0.0) { acc, log in
            guard let raw = log.values[.duration] else { return acc }
            let normalized = raw.replacingOccurrences(of: ",", with: ".")
            return acc + (Double(normalized.prefix { $0.isNumber || $0 == "." }) ?? 0)
        }
        let workoutMinutes = workouts.reduce(0.0) { acc, session in
            acc + Double(session.durationSeconds ?? 0) / 60.0
        }
        return activityMinutes + workoutMinutes
    }

    private func volumeDisplay(_ value: Double) -> String {
        if value >= 1_000 { return String(format: "%.1fk", value / 1_000) }
        return "\(Int(value))"
    }
}

private struct ProgressRing: View {
    let progress: Double
    let color: Color
    let size: CGFloat
    let stroke: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.18), lineWidth: stroke)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(color, style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: color.opacity(progress > 0.5 ? 0.35 : 0.15), radius: 6)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - RecentPRBanner
//
// Surfaces the most recent set whose e1RM beat the user's prior best for
// that exercise. Hidden when there is no qualifying PR. Layout matches the
// gold-tinted PR pill banner from the home-bold mockup.

// Consecutive-days-with-any-logged-activity counter, walking back from today.
// If today has nothing logged yet, we start from yesterday so the streak
// doesn't reset until the day actually rolls over.

func currentStreak(workouts: [WorkoutSession], activities: [ActivityLog]) -> Int {
    let cal = Calendar.current
    var loggedDays = Set<Date>()
    for w in workouts { loggedDays.insert(cal.startOfDay(for: w.date)) }
    for a in activities { loggedDays.insert(cal.startOfDay(for: a.date)) }

    var day = cal.startOfDay(for: Date())
    if !loggedDays.contains(day) {
        guard let yesterday = cal.date(byAdding: .day, value: -1, to: day) else { return 0 }
        day = yesterday
    }

    var streak = 0
    while loggedDays.contains(day) {
        streak += 1
        guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
        day = prev
    }
    return streak
}

// File-scope PR helper. Walks sessions chronologically tracking each
// exercise's best e1RM and emits a PREvent every time a set strictly beats
// its prior best (first-ever sets are skipped — there's no "prior" to
// compare against). Used by both the hero PR banner (latest event) and
// HomeMetricStrip (events within the trailing 7 days).

private struct PREvent {
    let exerciseName: String
    let muscleGroup: MuscleGroup
    let weight: String
    let reps: String
    let date: Date
    let sessionId: UUID
    let e1RM: Double
}

private func computePREvents(in sessions: [WorkoutSession]) -> [PREvent] {
    var bestByName: [String: Double] = [:]
    var events: [PREvent] = []
    for session in sessions.sorted(by: { $0.date < $1.date }) {
        for log in session.exerciseLogs {
            for set in log.setLogs where set.completed {
                let normalized = set.weight.replacingOccurrences(of: ",", with: ".")
                let w = Double(normalized.prefix { $0.isNumber || $0 == "." }) ?? 0
                let r = Double(set.reps.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? 0
                guard w > 0, r > 0 else { continue }
                let e1 = w * (1.0 + r / 30.0)
                let prev = bestByName[log.name] ?? 0
                if e1 > prev {
                    if prev > 0 {
                        events.append(PREvent(
                            exerciseName: log.name,
                            muscleGroup: log.muscleGroup,
                            weight: set.weight,
                            reps: set.reps,
                            date: session.date,
                            sessionId: session.id,
                            e1RM: e1
                        ))
                    }
                    bestByName[log.name] = e1
                }
            }
        }
    }
    return events
}

struct RecentPRBanner: View {
    let sessions: [WorkoutSession]
    @EnvironmentObject var workoutStore: WorkoutStore

    var body: some View {
        if let pr = computePREvents(in: sessions).last,
           let session = workoutStore.sessions.first(where: { $0.id == pr.sessionId }) {
            NavigationLink(destination: WorkoutSessionDetailView(session: session)) {
                bannerContent(pr: pr)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, DesignTokens.Spacing.l)
            .padding(.top, DesignTokens.Spacing.s + 2)
        }
    }

    @ViewBuilder
    private func bannerContent(pr: PREvent) -> some View {
        HStack(spacing: DesignTokens.Spacing.m) {
            ExerciseIcon(
                ExerciseIllustration.resolve(name: pr.exerciseName,
                                             muscleGroup: pr.muscleGroup),
                size: .small
            )
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11, weight: .bold))
                    Text("NEW PR · \(Self.relative(pr.date))".uppercased())
                        .font(.system(size: 12, weight: .bold))
                        .tracking(0.4)
                }
                .foregroundStyle(DesignTokens.Status.pr)
                Text("\(pr.exerciseName) · \(pr.weight) kg × \(pr.reps)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.vertical, DesignTokens.Spacing.m + 2)
        .background(
            LinearGradient(
                colors: [
                    DesignTokens.Status.pr.opacity(0.18),
                    DesignTokens.Surface.card,
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.m, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.m, style: .continuous)
                .stroke(DesignTokens.Status.pr.opacity(0.35),
                        lineWidth: DesignTokens.Stroke.hairline)
        )
    }

    private static func relative(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "today" }
        if cal.isDateInYesterday(date) { return "yesterday" }
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - DailyActionsCard

struct DailyActionsCard: View {
    let actions: [DailyAction]
    @State private var expanded = false

    var body: some View {
        IOSCard {
            Button(action: {
                withAnimation(DesignTokens.Motion.snap) { expanded.toggle() }
            }) {
                HStack(spacing: 14) {
                    IconBadge(systemName: "checkmark.circle.fill",
                              tint: DesignTokens.Muscle.shoulders)
                    Text("Daily Actions")
                        .font(.titleMedium)
                        .foregroundStyle(.primary)
                    Spacer()
                    Text("\(actions.count)")
                        .font(.subhead)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, DesignTokens.Spacing.l)
                .padding(.vertical, DesignTokens.Spacing.m)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if expanded {
                Divider().padding(.leading, 56)
                ForEach(actions) { action in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(action.title)
                            .font(.subhead)
                            .fontWeight(.medium)
                            .foregroundStyle(.primary)
                        Text(action.detail)
                            .font(.captionMain)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, DesignTokens.Spacing.l)
                    .padding(.vertical, DesignTokens.Spacing.s + 2)
                    if action.id != actions.last?.id {
                        Divider().padding(.leading, DesignTokens.Spacing.l)
                    }
                }
            }
        }
    }
}

// MARK: - ProgressCard

struct ProgressCard: View {
    let engine: ProgressEngine

    private var overallTrend: Double {
        let p = engine.exerciseProgressions()
        guard !p.isEmpty else { return 0 }
        return p.map(\.trendPercent).reduce(0, +) / Double(p.count)
    }

    var body: some View {
        let radarData = engine.radarData()
        let hasData = !engine.exerciseProgressions().isEmpty

        NavigationLink(destination: ProgressDetailView(engine: engine)) {
            IOSCard {
                HStack(spacing: DesignTokens.Spacing.l) {
                    if hasData {
                        RadarChartView(data: radarData, showLabels: false, size: 64)
                            .padding(4)
                    } else {
                        Image(systemName: "chart.radar")
                            .font(.system(size: 28))
                            .foregroundStyle(DesignTokens.Muscle.chest)
                            .frame(width: 64, height: 64)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Strength Balance")
                            .font(.titleMedium)
                            .foregroundStyle(.primary)
                        if hasData && abs(overallTrend) > 0.5 {
                            HStack(spacing: 4) {
                                Image(systemName: overallTrend >= 0
                                      ? "arrow.up.right" : "arrow.down.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(overallTrend >= 0
                                                     ? DesignTokens.Status.success
                                                     : DesignTokens.Status.danger)
                                Text(String(format: "%.1f%% this month", abs(overallTrend)))
                                    .font(.footnoteMain)
                                    .foregroundStyle(.secondary)
                            }
                        } else {
                            Text("Log workouts to see trends")
                                .font(.footnoteMain)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, DesignTokens.Spacing.l)
                .padding(.vertical, DesignTokens.Spacing.m)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Completed Today section

struct CompletedTodaySection: View {
    let workouts: [WorkoutSession]
    let activities: [ActivityLog]

    var body: some View {
        VStack(spacing: 0) {
            SectionHeader(title: "Completed Today")

            VStack(spacing: 0) {
                ForEach(workouts) { session in
                    let isLast = session.id == workouts.last?.id && activities.isEmpty
                    NavigationLink(destination: WorkoutSessionDetailView(session: session)) {
                        completedWorkoutRow(session)
                    }
                    .buttonStyle(.plain)
                    if !isLast {
                        Divider().padding(.leading, 56)
                    }
                }

                ForEach(activities) { activity in
                    let isLast = activity.id == activities.last?.id
                    NavigationLink(destination: ActivityDetailView(activity: activity)) {
                        completedActivityRow(activity)
                    }
                    .buttonStyle(.plain)
                    if !isLast {
                        Divider().padding(.leading, 56)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DesignTokens.Status.success.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous)
                    .stroke(DesignTokens.Status.success.opacity(0.3),
                            lineWidth: DesignTokens.Stroke.normal)
            )
            .padding(.horizontal, DesignTokens.Spacing.l)
        }
    }

    @ViewBuilder
    private func completedWorkoutRow(_ session: WorkoutSession) -> some View {
        HStack(spacing: 14) {
            // Use the focus illustration so completed workouts read as
            // exercises, not generic dumbbell SF Symbols.
            WorkoutFocusIcon(focusForSession(session), size: .small)
            VStack(alignment: .leading, spacing: 2) {
                Text(session.workoutTitle)
                    .font(.titleMedium)
                    .fontWeight(.regular)
                    .foregroundStyle(.primary)
                Text("\(session.exerciseLogs.count) exercises")
                    .font(.footnoteMain)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(DesignTokens.Status.success)
        }
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.vertical, DesignTokens.Spacing.m)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func completedActivityRow(_ activity: ActivityLog) -> some View {
        HStack(spacing: 14) {
            ActivityIcon(activity.type, size: .small)
            VStack(alignment: .leading, spacing: 2) {
                Text(activity.type.rawValue)
                    .font(.titleMedium)
                    .fontWeight(.regular)
                    .foregroundStyle(.primary)
                Text(activity.summary)
                    .font(.footnoteMain)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(DesignTokens.Status.success)
        }
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.vertical, DesignTokens.Spacing.m)
        .contentShape(Rectangle())
    }

    private func focusForSession(_ session: WorkoutSession) -> WorkoutFocus {
        session.workoutTitle.localizedCaseInsensitiveContains("Lower") ? .lower : .upper
    }
}


// MARK: 7.2 Routines screen components
//
// ActiveProgramCard, RoutineCard, TemplatesSection, TemplateCard.

        .padding(.top, DesignTokens.Spacing.s)
    }
}

struct ActiveProgramCard: View {
    let templateCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.m) {
            Text("ACTIVE PROGRAM")
                .font(.system(size: 11, weight: .bold))
                .tracking(0.9)
                .foregroundStyle(.white.opacity(0.85))
            Text("8-Week Strength Block")
                .font(.titleLarge.weight(.heavy))
                .foregroundStyle(.white)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.25))
                    Capsule()
                        .fill(.white)
                        .frame(width: geo.size.width * 0.5)
                }
            }
            .frame(height: 8)
            HStack {
                Text("Week 4 of 8")
                Spacer()
                Text("\(templateCount) routines")
            }
            .font(.captionMain.weight(.semibold))
            .foregroundStyle(.white.opacity(0.85))
        }
        .padding(DesignTokens.Spacing.l)
        .background(
            LinearGradient(
                colors: [DesignTokens.Brand.blue700, DesignTokens.Brand.blue500, DesignTokens.Brand.orange500],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.xl, style: .continuous))
        .shadow(color: DesignTokens.Brand.blue500.opacity(0.25), radius: 22, x: 0, y: 8)
        .padding(.horizontal, DesignTokens.Spacing.l)
        .padding(.bottom, DesignTokens.Spacing.s)
    }
}

// MARK: - RoutineCard

/// Single routine card with day-number badge, title, subtitle, and a stack
/// of mini-illustration badges for the first four exercises.
struct RoutineCard: View {
    let template: WorkoutTemplate

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.m) {
            dayBadge
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
                HStack(spacing: DesignTokens.Spacing.s) {
                    Text(template.title).font(.titleLarge).foregroundStyle(.primary)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                if !template.subtitle.isEmpty {
                    Text(template.subtitle)
                        .font(.subhead).foregroundStyle(.secondary).lineLimit(2)
                }
                if template.kind == .training {
                    exerciseStack
                } else {
                    restDayLabel
                }
            }
        }
        .padding(DesignTokens.Spacing.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DesignTokens.Surface.card)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous))
        .cardSurface(cornerRadius: DesignTokens.Radius.l)
    }

    private var dayBadge: some View {
        let tint = DesignTokens.color(for: template.kind == .training ? template.focus : nil)
        return ZStack {
            RoundedRectangle(cornerRadius: DesignTokens.Radius.m, style: .continuous)
                .fill(LinearGradient.energy(tint))
                .frame(width: 44, height: 44)
            VStack(spacing: 0) {
                Text("DAY")
                    .font(.system(size: 8, weight: .heavy)).tracking(0.6)
                    .foregroundStyle(.white.opacity(0.85))
                Text("\(template.cycleDay)")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
        }
    }

    private var restDayLabel: some View {
        HStack(spacing: 6) {
            Image(systemName: "moon.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(DesignTokens.Muscle.fullBody)
            Text("Rest day").font(.footnoteMain).foregroundStyle(.secondary)
        }
        .padding(.top, 2)
    }

    @ViewBuilder
    private var exerciseStack: some View {
        let preview = Array(template.exercises.prefix(4))
        let remaining = max(0, template.exercises.count - preview.count)

        if preview.isEmpty {
            Text("No exercises yet — tap to add")
                .font(.footnoteMain).foregroundStyle(.secondary).padding(.top, 2)
        } else {
            HStack(spacing: -6) {
                ForEach(preview) { exercise in
                    ExerciseIcon(illustration(for: exercise), size: .small)
                        .overlay(
                            RoundedRectangle(
                                cornerRadius: ExerciseIcon.Size.small.badgeRadius,
                                style: .continuous
                            )
                            .stroke(DesignTokens.Surface.card, lineWidth: 2)
                        )
                }
                if remaining > 0 {
                    Text("+\(remaining)")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                        .padding(.leading, DesignTokens.Spacing.s)
                }
                Spacer(minLength: 0)
            }
            .padding(.top, 2)

            Text("\(template.exercises.count) exercise\(template.exercises.count == 1 ? "" : "s")")
                .font(.captionMain).foregroundStyle(.secondary)
        }
    }

    private func illustration(for ex: ExerciseTemplate) -> ExerciseIllustration {
        ExerciseIllustration.resolve(name: ex.name,
                                     muscleGroup: ex.muscleGroup,
                                     exerciseType: ex.type)
    }
}


// MARK: - TemplatesSection
//
// Browseable program templates. Mirrors the App-onboarding mockup's 2x2
// grid: gradient banner card with title + difficulty subtitle. Cards are
// presentational placeholders for now — wiring them up to seed a routine
// is out of scope for this pass.

struct TemplatesSection: View {
    fileprivate struct Template: Identifiable {
        let id = UUID()
        let title: String
        let difficulty: String
        let useOrange: Bool
    }

    private let templates: [Template] = [
        Template(title: "PPL · 6 day",    difficulty: "Intermediate", useOrange: true),
        Template(title: "5/3/1 BBB",      difficulty: "Advanced",     useOrange: false),
        Template(title: "Upper / Lower",  difficulty: "Beginner",     useOrange: true),
        Template(title: "Full Body 3×",   difficulty: "Beginner",     useOrange: false),
    ]

    private let columns: [GridItem] = [
        GridItem(.flexible(), spacing: DesignTokens.Spacing.s + 2),
        GridItem(.flexible(), spacing: DesignTokens.Spacing.s + 2),
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Templates")
                    .sectionLabelStyle()
                Spacer()
                HStack(spacing: 3) {
                    Text("Browse all")
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(DesignTokens.Muscle.chest)
            }
            .padding(.horizontal, DesignTokens.Spacing.xl)
            .padding(.top, DesignTokens.Spacing.xl)
            .padding(.bottom, DesignTokens.Spacing.s + 2)

            LazyVGrid(columns: columns, spacing: DesignTokens.Spacing.m) {
                ForEach(templates) { template in
                    TemplateCard(template: template)
                }
            }
            .padding(.horizontal, DesignTokens.Spacing.l)
        }
    }
}

private struct TemplateCard: View {
    let template: TemplatesSection.Template

    private var tint: Color {
        template.useOrange ? DesignTokens.Brand.orange500 : DesignTokens.Brand.blue500
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(LinearGradient.energy(tint))
                    .frame(height: 70)
                // Subtle highlight in the upper-left so the gradient lifts.
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [.white.opacity(0.20), .clear],
                            center: .topLeading,
                            startRadius: 4, endRadius: 90
                        )
                    )
                    .frame(height: 70)
                Image(systemName: "flame.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white.opacity(0.95))
                    .padding(10)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(template.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(template.difficulty)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(DesignTokens.Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.m, style: .continuous)
                .fill(DesignTokens.Surface.card)
        )
        .cardSurface(cornerRadius: DesignTokens.Radius.m)
    }
}


// MARK: 7.3 Workout-logging components
//
// WorkoutSummary, WorkoutCompletionView, TimerHeader, SetRowSnapshot,
// EquatableSetRow. HevyExerciseBlock + the logging screen scaffolds stay
// in WorkoutLoggingView.swift because they own the active-session state
// machine (timer ticks, set-completion callbacks, save flow).

// MARK: - Workout Summary value type

struct WorkoutSummary: Identifiable {
    let id = UUID()
    let duration: TimeInterval
    let exerciseCount: Int
    let totalVolume: Double
    let weightUnit: String
    let prs: [(name: String, e1RM: Double)]

    var formattedDuration: String {
        let m = Int(duration) / 60
        let s = Int(duration) % 60
        return s == 0 ? "\(m) min" : "\(m) min \(s) sec"
    }

    var formattedVolume: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return "\(formatter.string(from: NSNumber(value: totalVolume)) ?? "\(Int(totalVolume))") \(weightUnit)"
    }
}

// MARK: - Workout Completion View

struct WorkoutCompletionView: View {
    let summary: WorkoutSummary
    let onDone: () -> Void

    @State private var checkmarkScale: CGFloat = 0.3
    @State private var checkmarkOpacity: Double = 0

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: DesignTokens.Spacing.m) {
                ZStack {
                    Circle()
                        .fill(DesignTokens.Status.success.opacity(0.14))
                        .frame(width: 96, height: 96)
                    Circle()
                        .fill(DesignTokens.Status.success.opacity(0.20))
                        .frame(width: 72, height: 72)
                    Image(systemName: "checkmark")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(DesignTokens.Status.success)
                }
                .scaleEffect(checkmarkScale)
                .opacity(checkmarkOpacity)
                .padding(.top, DesignTokens.Spacing.xxl + 4)
                .onAppear {
                    withAnimation(DesignTokens.Motion.celebrate) {
                        checkmarkScale = 1.0
                        checkmarkOpacity = 1.0
                    }
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                }
                VStack(spacing: 4) {
                    Text("Workout complete")
                        .font(.system(size: 26, weight: .bold))
                        .tracking(-0.4)
                        .foregroundStyle(.primary)
                    Text("Nice work — logged and saved.")
                        .font(.subhead)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, DesignTokens.Spacing.xxl - 4)

            IOSCard {
                HStack(spacing: 0) {
                    statCell(value: summary.formattedDuration, label: "Duration")
                    StatDivider()
                    statCell(value: "\(summary.exerciseCount)", label: "Exercises")
                    StatDivider()
                    statCell(value: summary.formattedVolume, label: "Volume")
                }
                .padding(.vertical, DesignTokens.Spacing.l)
            }

            if !summary.prs.isEmpty {
                SectionHeader(title: "Personal Records")
                IOSCard {
                    ForEach(summary.prs, id: \.name) { pr in
                        HStack(spacing: DesignTokens.Spacing.m) {
                            ExerciseIcon(name: pr.name, size: .small)
                            Text(pr.name)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.primary)
                            Spacer()
                            HStack(spacing: 4) {
                                Image(systemName: "trophy.fill")
                                    .font(.system(size: 11, weight: .bold))
                                Text(String(format: "%.1f \(summary.weightUnit) e1RM", pr.e1RM))
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                            }
                            .foregroundStyle(DesignTokens.Status.pr)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                Capsule().fill(DesignTokens.Status.pr.opacity(0.14))
                            )
                        }
                        .padding(.horizontal, DesignTokens.Spacing.l)
                        .padding(.vertical, DesignTokens.Spacing.m)
                        if pr.name != summary.prs.last?.name {
                            Divider().padding(.leading, 56)
                        }
                    }
                }
            }

            Spacer()

            Button(action: onDone) {
                Text("Done")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(
                        RoundedRectangle(cornerRadius: DesignTokens.Radius.m, style: .continuous)
                            .fill(LinearGradient.energy(DesignTokens.Status.success))
                    )
                    .foregroundStyle(.white)
                    .ctaShadow(tint: DesignTokens.Status.success)
            }
            .buttonStyle(.plain)
            .padding(DesignTokens.Spacing.l)
        }
        .background(DesignTokens.Surface.background.ignoresSafeArea())
    }

    @ViewBuilder
    private func statCell(value: String, label: String) -> some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Timer Header (perf-isolated)
//
// Owns its own elapsed-seconds state and Timer.publish so the parent view
// doesn't re-render every second. The parent only reads back the elapsed
// total via a binding when it needs to (on save).

struct TimerHeader: View {
    let title: String
    let estimatedMinutes: Int?
    let canFinish: Bool
    /// Called when the user taps Finish. Receives the current elapsed seconds
    /// so the parent never needs to subscribe to the per-second tick.
    let onFinish: (Int) -> Void

    /// Reference type holds the running counter outside of SwiftUI state so
    /// the parent isn't invalidated even via a binding write each second.
    private final class SecondsBox { var value: Int = 0 }
    @State private var localSeconds: Int = 0
    @State private var box = SecondsBox()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var timerString: String {
        let m = localSeconds / 60
        let s = localSeconds % 60
        return String(format: "%d:%02d", m, s)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
            HStack {
                Text(title.uppercased())
                    .font(.system(size: 13, weight: .bold))
                    .tracking(0.5)
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1)

                Spacer()

                HStack(spacing: 6) {
                    Circle()
                        .fill(DesignTokens.Status.danger)
                        .frame(width: 6, height: 6)
                    Text("REC")
                        .font(.system(size: 12, weight: .bold))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(.white.opacity(0.18), in: Capsule())
            }

            HStack(alignment: .firstTextBaseline, spacing: 14) {
                Text(localSeconds == 0
                     ? "0:00"
                     : timerString)
                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                    .tracking(-1)
                    .monospacedDigit()
                    .contentTransition(.numericText())

                Text(estimatedMinutes.map { "~\($0) min" } ?? "live session")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.80))

                Spacer()

                Button(action: { onFinish(box.value) }) {
                    Text("Finish")
                        .font(.subhead.weight(.bold))
                        .foregroundStyle(canFinish ? DesignTokens.Brand.orange500 : .white.opacity(0.55))
                }
                .disabled(!canFinish)
            }

            GeometryReader { geo in
                let progress = estimatedMinutes.map { min(Double(localSeconds) / Double(max($0 * 60, 1)), 1.0) } ?? 0
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.22))
                    Capsule()
                        .fill(DesignTokens.Brand.orange500)
                        .frame(width: geo.size.width * progress)
                }
            }
            .frame(height: 6)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, DesignTokens.Spacing.l + 2)
        .padding(.top, DesignTokens.Spacing.l)
        .padding(.bottom, DesignTokens.Spacing.m)
        .background(
            LinearGradient(
                colors: [DesignTokens.Brand.blue700, DesignTokens.Brand.blue500],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .onReceive(ticker) { _ in
            localSeconds += 1
            box.value = localSeconds
        }
    }
}

// MARK: - Set Row (Equatable, isolated redraw scope)
//
// Each row carries an Equatable snapshot of the set's data. We compare
// snapshots so SwiftUI's diff skips redrawing the row whenever an unrelated
// row's binding changes.

struct SetRowSnapshot: Equatable {
    let setNumber: Int
    let completed: Bool
    let reps: String
    let weight: String
    let prevDisplay: String
    let exerciseType: ExerciseType
    let bestPreviousE1RM: Double?
    let weightUnit: String
}

struct EquatableSetRow: View, Equatable {
    let snapshot: SetRowSnapshot
    let onWeightChange: (String) -> Void
    let onRepsChange: (String) -> Void
    let onToggleCompleted: () -> Void
    let onShowPlateCalculator: () -> Void

    static func == (lhs: EquatableSetRow, rhs: EquatableSetRow) -> Bool {
        lhs.snapshot == rhs.snapshot
    }

    private var currentE1RM: Double? {
        let w = Double(snapshot.weight.replacingOccurrences(of: ",", with: ".").prefix { $0.isNumber || $0 == "." }) ?? 0
        let r = Int(snapshot.reps.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? 0
        guard w > 0, r > 0 else { return nil }
        return w * (1.0 + Double(r) / 30.0)
    }

    private var isPR: Bool {
        guard let best = snapshot.bestPreviousE1RM,
              let current = currentE1RM else { return false }
        return current > best
    }

    var body: some View {
        HStack(spacing: 0) {
            // Set bullet — cleaner circle, fills with success on completion.
            ZStack {
                Circle()
                    .fill(snapshot.completed
                          ? AnyShapeStyle(LinearGradient.energy(DesignTokens.Status.success))
                          : AnyShapeStyle(Color.secondary.opacity(0.13)))
                    .frame(width: 26, height: 26)
                Text("\(snapshot.setNumber)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(snapshot.completed ? .white : .secondary)
                    .monospacedDigit()
            }
            .frame(width: 44)

            Text(snapshot.prevDisplay)
                .font(.footnoteMain)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(1)

            // Weight
            TextField("0", text: Binding(
                get: { snapshot.weight },
                set: onWeightChange
            ))
            .keyboardType(.decimalPad)
            .multilineTextAlignment(.center)
            .frame(width: 64)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.s, style: .continuous)
                    .fill(snapshot.completed
                          ? DesignTokens.Status.success.opacity(0.14)
                          : Color(.tertiarySystemBackground))
            )

            // Reps
            TextField("0", text: Binding(
                get: { snapshot.reps },
                set: onRepsChange
            ))
            .keyboardType(.default)
            .multilineTextAlignment(.center)
            .frame(width: 96)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.s, style: .continuous)
                    .fill(snapshot.completed
                          ? DesignTokens.Status.success.opacity(0.14)
                          : Color(.tertiarySystemBackground))
            )
            .padding(.leading, 6)

            if isPR {
                Text("PR")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(DesignTokens.Status.pr)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 3)
                    .background(DesignTokens.Status.pr.opacity(0.18))
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.xs, style: .continuous))
                    .padding(.leading, 4)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                    .onAppear { UINotificationFeedbackGenerator().notificationOccurred(.success) }
            }

            // Completion checkmark
            Button(action: onToggleCompleted) {
                ZStack {
                    Circle()
                        .strokeBorder(snapshot.completed ? Color.clear : Color(.systemGray4),
                                      lineWidth: DesignTokens.Stroke.normal + 0.5)
                        .background(
                            Circle().fill(snapshot.completed
                                          ? AnyShapeStyle(LinearGradient.energy(DesignTokens.Status.success))
                                          : AnyShapeStyle(Color.clear))
                        )
                        .frame(width: 28, height: 28)
                    if snapshot.completed {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
            }
            .buttonStyle(.plain)
            .frame(width: 40)
        }
        .padding(.horizontal, DesignTokens.Spacing.m)
        .padding(.vertical, 9)
        .background(
            // Gradient progress per set: completed rows pick up a faint
            // success tint (gentler than a solid fill).
            snapshot.completed
            ? AnyShapeStyle(LinearGradient.rowProgress(DesignTokens.Status.success))
            : AnyShapeStyle(Color.clear)
        )
        .contentShape(Rectangle())
        .contextMenu {
            if snapshot.exerciseType == .weight {
                Button(action: onShowPlateCalculator) {
                    Label("Plate Calculator", systemImage: "scalemass")
                }
            }
        }
    }
}


// MARK: 7.4 History screen components
//
// HistoryFilterBar, HistoryFilterPill, CustomCalendarView, CalendarDayCell.

// MARK: - HistoryFilterBar

struct HistoryFilterBar: View {
    @Binding var selection: HistoryFilter

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignTokens.Spacing.s) {
                ForEach(HistoryFilter.allCases) { filter in
                    HistoryFilterPill(title: filter.rawValue, isSelected: selection == filter) {
                        withAnimation(DesignTokens.Motion.snap) { selection = filter }
                    }
                }
            }
            .padding(.horizontal, DesignTokens.Spacing.l)
        }
        .padding(.bottom, DesignTokens.Spacing.s)
    }
}

private struct HistoryFilterPill: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isSelected ? Color.white : .secondary)
                .padding(.horizontal, DesignTokens.Spacing.l)
                .padding(.vertical, DesignTokens.Spacing.s)
                .background(background)
                .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    @ViewBuilder
    private var background: some View {
        if isSelected {
            Capsule(style: .continuous).fill(LinearGradient.energy(DesignTokens.Muscle.chest))
        } else {
            Capsule(style: .continuous).fill(DesignTokens.Surface.elevated)
        }
    }
}

// MARK: - CustomCalendarView

/// Logged days display a thin muscle-group gradient ring instead of the
/// previous filled green dot — selection still fills, today still tints.
struct CustomCalendarView: View {
    @Binding var selectedDate: Date
    let dayTints: [String: Color]
    @State private var currentMonth: Date = Date()

    private static let daysOfWeek = ["S", "M", "T", "W", "T", "F", "S"]
    private static let columns = Array(repeating: GridItem(.flexible()), count: 7)

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.m) {
            monthHeader
            LazyVGrid(columns: Self.columns, spacing: DesignTokens.Spacing.s) {
                ForEach(Array(Self.daysOfWeek.enumerated()), id: \.offset) { _, day in
                    Text(day)
                        .font(.captionMain.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }
            dayGrid
        }
        .padding(DesignTokens.Spacing.l)
    }

    private var monthHeader: some View {
        HStack {
            monthChevron(systemName: "chevron.left", label: "Previous month", delta: -1)
                .padding(.trailing, DesignTokens.Spacing.l)
            Spacer()
            Text(monthYearString(currentMonth))
                .font(.titleMedium)
                .foregroundStyle(.primary)
            Spacer()
            monthChevron(systemName: "chevron.right", label: "Next month", delta: 1)
                .padding(.leading, DesignTokens.Spacing.l)
        }
        .padding(.horizontal, DesignTokens.Spacing.s)
    }

    private func monthChevron(systemName: String, label: String, delta: Int) -> some View {
        Button {
            withAnimation(DesignTokens.Motion.smooth) {
                currentMonth = Calendar.current.date(byAdding: .month, value: delta, to: currentMonth) ?? currentMonth
            }
        } label: {
            Image(systemName: systemName)
                .foregroundStyle(DesignTokens.Muscle.chest)
                .padding(.vertical, DesignTokens.Spacing.s)
        }
        .accessibilityLabel(label)
    }

    private var dayGrid: some View {
        let days = daysInMonth()
        let padding = firstWeekday() - 1
        return LazyVGrid(columns: Self.columns, spacing: DesignTokens.Spacing.s) {
            ForEach(0..<padding, id: \.self) { idx in
                Color.clear.frame(height: 36).id("pad-\(idx)")
            }
            ForEach(days, id: \.self) { date in
                CalendarDayCell(
                    date: date,
                    isSelected: Calendar.current.isDate(date, inSameDayAs: selectedDate),
                    isToday: Calendar.current.isDateInToday(date),
                    tint: dayTints[WorkoutSession.calendarDateString(for: date)]
                ) {
                    withAnimation(DesignTokens.Motion.snap) { selectedDate = date }
                }
            }
        }
    }

    private func daysInMonth() -> [Date] {
        let calendar = Calendar.current
        guard let start = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth)),
              let range = calendar.range(of: .day, in: .month, for: start) else { return [] }
        return range.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: start) }
    }

    private func firstWeekday() -> Int {
        let calendar = Calendar.current
        guard let start = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth)) else { return 1 }
        return calendar.component(.weekday, from: start)
    }

    private func monthYearString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMMM yyyy"
        return f.string(from: date)
    }
}

// MARK: - CalendarDayCell

/// Logged days draw a gradient ring rather than a filled marker so the
/// number reads as primary content; the ring is purely an accent.
private struct CalendarDayCell: View {
    let date: Date
    let isSelected: Bool
    let isToday: Bool
    let tint: Color?
    let action: () -> Void

    private let cellSize: CGFloat = 34

    var body: some View {
        Button(action: action) {
            ZStack {
                if let tint, !isSelected {
                    Circle().strokeBorder(LinearGradient.energy(tint), lineWidth: 2)
                }
                if isSelected {
                    Circle().fill(LinearGradient.energy(DesignTokens.Muscle.chest))
                } else if isToday && tint == nil {
                    Circle().fill(Color.secondary.opacity(0.15))
                }
                Text("\(Calendar.current.component(.day, from: date))")
                    .font(.system(size: 16, weight: (isSelected || isToday) ? .semibold : .regular))
                    .foregroundStyle(textColor)
            }
            .frame(width: cellSize, height: cellSize)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityText)
    }

    private var textColor: Color {
        if isSelected { return .white }
        if isToday { return DesignTokens.Muscle.chest }
        return .primary
    }

    private var accessibilityText: String {
        let f = DateFormatter(); f.dateStyle = .full
        var label = f.string(from: date)
        if tint != nil { label += ", logged" }
        if isToday { label += ", today" }
        return label
    }
}


// MARK: 7.5 Profile screen components
//
// StatPill, StatDivider — small pieces shared by the profile header.

// MARK: - Stat pill / divider
//
// The triplet that sits in the profile header. Pill is intentionally
// quiet \u2014 the metric carries the eye, the label sits below in tracking-
// open caps. Divider is hairline so the row reads as one visual unit
// rather than three pinned chips.

struct StatPill: View {
    let value: String
    let label: String
    let tint: Color

    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, DesignTokens.Spacing.s)
    }
}

struct StatDivider: View {
    var body: some View {
        Rectangle()
            .fill(DesignTokens.Surface.divider)
            .frame(width: 0.5, height: 32)
    }
}


// MARK: 8 Weekly cycle strip
//
// WeeklyCycleStrip, WeeklyCycleDayCell, WeeklyCycleEditor.
//
// Compact 7-day rotation surface for the Routines tab. Each day cell shows
// the focus-tinted illustration of whatever WorkoutTemplate is scheduled
// for that weekday (or a moon glyph for rest, or a dashed empty slot).
// Today's column is outlined in the brand blue and labelled with a soft
// "TODAY" eyebrow so the user always knows where the cursor is on the
// calendar without reading dates. Tapping a cell opens WeeklyCycleEditor,
// a half-sheet that lists the available templates plus a "Rest" and a
// "Clear day" row — the same affordance the existing RoutineCard uses, so
// the editing model feels native to people already familiar with that
// screen.
//
// Empty (unscheduled) days collapse to a dashed-stroke placeholder rather
// than being hidden — we want the user to see the gap and feel the pull
// to fill it. The strip is layout-only; persistence is the caller's job
// (it owns the [Int: WorkoutTemplate.ID] mapping and a closure for
// commits).

/// 7-day weekly rotation strip. Day 0 is Monday by convention to match
/// European week starts; pass `weekStart: .sunday` to flip it.
struct WeeklyCycleStrip: View {
    enum WeekStart { case monday, sunday }

    /// Templates available for scheduling. Order is preserved when the
    /// editor sheet renders its picker rows.
    let templates: [WorkoutTemplate]

    /// Day-of-week (0...6, indexed from `weekStart`) → template id.
    /// Missing keys are treated as empty / unscheduled.
    let schedule: [Int: WorkoutTemplate.ID]

    /// Commit a new value for a day. `nil` clears the day.
    let onAssign: (_ day: Int, _ templateID: WorkoutTemplate.ID?) -> Void

    var weekStart: WeekStart = .monday

    @State private var editingDay: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
            HStack(alignment: .firstTextBaseline) {
                Text("Weekly cycle".uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
                Spacer()
                if let next = nextScheduledDay {
                    Text(nextLabel(for: next))
                        .font(.captionMain)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, DesignTokens.Spacing.l)

            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { offset in
                    WeeklyCycleDayCell(
                        label: dayLabel(for: offset),
                        isToday: offset == todayOffset,
                        template: template(for: offset)
                    )
                    .onTapGesture { editingDay = offset }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel(accessibilityLabel(offset: offset))
                }
            }
            .padding(.horizontal, DesignTokens.Spacing.l)
        }
        .padding(.vertical, DesignTokens.Spacing.m)
        .background(DesignTokens.Surface.card)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous))
        .cardSurface(cornerRadius: DesignTokens.Radius.l)
        .sheet(item: Binding(
            get: { editingDay.map(EditingDay.init) },
            set: { editingDay = $0?.value }
        )) { wrapped in
            WeeklyCycleEditor(
                day: wrapped.value,
                dayName: fullDayName(for: wrapped.value),
                templates: templates,
                currentSelection: schedule[wrapped.value],
                onSelect: { id in
                    onAssign(wrapped.value, id)
                    editingDay = nil
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    // MARK: helpers

    private struct EditingDay: Identifiable {
        let value: Int
        var id: Int { value }
    }

    private func template(for day: Int) -> WorkoutTemplate? {
        guard let id = schedule[day] else { return nil }
        return templates.first { $0.id == id }
    }

    private var todayOffset: Int {
        let cal = Calendar.current
        let weekday = cal.component(.weekday, from: Date()) // 1=Sun ... 7=Sat
        switch weekStart {
        case .monday: return (weekday + 5) % 7   // Mon=0
        case .sunday: return weekday - 1          // Sun=0
        }
    }

    private var nextScheduledDay: Int? {
        for i in 0..<7 {
            let d = (todayOffset + i) % 7
            if let t = template(for: d), t.kind == .training { return d }
        }
        return nil
    }

    private func nextLabel(for day: Int) -> String {
        if day == todayOffset { return "Next: today" }
        return "Next: \(fullDayName(for: day))"
    }

    private func dayLabel(for offset: Int) -> String {
        let symbols = Calendar.current.shortStandaloneWeekdaySymbols
        // shortStandaloneWeekdaySymbols is Sun-first; remap.
        let sundayFirstIndex: Int = {
            switch weekStart {
            case .monday: return (offset + 1) % 7   // Mon=1, ..., Sun=0
            case .sunday: return offset
            }
        }()
        guard symbols.indices.contains(sundayFirstIndex) else { return "" }
        return String(symbols[sundayFirstIndex].prefix(3)).uppercased()
    }

    private func fullDayName(for offset: Int) -> String {
        let symbols = Calendar.current.standaloneWeekdaySymbols
        let sundayFirstIndex: Int = {
            switch weekStart {
            case .monday: return (offset + 1) % 7
            case .sunday: return offset
            }
        }()
        return symbols.indices.contains(sundayFirstIndex) ? symbols[sundayFirstIndex] : ""
    }

    private func accessibilityLabel(offset: Int) -> String {
        let dayName = fullDayName(for: offset)
        guard let t = template(for: offset) else { return "\(dayName), no workout scheduled, tap to assign" }
        if t.kind == .rest { return "\(dayName), rest day, tap to change" }
        return "\(dayName), \(t.title), tap to change"
    }
}

/// Single column in `WeeklyCycleStrip`. Renders the eyebrow label on top,
/// the focus illustration in the middle, and the routine name underneath.
/// Empty days fall back to a dashed-stroke square so the gap is visible.
struct WeeklyCycleDayCell: View {
    let label: String
    let isToday: Bool
    let template: WorkoutTemplate?

    var body: some View {
        VStack(spacing: 6) {
            Text(label)
                .font(.system(size: 10, weight: .heavy))
                .tracking(0.6)
                .foregroundStyle(isToday ? DesignTokens.Brand.blue500 : .secondary)
            illustration
            Text(name)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(nameColor)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var illustration: some View {
        ZStack {
            RoundedRectangle(cornerRadius: DesignTokens.Radius.m, style: .continuous)
                .fill(fillStyle)
            RoundedRectangle(cornerRadius: DesignTokens.Radius.m, style: .continuous)
                .strokeBorder(strokeStyle, lineWidth: strokeWidth)
            content
        }
        .aspectRatio(1, contentMode: .fit)
        .overlay(alignment: .topTrailing) {
            if isToday {
                Circle()
                    .fill(DesignTokens.Brand.blue500)
                    .frame(width: 6, height: 6)
                    .padding(4)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let t = template {
            switch t.kind {
            case .rest:
                Image(systemName: "moon.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.secondary)
            case .training:
                WorkoutFocusIcon(t.focus, size: .small)
            }
        } else {
            Image(systemName: "plus")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
    }

    private var fillStyle: AnyShapeStyle {
        guard let t = template else { return AnyShapeStyle(Color.clear) }
        if t.kind == .rest { return AnyShapeStyle(DesignTokens.Surface.muted) }
        return AnyShapeStyle(DesignTokens.color(for: t.focus).opacity(0.12))
    }

    private var strokeStyle: AnyShapeStyle {
        if isToday { return AnyShapeStyle(DesignTokens.Brand.blue500) }
        if template == nil {
            return AnyShapeStyle(DesignTokens.Surface.divider)
        }
        return AnyShapeStyle(Color.clear)
    }

    private var strokeWidth: CGFloat {
        if isToday { return 1.5 }
        if template == nil { return 1 }
        return 0
    }

    private var name: String {
        guard let t = template else { return "—" }
        return t.kind == .rest ? "Rest" : t.title
    }

    private var nameColor: Color {
        guard let t = template else { return .secondary }
        if t.kind == .rest { return .secondary }
        return DesignTokens.color(for: t.focus)
    }
}

/// Half-sheet shown when a day cell is tapped. Lists every available
/// template, plus an explicit "Rest day" row and a destructive "Clear
/// day" row at the bottom. The currently-scheduled value is checkmarked.
struct WeeklyCycleEditor: View {
    let day: Int
    let dayName: String
    let templates: [WorkoutTemplate]
    let currentSelection: WorkoutTemplate.ID?
    let onSelect: (WorkoutTemplate.ID?) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(templates) { t in
                        Button {
                            onSelect(t.id)
                        } label: {
                            row(for: t)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Section {
                    Button(role: .destructive) {
                        onSelect(nil)
                    } label: {
                        HStack(spacing: DesignTokens.Spacing.m) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(.tertiary)
                                .frame(width: 36, height: 36)
                            Text("Clear day")
                                .font(.titleMedium)
                            Spacer()
                            if currentSelection == nil {
                                Image(systemName: "checkmark")
                                    .font(.footnote.weight(.bold))
                                    .foregroundStyle(DesignTokens.Brand.blue500)
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(dayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private func row(for t: WorkoutTemplate) -> some View {
        HStack(spacing: DesignTokens.Spacing.m) {
            ZStack {
                RoundedRectangle(cornerRadius: DesignTokens.Radius.s, style: .continuous)
                    .fill(t.kind == .rest
                          ? AnyShapeStyle(DesignTokens.Surface.muted)
                          : AnyShapeStyle(DesignTokens.color(for: t.focus).opacity(0.14)))
                    .frame(width: 36, height: 36)
                if t.kind == .rest {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                } else {
                    WorkoutFocusIcon(t.focus, size: .small)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(t.title).font(.titleMedium)
                if !t.subtitle.isEmpty {
                    Text(t.subtitle)
                        .font(.captionMain)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            if currentSelection == t.id {
                Image(systemName: "checkmark")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(DesignTokens.Brand.blue500)
            }
        }
        .padding(.vertical, 2)
    }
}


// MARK: 9 Activity quick-log sheet
//
// ActivityQuickLogSheet, ActivityTypeTile, ActivityDurationStepper.
//
// One-screen form for logging non-strength activities (cycling, hiking,
// swimming, yoga, sauna, massage, etc.). The hierarchy is: pick a type
// from a 4-column grid of gradient tiles, then dial in a duration, then
// commit. We deliberately don't ask for distance or HR here — that
// belongs in the per-activity detail editor; this is the "I just got
// back from yoga, let me tap-tap-done" surface.
//
// The save button stays disabled until a type is picked, which is the
// only required field. Duration defaults to a reasonable per-type
// baseline (45 min for hike, 20 min for sauna, etc.) so most logs are
// two taps. The host owns the model: pass an `onSave` closure that takes
// the picked ActivityType and the chosen minutes; we don't try to
// allocate ActivityLog ourselves because its values dictionary is
// owned by the app's persistence layer.

/// Quick-add sheet for non-strength activities. Designed for the "+"
/// button on the Activity tab; presents medium height, one screen, no
/// scrolling for the common case.
struct ActivityQuickLogSheet: View {
    /// Subset of ActivityType to expose. Pass `ActivityType.allCases`
    /// to show everything; pass a curated list to feature recents at
    /// the top.
    let activityTypes: [ActivityType]

    /// Commit handler. Sheet dismisses itself after this fires.
    let onSave: (_ type: ActivityType, _ minutes: Int) -> Void

    @State private var selected: ActivityType?
    @State private var minutes: Int = 30

    @Environment(\.dismiss) private var dismiss

    init(
        activityTypes: [ActivityType],
        onSave: @escaping (ActivityType, Int) -> Void
    ) {
        self.activityTypes = activityTypes
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.l) {
                typeGrid
                if selected != nil {
                    durationSection
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
                Spacer(minLength: 0)
            }
            .padding(DesignTokens.Spacing.l)
            .background(DesignTokens.Surface.background.ignoresSafeArea())
            .navigationTitle("Log activity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let s = selected else { return }
                        onSave(s, minutes)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(selected == nil)
                }
            }
            .animation(.spring(response: 0.32, dampingFraction: 0.85), value: selected)
        }
    }

    // MARK: type grid

    private var typeGrid: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
            Text("ACTIVITY")
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(.secondary)
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4),
                spacing: 10
            ) {
                ForEach(activityTypes, id: \.self) { type in
                    ActivityTypeTile(
                        type: type,
                        isSelected: selected == type
                    )
                    .onTapGesture {
                        selected = type
                        minutes = Self.defaultMinutes(for: type)
                    }
                }
            }
        }
    }

    // MARK: duration

    private var durationSection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.s) {
            Text("DURATION")
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(.secondary)
            ActivityDurationStepper(minutes: $minutes)
        }
    }

    // MARK: defaults

    /// Per-activity baseline durations so the stepper opens at a
    /// reasonable starting value rather than always 30. These are
    /// median session lengths, not recommendations.
    static func defaultMinutes(for type: ActivityType) -> Int {
        switch type {
        case .hike:       return 60
        case .cycling:    return 45
        case .bouldering: return 60
        case .swimming:   return 30
        case .yoga:       return 30
        case .spinning:   return 45
        case .sauna:      return 20
        case .massage:    return 60
        }
    }
}

/// Grid tile for picking an activity type. Selected state pulls the
/// tile's tint into the background and adds a thin colored stroke;
/// unselected tiles are quiet on `Surface.muted` so the active choice
/// reads loudest.
struct ActivityTypeTile: View {
    let type: ActivityType
    let isSelected: Bool

    var body: some View {
        let tint = DesignTokens.color(for: type)
        return VStack(spacing: 6) {
            ActivityIcon(type, size: .small)
            Text(type.rawValue)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(isSelected ? tint : .primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.m, style: .continuous)
                .fill(isSelected ? AnyShapeStyle(tint.opacity(0.14))
                                 : AnyShapeStyle(DesignTokens.Surface.muted))
        )
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.m, style: .continuous)
                .strokeBorder(isSelected ? tint : .clear, lineWidth: 1.5)
        )
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(type.rawValue))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// Two-button stepper around a large minutes readout. Steps in 5-minute
/// increments and clamps to a sane 5...300 range — anything longer is
/// almost certainly an entry mistake, and the long-press of the +
/// button still lets motivated users escape that ceiling via the
/// freeform editor downstream.
struct ActivityDurationStepper: View {
    @Binding var minutes: Int

    var step: Int = 5
    var range: ClosedRange<Int> = 5...300

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.l) {
            stepButton(systemName: "minus", enabled: minutes > range.lowerBound) {
                minutes = max(range.lowerBound, minutes - step)
            }
            VStack(spacing: 2) {
                Text("\(minutes)")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                Text(minutes == 1 ? "minute" : "minutes")
                    .font(.captionMain)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            stepButton(systemName: "plus", enabled: minutes < range.upperBound) {
                minutes = min(range.upperBound, minutes + step)
            }
        }
        .padding(.vertical, DesignTokens.Spacing.m)
        .frame(maxWidth: .infinity)
        .background(DesignTokens.Surface.card)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.l, style: .continuous))
        .cardSurface(cornerRadius: DesignTokens.Radius.l)
    }

    @ViewBuilder
    private func stepButton(systemName: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(enabled ? DesignTokens.Brand.blue500 : .tertiary)
                .frame(width: 44, height: 44)
                .background(
                    Circle().fill(DesignTokens.Surface.muted)
                )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(systemName == "plus" ? "Add 5 minutes" : "Remove 5 minutes")
    }
}

