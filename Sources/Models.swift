import Foundation
import SwiftUI
import SwiftData

// MARK: - Meal Type & Apple HIG Color System

enum MealType: String, CaseIterable, Identifiable, Codable {
    case breakfast = "Breakfast"
    case lunch = "Lunch"
    case snacks = "Snacks"
    case dinner = "Dinner"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .breakfast: return "sun.max.fill"
        case .lunch:     return "fork.knife"
        case .snacks:    return "bolt.heart.fill"
        case .dinner:    return "moon.stars.fill"
        }
    }

    var defaultHour: Int {
        switch self {
        case .breakfast: return 8
        case .lunch:     return 13
        case .snacks:    return 16
        case .dinner:    return 20
        }
    }

    /// Apple Health dark-mode vibrant meal badge gradients
    var gradientColors: [Color] {
        switch self {
        case .breakfast:
            return [Color(red: 1.00, green: 0.62, blue: 0.04), Color(red: 1.00, green: 0.27, blue: 0.23)] // System Orange -> Red
        case .lunch:
            return [Color(red: 0.19, green: 0.82, blue: 0.35), Color(red: 0.00, green: 0.78, blue: 0.75)] // System Green -> Mint
        case .snacks:
            return [Color(red: 0.39, green: 0.82, blue: 1.00), Color(red: 0.04, green: 0.52, blue: 1.00)] // System Cyan -> Blue
        case .dinner:
            return [Color(red: 0.37, green: 0.36, blue: 0.90), Color(red: 0.75, green: 0.35, blue: 0.95)] // System Indigo -> Purple
        }
    }

    static func forHour(_ hour: Int) -> MealType {
        switch hour {
        case 5...10:  return .breakfast
        case 11...14: return .lunch
        case 15...17: return .snacks
        case 18...23: return .dinner
        default:      return .snacks
        }
    }
}

/// Unified Apple Fitness & Apple Health dark-mode semantic color tokens
enum HealthRingColors {
    // Apple Fitness Move Ring (Pink-Red)
    static let calories          = Color(red: 0.98, green: 0.07, blue: 0.31) // #FA114F
    static let caloriesSecondary = Color(red: 1.00, green: 0.23, blue: 0.19) // #FF3B30

    // Apple Fitness Exercise Ring (Neon Chartreuse-Green)
    static let protein           = Color(red: 0.64, green: 1.00, blue: 0.00) // #A4FF00
    static let proteinSecondary  = Color(red: 0.19, green: 0.82, blue: 0.35) // #30D158

    // Apple Fitness Stand Ring (Cyan-Teal)
    static let carbs             = Color(red: 0.00, green: 0.96, blue: 0.92) // #00F5EA
    static let carbsSecondary    = Color(red: 0.39, green: 0.82, blue: 1.00) // #64D2FF

    // Apple Health Nutrition Energy Amber
    static let fat               = Color(red: 1.00, green: 0.62, blue: 0.04) // #FF9F0A
    static let fatSecondary      = Color(red: 1.00, green: 0.84, blue: 0.04) // #FFD60A

    // Apple Health Mindfulness / Water Cyan-Blue
    static let water             = Color(red: 0.20, green: 0.68, blue: 0.90) // #32ADE6
    static let waterSecondary    = Color(red: 0.04, green: 0.52, blue: 1.00) // #0A84FF
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case dark = "Dark"
    case light = "Light"

    var id: String { rawValue }

    var colorScheme: ColorScheme {
        switch self {
        case .dark: return .dark
        case .light: return .light
        }
    }

    var icon: String {
        switch self {
        case .dark: return "moon.fill"
        case .light: return "sun.max.fill"
        }
    }
}

enum Theme {
    private static func dynamic(dark: UIColor, light: UIColor) -> Color {
        Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? dark : light
        })
    }

    static let background    = dynamic(dark: .black, light: .systemGroupedBackground)
    static let canvasSubtle  = dynamic(dark: UIColor(red: 0.06, green: 0.06, blue: 0.07, alpha: 1), light: UIColor(red: 0.96, green: 0.96, blue: 0.98, alpha: 1))
    static let card          = dynamic(dark: UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1), light: .secondarySystemGroupedBackground)
    static let cardAlt       = dynamic(dark: UIColor(red: 0.17, green: 0.17, blue: 0.18, alpha: 1), light: UIColor(red: 0.93, green: 0.93, blue: 0.95, alpha: 1))
    static let pill          = dynamic(dark: UIColor(red: 0.23, green: 0.23, blue: 0.24, alpha: 1), light: UIColor(red: 0.89, green: 0.89, blue: 0.92, alpha: 1))
    static let border        = dynamic(dark: UIColor.white.withAlphaComponent(0.08), light: UIColor.black.withAlphaComponent(0.08))
    static let borderStrong  = dynamic(dark: UIColor.white.withAlphaComponent(0.14), light: UIColor.black.withAlphaComponent(0.14))
    static let textPrimary   = dynamic(dark: .white, light: .label)
    static let textSecondary = dynamic(dark: UIColor(red: 0.92, green: 0.92, blue: 0.96, alpha: 0.62), light: UIColor(red: 0.14, green: 0.14, blue: 0.16, alpha: 0.86))
    static let textTertiary  = dynamic(dark: UIColor(red: 0.92, green: 0.92, blue: 0.96, alpha: 0.34), light: UIColor(red: 0.18, green: 0.18, blue: 0.21, alpha: 0.64))
    static let controlFill       = dynamic(dark: UIColor.white.withAlphaComponent(0.12), light: UIColor.black.withAlphaComponent(0.06))
    static let controlFillSubtle = dynamic(dark: UIColor.white.withAlphaComponent(0.08), light: UIColor.black.withAlphaComponent(0.04))
    static let controlFillStrong = dynamic(dark: UIColor.white.withAlphaComponent(0.16), light: UIColor.black.withAlphaComponent(0.10))
    static let badgeTop          = dynamic(dark: UIColor(white: 0.20, alpha: 1), light: UIColor(white: 1.00, alpha: 1))
    static let badgeBottom       = dynamic(dark: UIColor(white: 0.12, alpha: 1), light: UIColor(white: 0.93, alpha: 1))
    static let invertedFill      = dynamic(dark: .white, light: UIColor(white: 0.10, alpha: 1))
    static let invertedText      = dynamic(dark: .black, light: .white)
    static let accent            = Color(red: 0.98, green: 0.07, blue: 0.31)
}

/// Subtle Apple Fitness–style top ambient radial + linear backdrop (no hard rectangular cutoff)
struct AmbientCanvasBackground: View {
    var primaryColor: Color = HealthRingColors.calories
    var secondaryColor: Color? = nil
    var intensity: Double = 0.20

    var body: some View {
        ZStack(alignment: .top) {
            Theme.background

            GeometryReader { geo in
                let w = geo.size.width
                ZStack {
                    EllipticalGradient(
                        colors: [
                            primaryColor.opacity(intensity * 1.15),
                            (secondaryColor ?? primaryColor).opacity(intensity * 0.45),
                            .clear
                        ],
                        center: .init(x: 0.25, y: 0.04),
                        startRadiusFraction: 0.02,
                        endRadiusFraction: 0.85
                    )
                    .frame(width: w * 1.4, height: 520)
                    .offset(x: -w * 0.15, y: -90)

                    EllipticalGradient(
                        colors: [
                            (secondaryColor ?? primaryColor).opacity(intensity * 0.90),
                            primaryColor.opacity(intensity * 0.25),
                            .clear
                        ],
                        center: .init(x: 0.78, y: 0.10),
                        startRadiusFraction: 0.02,
                        endRadiusFraction: 0.75
                    )
                    .frame(width: w * 1.3, height: 480)
                    .offset(x: w * 0.12, y: -60)
                }
                .blur(radius: 28)
            }
        }
        .ignoresSafeArea()
    }
}

/// Dynamic, continuously moving fluid aurora background for Muscle Focus screens.
/// Replaces the old static clipped rectangle with organic orbiting light orbs and flowing energy waves.
struct DynamicMuscleAuroraBackground: View {
    var primaryColor: Color
    var secondaryColor: Color
    var recoveryColor: Color? = nil
    var intensity: Double = 0.38

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Theme.background

            TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: reduceMotion)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { context, size in
                    let w = size.width
                    let h = size.height
                    let thirdColor = recoveryColor ?? primaryColor

                    // Orb 1: Primary muscle energy core drifting across upper-left to center
                    let c1 = CGPoint(
                        x: w * (0.28 + 0.22 * sin(t * 0.65)),
                        y: h * (0.14 + 0.08 * cos(t * 0.52))
                    )
                    let r1 = max(w, h) * (0.58 + 0.06 * sin(t * 0.9))
                    context.drawLayer { layer in
                        layer.blendMode = .screen
                        layer.fill(
                            Path(ellipseIn: CGRect(x: c1.x - r1, y: c1.y - r1 * 0.78, width: r1 * 2, height: r1 * 1.56)),
                            with: .radialGradient(
                                Gradient(colors: [
                                    primaryColor.opacity(intensity * 1.15),
                                    primaryColor.opacity(intensity * 0.42),
                                    .clear
                                ]),
                                center: c1,
                                startRadius: 4,
                                endRadius: r1
                            )
                        )
                    }

                    // Orb 2: Secondary harmonic orb counter-orbiting upper-right
                    let c2 = CGPoint(
                        x: w * (0.74 + 0.20 * cos(t * 0.58 + 1.2)),
                        y: h * (0.22 + 0.10 * sin(t * 0.74 + 0.8))
                    )
                    let r2 = max(w, h) * (0.52 + 0.07 * cos(t * 0.8))
                    context.drawLayer { layer in
                        layer.blendMode = .screen
                        layer.fill(
                            Path(ellipseIn: CGRect(x: c2.x - r2, y: c2.y - r2 * 0.82, width: r2 * 2, height: r2 * 1.64)),
                            with: .radialGradient(
                                Gradient(colors: [
                                    secondaryColor.opacity(intensity * 1.05),
                                    primaryColor.opacity(intensity * 0.30),
                                    .clear
                                ]),
                                center: c2,
                                startRadius: 6,
                                endRadius: r2
                            )
                        )
                    }

                    // Orb 3: Deep atmospheric pulse sweeping through mid-canvas
                    let c3 = CGPoint(
                        x: w * (0.50 + 0.26 * sin(t * 0.44 + 2.5)),
                        y: h * (0.36 + 0.09 * sin(t * 0.62 + 1.9))
                    )
                    let r3 = max(w, h) * (0.60 + 0.08 * sin(t * 0.55 + 0.4))
                    context.drawLayer { layer in
                        layer.blendMode = .plusLighter
                        layer.fill(
                            Path(ellipseIn: CGRect(x: c3.x - r3, y: c3.y - r3 * 0.70, width: r3 * 2, height: r3 * 1.40)),
                            with: .radialGradient(
                                Gradient(colors: [
                                    thirdColor.opacity(intensity * 0.65),
                                    secondaryColor.opacity(intensity * 0.22),
                                    .clear
                                ]),
                                center: c3,
                                startRadius: 10,
                                endRadius: r3
                            )
                        )
                    }

                    // Flowing aurora wave glow across the upper hero region (zero expensive Canvas blur filter)
                    let waveCenter = CGPoint(
                        x: w * (0.50 + 0.18 * cos(t * 0.5)),
                        y: h * (0.18 + 0.04 * sin(t * 0.7))
                    )
                    let waveRx = w * 0.65
                    let waveRy = h * 0.16
                    context.drawLayer { layer in
                        layer.blendMode = .plusLighter
                        layer.fill(
                            Path(ellipseIn: CGRect(x: waveCenter.x - waveRx, y: waveCenter.y - waveRy, width: waveRx * 2, height: waveRy * 2)),
                            with: .radialGradient(
                                Gradient(colors: [
                                    primaryColor.opacity(intensity * 0.55),
                                    secondaryColor.opacity(intensity * 0.25),
                                    .clear
                                ]),
                                center: waveCenter,
                                startRadius: 4,
                                endRadius: max(waveRx, waveRy)
                            )
                        )
                    }
                }
            }
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .white, location: 0.0),
                        .init(color: .white.opacity(0.92), location: 0.38),
                        .init(color: .white.opacity(0.48), location: 0.68),
                        .init(color: .white.opacity(0.12), location: 0.88),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        .ignoresSafeArea()
    }
}

// MARK: - Workout Split & Multi-Day Muscle Recovery System (Mon -> Thu 72h Curve)

enum WorkoutSplitType: String, CaseIterable, Identifiable, Codable {
    case upperLower   = "Upper / Lower"
    case pushPullLegs = "Push / Pull / Legs"
    case fullBody     = "Full Body"

    var id: String { rawValue }

    var buckets: [String] {
        switch self {
        case .upperLower:   return ["All", "Upper", "Lower"]
        case .pushPullLegs: return ["All", "Push", "Pull", "Legs"]
        case .fullBody:     return ["All", "Anterior", "Posterior"]
        }
    }

    func muscles(for bucket: String) -> [MuscleGroup] {
        switch bucket {
        case "Upper":
            return [.chest, .lats, .shoulders, .traps, .biceps, .triceps, .forearms]
        case "Lower":
            return [.quads, .hamstrings, .glutes, .calves, .lowerBack, .abs]
        case "Push":
            return [.chest, .shoulders, .triceps]
        case "Pull":
            return [.lats, .traps, .biceps, .forearms, .lowerBack]
        case "Legs":
            return [.quads, .hamstrings, .glutes, .calves, .abs]
        case "Anterior":
            return MuscleGroup.allCases.filter { $0.isAnterior }
        case "Posterior":
            return MuscleGroup.allCases.filter { !$0.isAnterior }
        default:
            return MuscleGroup.allCases
        }
    }
}

/// Multi-day biological muscle recovery state:
/// - Day 0 (e.g. Monday workout): `.exhausted` (Deep Crimson-Red heat)
/// - Day 1 (e.g. Tuesday): `.recovering` (Warm Amber-Orange — "bit recovered")
/// - Day 2 (e.g. Wednesday): `.almostRested` (Soft Mint-Emerald — ~82% recovered)
/// - Day 3+ (e.g. Thursday): `.rested` (Back to natural rested form, 100% ready)
enum MuscleRecoveryStage: String, CaseIterable, Codable {
    case exhausted    = "Exhausted"
    case recovering   = "Recovering"
    case almostRested = "Almost Rested"
    case rested       = "Rested"

    var shortLabel: String {
        switch self {
        case .exhausted:    return "Exhausted"
        case .recovering:   return "Recovering"
        case .almostRested: return "Almost Ready"
        case .rested:       return "Rested"
        }
    }

    var icon: String {
        switch self {
        case .exhausted:    return "flame.fill"
        case .recovering:   return "bolt.trianglebadge.exclamationmark.fill"
        case .almostRested: return "sparkles"
        case .rested:       return "checkmark.seal.fill"
        }
    }

    /// Anatomical heat-map colors rendered directly on the muscle polygons (darker, deeper, refined shades)
    var bodyMapGradient: [Color] {
        switch self {
        case .exhausted:
            // Deep Crimson-Garnet -> Dark Burgundy Red
            return [Color(red: 0.72, green: 0.14, blue: 0.19), Color(red: 0.48, green: 0.06, blue: 0.12)]
        case .recovering:
            // Deep Burnt Amber -> Muted Copper Orange ("bit recovered" next day)
            return [Color(red: 0.74, green: 0.43, blue: 0.12), Color(red: 0.54, green: 0.26, blue: 0.07)]
        case .almostRested:
            // Deep Forest Sage -> Muted Slate Teal (Day 2 transition)
            return [Color(red: 0.16, green: 0.56, blue: 0.40), Color(red: 0.09, green: 0.38, blue: 0.36)]
        case .rested:
            // Clean natural rested state
            return [Color(red: 0.42, green: 0.45, blue: 0.50), Color(red: 0.30, green: 0.33, blue: 0.38)]
        }
    }

    var badgeColor: Color {
        switch self {
        case .exhausted:    return Color(red: 0.78, green: 0.22, blue: 0.26)
        case .recovering:   return Color(red: 0.78, green: 0.48, blue: 0.16)
        case .almostRested: return Color(red: 0.22, green: 0.62, blue: 0.45)
        case .rested:       return Color(red: 0.56, green: 0.58, blue: 0.64)
        }
    }

    /// Opacity of the anatomical overlay on the body map (`0.0` when `.rested` so it returns to its natural rested form)
    var bodyMapOpacity: Double {
        switch self {
        case .exhausted:    return 0.64
        case .recovering:   return 0.48
        case .almostRested: return 0.32
        case .rested:       return 0.0
        }
    }
}

struct MuscleRecoverySnapshot: Equatable {
    let muscle: MuscleGroup
    let stage: MuscleRecoveryStage
    let recoveryPercent: Int
    let daysSinceTrained: Int?
    let setsInLastSession: Int

    var statusSummary: String {
        switch stage {
        case .exhausted:
            return "Exhausted • \(setsInLastSession) set\(setsInLastSession == 1 ? "" : "s") today (\(recoveryPercent)%)"
        case .recovering:
            return "Recovering • Trained yesterday (\(recoveryPercent)%)"
        case .almostRested:
            return "Almost Rested • 2d ago (\(recoveryPercent)%)"
        case .rested:
            if let d = daysSinceTrained {
                return "Rested • \(d)d since last session (100%)"
            }
            return "Rested & Ready (100%)"
        }
    }
}

// MARK: - Canonical Muscle Group System (Shared Across BodyMap, Logger & Reports)

enum MuscleGroup: String, CaseIterable, Identifiable, Codable {
    case chest      = "Chest"
    case shoulders  = "Shoulders"
    case biceps     = "Biceps"
    case abs        = "Abs"
    case quads      = "Quads"
    case forearms   = "Forearms"
    case traps      = "Traps"
    case lats       = "Lats"
    case triceps    = "Triceps"
    case lowerBack  = "Lower Back"
    case glutes     = "Glutes"
    case hamstrings = "Hamstrings"
    case calves     = "Calves"

    var id: String { rawValue }

    var isUpperBody: Bool {
        switch self {
        case .chest, .shoulders, .biceps, .triceps, .forearms, .traps, .lats:
            return true
        case .quads, .hamstrings, .glutes, .calves, .lowerBack, .abs:
            return false
        }
    }

    var isAnterior: Bool {
        switch self {
        case .chest, .shoulders, .biceps, .abs, .quads, .forearms, .traps, .calves:
            return true
        case .lats, .triceps, .lowerBack, .glutes, .hamstrings:
            return false
        }
    }

    var bodyPartCategory: String {
        switch self {
        case .chest:      return "Chest"
        case .shoulders:  return "Shoulders"
        case .biceps:     return "Biceps"
        case .abs:        return "Abs"
        case .forearms:   return "Forearms"
        case .triceps:    return "Triceps"
        case .traps, .lats, .lowerBack:
            return "Back"
        case .quads, .glutes, .hamstrings, .calves:
            return "Legs"
        }
    }

    /// Kept for backward compatibility
    var bodyPartFilter: String { bodyPartCategory }

    var icon: String {
        switch self {
        case .chest:      return "figure.strengthtraining.traditional"
        case .shoulders:  return "figure.arms.open"
        case .biceps:     return "dumbbell.fill"
        case .abs:        return "figure.core.training"
        case .quads:      return "figure.step.training"
        case .forearms:   return "hand.raised.fill"
        case .traps:      return "figure.climbing"
        case .lats:       return "figure.climbing"
        case .triceps:    return "dumbbell.fill"
        case .lowerBack:  return "figure.strengthtraining.functional"
        case .glutes:     return "figure.step.training"
        case .hamstrings: return "figure.run"
        case .calves:     return "shoeprints.fill"
        }
    }

    /// Deeper, darker, rich muted palette for dark mode
    var tileGradient: [Color] {
        switch self {
        case .chest:
            // Deep Crimson -> Dark Rose
            return [Color(red: 0.72, green: 0.20, blue: 0.22), Color(red: 0.52, green: 0.10, blue: 0.18)]
        case .shoulders:
            // Deep Burnt Amber -> Copper
            return [Color(red: 0.74, green: 0.44, blue: 0.14), Color(red: 0.56, green: 0.30, blue: 0.08)]
        case .biceps:
            // Deep Steel Blue -> Midnight Ocean
            return [Color(red: 0.26, green: 0.54, blue: 0.74), Color(red: 0.14, green: 0.34, blue: 0.62)]
        case .abs:
            // Deep Sage Emerald -> Forest Teal
            return [Color(red: 0.18, green: 0.56, blue: 0.36), Color(red: 0.10, green: 0.42, blue: 0.40)]
        case .forearms:
            // Deep Plum -> Muted Violet
            return [Color(red: 0.52, green: 0.28, blue: 0.68), Color(red: 0.36, green: 0.18, blue: 0.58)]
        case .quads:
            // Deep Ochre Gold -> Warm Bronze
            return [Color(red: 0.72, green: 0.56, blue: 0.14), Color(red: 0.56, green: 0.38, blue: 0.08)]
        case .calves:
            // Deep Slate Teal -> Dark Cyan
            return [Color(red: 0.14, green: 0.52, blue: 0.54), Color(red: 0.12, green: 0.38, blue: 0.48)]
        case .traps:
            // Deep Indigo -> Slate Violet
            return [Color(red: 0.30, green: 0.30, blue: 0.66), Color(red: 0.38, green: 0.36, blue: 0.72)]
        case .lats:
            // Deep Pine Green -> Dark Teal
            return [Color(red: 0.18, green: 0.58, blue: 0.38), Color(red: 0.10, green: 0.44, blue: 0.40)]
        case .triceps:
            // Deep Terracotta Rose -> Dark Garnet
            return [Color(red: 0.72, green: 0.28, blue: 0.36), Color(red: 0.58, green: 0.16, blue: 0.26)]
        case .lowerBack:
            // Deep Cobalt -> Dark Steel Blue
            return [Color(red: 0.16, green: 0.38, blue: 0.68), Color(red: 0.18, green: 0.46, blue: 0.62)]
        case .glutes:
            // Deep Berry -> Muted Mulberry
            return [Color(red: 0.68, green: 0.20, blue: 0.34), Color(red: 0.52, green: 0.16, blue: 0.46)]
        case .hamstrings:
            // Deep Petrol Blue -> Dark Teal
            return [Color(red: 0.20, green: 0.52, blue: 0.62), Color(red: 0.10, green: 0.38, blue: 0.52)]
        }
    }

    var primaryColor: Color { tileGradient.first ?? .orange }
    var secondaryColor: Color { tileGradient.last ?? .orange }

    /// Resolve any muscle or broad bodyPart string to a canonical MuscleGroup
    static func resolve(from string: String, exerciseName: String = "") -> MuscleGroup {
        let lowerEx = exerciseName.lowercased()
        let lowerPart = string.lowercased()

        // Specific exercise name overrides first (even if saved under a broad/legacy bodyPart)
        if lowerEx.contains("single arm extension") || lowerEx.contains("tricep") || lowerEx.contains("skull") || lowerEx.contains("pushdown") || lowerEx.contains("overhead extension") {
            return .triceps
        }
        if let exact = MuscleGroup(rawValue: string) { return exact }

        // Specific exercise name inference
        if lowerEx.contains("calf") || lowerEx.contains("calves") { return .calves }
        if lowerEx.contains("glute") || lowerEx.contains("hip thrust") || lowerEx.contains("abduction") { return .glutes }
        if lowerEx.contains("hamstring") || lowerEx.contains("leg curl") || lowerEx.contains("romanian") || lowerEx.contains("rdl") || lowerEx.contains("sumo") { return .hamstrings }
        if lowerEx.contains("shrug") || lowerEx.contains("face pull") { return .traps }
        if lowerEx.contains("back extension") || lowerEx.contains("good morning") || lowerEx.contains("hyperextension") || (lowerEx == "deadlift") { return .lowerBack }
        if lowerEx.contains("wrist") || lowerEx.contains("forearm") { return .forearms }
        if lowerEx.contains("bicep") || lowerEx.contains("curl") { return .biceps }
        if lowerEx.contains("shoulder") || lowerEx.contains("overhead press") || lowerEx.contains("arnold") || lowerEx.contains("lateral raise") || lowerEx.contains("front raise") || lowerEx.contains("rear delt") { return .shoulders }
        if lowerEx.contains("bench") || lowerEx.contains("chest") || lowerEx.contains("pec") || lowerEx.contains("dumbbell press") { return .chest }
        if lowerEx.contains("crunch") || lowerEx.contains("plank") || lowerEx.contains("leg raise") || lowerEx.contains("ab ") || lowerEx.contains("twist") || lowerEx.contains("sit-up") || lowerEx.contains("climber") { return .abs }
        if lowerEx.contains("squat") || lowerEx.contains("leg press") || lowerEx.contains("lunge") || lowerEx.contains("leg extension") { return .quads }
        if lowerEx.contains("lat") || lowerEx.contains("row") || lowerEx.contains("pull-up") || lowerEx.contains("chin-up") || lowerEx.contains("pulldown") { return .lats }

        // Fallback by broad bodyPart string
        switch lowerPart {
        case "chest", "push":     return .chest
        case "shoulders":         return .shoulders
        case "biceps":            return .biceps
        case "triceps":           return .triceps
        case "forearms":          return .forearms
        case "abs", "core":       return .abs
        case "traps":             return .traps
        case "lower back":        return .lowerBack
        case "back", "pull":      return .lats
        case "glutes":            return .glutes
        case "hamstrings":        return .hamstrings
        case "calves":            return .calves
        case "legs", "quads":     return .quads
        default:                  return .chest
        }
    }
}

// MARK: - Nutrition Models

struct FoodEntry: Identifiable, Hashable, Codable {
    var id = UUID()
    var name: String
    var brand: String?
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var servingSize: String
    var servingAmount: Double?
    var servingUnit: String?
    var meal: MealType
    var loggedHour: Int?

    var saturatedFat: Double = 0
    var fiber: Double = 0
    var sugar: Double = 0
    var sodium: Double = 0
    var cholesterol: Double = 0
    var equivalentGrams: Double? = nil
    var isCustom: Bool = false

    /// Returns a scaled copy of this entry when the user scrubs serving amount inline
    func scaled(to newAmount: Double, unitOverride: String? = nil) -> FoodEntry {
        let currentAmount = servingAmount ?? 100
        let targetUnit = unitOverride ?? servingUnit ?? "g"

        let ratio: Double
        if targetUnit == "g" && targetUnit != servingUnit, let eq = equivalentGrams, eq > 0 {
            let units = newAmount / eq
            ratio = currentAmount > 0 ? (units / currentAmount) : 1
        } else if targetUnit != "g" && servingUnit == "g", let eq = equivalentGrams, eq > 0 {
            let grams = newAmount * eq
            ratio = currentAmount > 0 ? (grams / currentAmount) : 1
        } else {
            ratio = currentAmount > 0 ? (newAmount / currentAmount) : 1
        }

        let formattedAmt = newAmount == floor(newAmount) ? String(Int(newAmount)) : String(format: "%.1f", newAmount)
        var copy = self
        copy.servingAmount = newAmount
        copy.servingUnit = targetUnit
        copy.servingSize = "\(formattedAmt) \(targetUnit)"
        copy.calories = max(0, calories * ratio)
        copy.protein = max(0, protein * ratio)
        copy.carbs = max(0, carbs * ratio)
        copy.fat = max(0, fat * ratio)
        copy.saturatedFat = max(0, saturatedFat * ratio)
        copy.fiber = max(0, fiber * ratio)
        copy.sugar = max(0, sugar * ratio)
        copy.sodium = max(0, sodium * ratio)
        copy.cholesterol = max(0, cholesterol * ratio)
        return copy
    }
}

struct DailyNutrition {
    var entries: [FoodEntry]
    var water: Double = 0

    var totalCalories: Double { entries.reduce(0) { $0 + $1.calories } }
    var totalProtein: Double { entries.reduce(0) { $0 + $1.protein } }
    var totalCarbs: Double { entries.reduce(0) { $0 + $1.carbs } }
    var totalFat: Double { entries.reduce(0) { $0 + $1.fat } }

    func entries(for meal: MealType) -> [FoodEntry] {
        entries.filter { $0.meal == meal }
    }

    func calories(for meal: MealType) -> Double {
        entries(for: meal).reduce(0) { $0 + $1.calories }
    }
}

struct FavoriteFood: Identifiable, Hashable, Codable {
    var id = UUID()
    var name: String
    var brand: String?
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var servingSize: String
    var servingAmount: Double?
    var servingUnit: String?
    var saturatedFat: Double
    var fiber: Double
    var sugar: Double
    var sodium: Double
    var cholesterol: Double
    var equivalentGrams: Double?
}

extension FoodEntry {
    func matches(query: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return true }
        let n = name.lowercased()
        let b = (brand ?? "").lowercased()

        if n.contains(q) || b.contains(q) { return true }

        let cleanQ = q.filter { $0.isLetter || $0.isNumber }
        let cleanN = n.filter { $0.isLetter || $0.isNumber }
        let cleanB = b.filter { $0.isLetter || $0.isNumber }

        if cleanN.contains(cleanQ) || cleanB.contains(cleanQ) { return true }
        if (cleanQ.contains("kellog") && cleanB.contains("kellogg")) ||
           (cleanQ.contains("cornflake") && cleanN.contains("cornflake")) {
            return true
        }
        return false
    }
}

extension FavoriteFood {
    func matches(query: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return true }
        let n = name.lowercased()
        let b = (brand ?? "").lowercased()

        if n.contains(q) || b.contains(q) { return true }

        let cleanQ = q.filter { $0.isLetter || $0.isNumber }
        let cleanN = n.filter { $0.isLetter || $0.isNumber }
        let cleanB = b.filter { $0.isLetter || $0.isNumber }

        if cleanN.contains(cleanQ) || cleanB.contains(cleanQ) { return true }
        if (cleanQ.contains("kellog") && cleanB.contains("kellogg")) ||
           (cleanQ.contains("cornflake") && cleanN.contains("cornflake")) {
            return true
        }
        return false
    }
}

struct NutritionGoal: Codable {
    var calories: Double = 2700
    var protein: Double = 120
    var fat: Double = 72
    var carbs: Double = 393
    var water: Double = 2500
    var bodyWeight: Double = 0
}

struct DayStats {
    var calorieProgress: Double
    var proteinProgress: Double
    var waterProgress: Double
}

/// A single month's average value (calories, water, volume, etc.) for charting.
struct MonthDataPoint: Identifiable {
    let month: Int
    let value: Double
    var id: Int { month }

    var shortName: String {
        let f = DateFormatter()
        f.dateFormat = "MMM"
        var comps = DateComponents()
        comps.month = month
        comps.day = 1
        comps.year = 2026
        guard let d = Calendar.current.date(from: comps) else { return "" }
        return String(f.string(from: d).prefix(1))
    }

    var fullName: String {
        let f = DateFormatter()
        f.dateFormat = "MMM"
        var comps = DateComponents()
        comps.month = month
        comps.day = 1
        comps.year = 2026
        guard let d = Calendar.current.date(from: comps) else { return "" }
        return f.string(from: d)
    }
}

/// A single day's value for the 7-day trend charts.
struct DayDataPoint: Identifiable {
    let date: Date
    let value: Double
    var id: Date { date }

    var shortName: String {
        let f = DateFormatter()
        f.dateFormat = "dd MMM"
        return f.string(from: date)
    }
}

// MARK: - Workout Models

struct ExerciseDefinition: Identifiable, Hashable, Codable {
    var id = UUID()
    var name: String
    var bodyPart: String

    var primaryMuscle: MuscleGroup {
        MuscleGroup.resolve(from: bodyPart, exerciseName: name)
    }

    func matches(muscle: MuscleGroup) -> Bool {
        primaryMuscle == muscle
    }
}

struct SetEntry: Identifiable, Hashable, Codable {
    var id = UUID()
    var weight: Double
    var reps: Int
}

struct WorkoutLogEntry: Identifiable, Hashable, Codable {
    var id = UUID()
    var exerciseName: String
    var bodyPart: String
    var date: Date
    var sets: [SetEntry]
    var rpe: Double?
    var notes: String
    var gymName: String? = nil

    var topSet: SetEntry? { sets.max(by: { $0.weight < $1.weight }) }
    var primaryMuscle: MuscleGroup {
        MuscleGroup.resolve(from: bodyPart, exerciseName: exerciseName)
    }
}

struct PersonalRecord: Identifiable, Hashable, Codable {
    var id = UUID()
    var exerciseName: String
    var bestWeight: Double
    var reps: Int
    var date: Date

    // Epley formula
    var estimated1RM: Double { bestWeight * (1 + Double(reps) / 30.0) }
}

struct RecordedWorkoutSession: Identifiable, Hashable, Codable {
    var id: UUID = UUID()
    var startDate: Date
    var endDate: Date
    var duration: TimeInterval
    var notes: String = ""

    var formattedDuration: String {
        let total = Int(duration)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return String(format: "%d hr %d min", hours, minutes)
        } else if minutes > 0 {
            return String(format: "%d min %d sec", minutes, seconds)
        } else {
            return String(format: "%d sec", seconds)
        }
    }
}

// MARK: - SwiftData Persistence Models

@Model
final class SDFoodEntry {
    @Attribute(.unique) var id: UUID
    var dateString: String
    var name: String
    var brand: String?
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var servingSize: String
    var servingAmount: Double?
    var servingUnit: String?
    var mealRawValue: String
    var loggedHour: Int?

    var saturatedFat: Double
    var fiber: Double
    var sugar: Double
    var sodium: Double
    var cholesterol: Double
    var equivalentGrams: Double?
    var isCustom: Bool

    init(dateString: String, entry: FoodEntry) {
        self.id = entry.id
        self.dateString = dateString
        self.name = entry.name
        self.brand = entry.brand
        self.calories = entry.calories
        self.protein = entry.protein
        self.carbs = entry.carbs
        self.fat = entry.fat
        self.servingSize = entry.servingSize
        self.servingAmount = entry.servingAmount
        self.servingUnit = entry.servingUnit
        self.mealRawValue = entry.meal.rawValue
        self.loggedHour = entry.loggedHour
        self.saturatedFat = entry.saturatedFat
        self.fiber = entry.fiber
        self.sugar = entry.sugar
        self.sodium = entry.sodium
        self.cholesterol = entry.cholesterol
        self.equivalentGrams = entry.equivalentGrams
        self.isCustom = entry.isCustom
    }

    var asStruct: FoodEntry {
        FoodEntry(
            id: id, name: name, brand: brand, calories: calories, protein: protein,
            carbs: carbs, fat: fat, servingSize: servingSize, servingAmount: servingAmount,
            servingUnit: servingUnit, meal: MealType(rawValue: mealRawValue) ?? .snacks,
            loggedHour: loggedHour,
            saturatedFat: saturatedFat, fiber: fiber, sugar: sugar, sodium: sodium,
            cholesterol: cholesterol, equivalentGrams: equivalentGrams, isCustom: isCustom
        )
    }
}

@Model
final class SDWaterEntry {
    @Attribute(.unique) var dateString: String
    var amount: Double

    init(dateString: String, amount: Double) {
        self.dateString = dateString
        self.amount = amount
    }
}

@Model
final class SDFavoriteFood {
    @Attribute(.unique) var id: UUID
    var name: String
    var brand: String?
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var servingSize: String
    var servingAmount: Double?
    var servingUnit: String?
    var saturatedFat: Double
    var fiber: Double
    var sugar: Double
    var sodium: Double
    var cholesterol: Double
    var equivalentGrams: Double?

    init(fav: FavoriteFood) {
        self.id = fav.id
        self.name = fav.name
        self.brand = fav.brand
        self.calories = fav.calories
        self.protein = fav.protein
        self.carbs = fav.carbs
        self.fat = fav.fat
        self.servingSize = fav.servingSize
        self.servingAmount = fav.servingAmount
        self.servingUnit = fav.servingUnit
        self.saturatedFat = fav.saturatedFat
        self.fiber = fav.fiber
        self.sugar = fav.sugar
        self.sodium = fav.sodium
        self.cholesterol = fav.cholesterol
        self.equivalentGrams = fav.equivalentGrams
    }

    var asStruct: FavoriteFood {
        FavoriteFood(
            id: id, name: name, brand: brand, calories: calories, protein: protein,
            carbs: carbs, fat: fat, servingSize: servingSize, servingAmount: servingAmount,
            servingUnit: servingUnit, saturatedFat: saturatedFat, fiber: fiber,
            sugar: sugar, sodium: sodium, cholesterol: cholesterol,
            equivalentGrams: equivalentGrams
        )
    }
}

@Model
final class SDNutritionGoal {
    @Attribute(.unique) var id: UUID = UUID()
    var calories: Double
    var protein: Double
    var fat: Double
    var carbs: Double
    var water: Double
    var bodyWeight: Double

    init(goal: NutritionGoal) {
        self.calories = goal.calories
        self.protein = goal.protein
        self.fat = goal.fat
        self.carbs = goal.carbs
        self.water = goal.water
        self.bodyWeight = goal.bodyWeight
    }

    var asStruct: NutritionGoal {
        NutritionGoal(calories: calories, protein: protein, fat: fat, carbs: carbs, water: water, bodyWeight: bodyWeight)
    }
}

@Model
final class SDExerciseDefinition {
    @Attribute(.unique) var name: String
    var bodyPart: String

    init(def: ExerciseDefinition) {
        self.name = def.name
        self.bodyPart = def.bodyPart
    }

    var asStruct: ExerciseDefinition {
        ExerciseDefinition(name: name, bodyPart: bodyPart)
    }
}

@Model
final class SDSetEntry {
    var id: UUID
    var weight: Double
    var reps: Int

    init(set: SetEntry) {
        self.id = set.id
        self.weight = set.weight
        self.reps = set.reps
    }

    var asStruct: SetEntry {
        SetEntry(id: id, weight: weight, reps: reps)
    }
}

@Model
final class SDWorkoutLogEntry {
    @Attribute(.unique) var id: UUID
    var exerciseName: String
    var bodyPart: String
    var date: Date
    @Relationship(deleteRule: .cascade) var sets: [SDSetEntry]
    var rpe: Double?
    var notes: String
    var gymName: String?

    init(entry: WorkoutLogEntry) {
        self.id = entry.id
        self.exerciseName = entry.exerciseName
        self.bodyPart = entry.bodyPart
        self.date = entry.date
        self.sets = entry.sets.map { SDSetEntry(set: $0) }
        self.rpe = entry.rpe
        self.notes = entry.notes
        self.gymName = entry.gymName
    }

    var asStruct: WorkoutLogEntry {
        WorkoutLogEntry(
            id: id,
            exerciseName: exerciseName,
            bodyPart: bodyPart,
            date: date,
            sets: sets.map { $0.asStruct },
            rpe: rpe,
            notes: notes,
            gymName: gymName
        )
    }
}

@Model
final class SDPersonalRecord {
    @Attribute(.unique) var exerciseName: String
    var bestWeight: Double
    var reps: Int
    var date: Date

    init(pr: PersonalRecord) {
        self.exerciseName = pr.exerciseName
        self.bestWeight = pr.bestWeight
        self.reps = pr.reps
        self.date = pr.date
    }

    var asStruct: PersonalRecord {
        PersonalRecord(id: UUID(), exerciseName: exerciseName, bestWeight: bestWeight, reps: reps, date: date)
    }
}

let foodDatabase: [FoodEntry] = [
    FoodEntry(
        name: "Dates",
        brand: nil,
        calories: 335,
        protein: 2.47,
        carbs: 80.31,
        fat: 0.32,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .snacks,
        saturatedFat: 0,
        fiber: 5.12,
        sugar: 73.5,
        sodium: 1.94,
        cholesterol: 0,
        equivalentGrams: nil,
        isCustom: false
    ),
    FoodEntry(
        name: "Eggs (Large)",
        brand: "Whole, Grade A",
        calories: 71.9,
        protein: 6.24,
        carbs: 0.48,
        fat: 5.01,
        servingSize: "1 egg (50g)",
        servingAmount: 1,
        servingUnit: "egg(s)",
        meal: .breakfast,
        saturatedFat: 1.61,
        fiber: 0,
        sugar: 0.1,
        sodium: 64.9,
        cholesterol: 207,
        equivalentGrams: 50.3,
        isCustom: false
    ),
    FoodEntry(
        name: "Rice (cooked)",
        brand: "Royal Treat",
        calories: 75,
        protein: 1.6,
        carbs: 20.0,
        fat: 0.8,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .lunch,
        saturatedFat: 0,
        fiber: 0.07,
        sugar: 0,
        sodium: 0.4,
        cholesterol: 0,
        isCustom: false
    ),
    FoodEntry(
        name: "Chicken Breast (raw)",
        brand: nil,
        calories: 106,
        protein: 22.5,
        carbs: 0,
        fat: 1.9,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .lunch,
        saturatedFat: 0.35,
        fiber: 0,
        sugar: 0,
        sodium: 65.8,
        cholesterol: 72.7,
        isCustom: false
    ),
    FoodEntry(
        name: "High-Protein Cereal",
        brand: nil,
        calories: 364,
        protein: 26.0,
        carbs: 57.3,
        fat: 5.9,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .breakfast,
        saturatedFat: 1.3,
        fiber: 11.1,
        sugar: 15.9,
        sodium: 130.4,
        cholesterol: 0,
        isCustom: false
    ),
    FoodEntry(
        name: "Corn Flakes",
        brand: "Kellogg's",
        calories: 378,
        protein: 6.7,
        carbs: 84.9,
        fat: 1.0,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .breakfast,
        saturatedFat: 0.8,
        fiber: 3.5,
        sugar: 9.2,
        sodium: 450,
        cholesterol: 0,
        equivalentGrams: nil,
        isCustom: false
    ),
    FoodEntry(
        name: "Peanut Butter (Crunchy)",
        brand: "DiSano",
        calories: 639,
        protein: 28.3,
        carbs: 18,
        fat: 49,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .snacks,
        saturatedFat: 7,
        fiber: 9,
        sugar: 3,
        sodium: 19,
        cholesterol: 0,
        isCustom: false
    ),
    FoodEntry(
        name: "Chocolate Peanut Butter",
        brand: "DiSano",
        calories: 635,
        protein: 23,
        carbs: 23.27,
        fat: 50,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .snacks,
        saturatedFat: 11,
        fiber: 6.4,
        sugar: 7,
        sodium: 170,
        cholesterol: 0,
        isCustom: false
    ),
    FoodEntry(
        name: "Whey Protein",
        brand: nil,
        calories: 392,
        protein: 72.74,
        carbs: 12.74,
        fat: 5.61,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .snacks,
        saturatedFat: 3.28,
        fiber: 0,
        sugar: 7.47,
        sodium: 350,
        cholesterol: 193.38,
        isCustom: false
    ),
    FoodEntry(
        name: "Pure Ghee",
        brand: nil,
        calories: 938.8,
        protein: 0.13,
        carbs: 0,
        fat: 99.78,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .lunch,
        saturatedFat: 0,
        fiber: 0,
        sugar: 0,
        sodium: 0,
        cholesterol: 0,
        isCustom: false
    ),
    FoodEntry(
        name: "Egg Mayonnaise",
        brand: "Dr. Oetker",
        calories: 618.1,
        protein: 2.4,
        carbs: 9.4,
        fat: 63.4,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .snacks,
        saturatedFat: 11.3,
        fiber: 0,
        sugar: 5.6,
        sodium: 611.3,
        cholesterol: 16,
        isCustom: false
    ),
    FoodEntry(
        name: "Toned Milk",
        brand: "Vijaya",
        calories: 57.6,
        protein: 2.9,
        carbs: 4.6,
        fat: 3.0,
        servingSize: "100 ml",
        servingAmount: 100,
        servingUnit: "ml",
        meal: .breakfast,
        saturatedFat: 1.8,
        fiber: 0,
        sugar: 4.6,
        sodium: 42,
        cholesterol: 10.5,
        isCustom: false
    ),
    FoodEntry(
        name: "White Bread",
        brand: "Britannia",
        calories: 279,
        protein: 6.9,
        carbs: 58.8,
        fat: 1.8,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .breakfast,
        saturatedFat: 0.7,
        fiber: 0,
        sugar: 13.4,
        sodium: 242,
        cholesterol: 0,
        isCustom: false
    ),
    FoodEntry(
        name: "Bananas",
        brand: nil,
        calories: 88,
        protein: 0.74,
        carbs: 23.0,
        fat: 0.29,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .snacks,
        saturatedFat: 0,
        fiber: 1.7,
        sugar: 15.8,
        sodium: 0,
        cholesterol: 0,
        isCustom: false
    ),
    FoodEntry(
        name: "Pumpkin Seeds (raw)",
        brand: nil,
        calories: 555,
        protein: 29.9,
        carbs: 18.7,
        fat: 40.0,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .snacks,
        saturatedFat: 0,
        fiber: 5.1,
        sugar: 0,
        sodium: 0,
        cholesterol: 0,
        isCustom: false
    ),
    FoodEntry(
        name: "Potatoes, gold, without skin, raw",
        brand: nil,
        calories: 72,
        protein: 1.81,
        carbs: 16.0,
        fat: 0.26,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .lunch,
        saturatedFat: 0,
        fiber: 13.8,
        sugar: 0.65,
        sodium: 2,
        cholesterol: 0,
        isCustom: false
    ),
    FoodEntry(
        name: "Honey",
        brand: nil,
        calories: 304,
        protein: 0.3,
        carbs: 82.4,
        fat: 0,
        servingSize: "100 g",
        servingAmount: 100,
        servingUnit: "g",
        meal: .breakfast,
        saturatedFat: 0,
        fiber: 0.2,
        sugar: 82.12,
        sodium: 4,
        cholesterol: 0,
        isCustom: false
    ),
    FoodEntry(
        name: "Farmlite Oats & Raisins Cookies",
        brand: "Sunfeast",
        calories: 42.8,
        protein: 0.66,
        carbs: 6.31,
        fat: 1.79,
        servingSize: "1 cookie (9g)",
        servingAmount: 1,
        servingUnit: "cookie(s)",
        meal: .snacks,
        saturatedFat: 0.83,
        fiber: 0.56,
        sugar: 2.27,
        sodium: 26.8,
        cholesterol: 0,
        equivalentGrams: 9,
        isCustom: false
    ),
    FoodEntry(
        name: "Hide & Seek Milano Cookies",
        brand: "Parle",
        calories: 52.1,
        protein: 0.53,
        carbs: 6.52,
        fat: 2.66,
        servingSize: "1 cookie (10g)",
        servingAmount: 1,
        servingUnit: "cookie(s)",
        meal: .snacks,
        saturatedFat: 1.58,
        fiber: 0,
        sugar: 3.17,
        sodium: 20,
        cholesterol: 0.4,
        equivalentGrams: 10,
        isCustom: false
    ),
    FoodEntry(
        name: "Cocoa Powder (Unsweetened)",
        brand: "Hershey's",
        calories: 61.4,
        protein: 2.94,
        carbs: 8.7,
        fat: 1.65,
        servingSize: "1 tbsp (15g)",
        servingAmount: 1,
        servingUnit: "tbsp",
        meal: .snacks,
        saturatedFat: 0.98,
        fiber: 4.95,
        sugar: 0.27,
        sodium: 0.6,
        cholesterol: 0,
        equivalentGrams: 15,
        isCustom: false
    )
]
