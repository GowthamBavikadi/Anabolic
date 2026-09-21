import Foundation
import SwiftUI

enum MealType: String, CaseIterable, Identifiable, Codable {
    case breakfast = "Breakfast"
    case lunch = "Lunch"
    case snacks = "Snacks"
    case dinner = "Dinner"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .snacks: return "leaf.fill"
        case .dinner: return "moon.stars.fill"
        }
    }
}

struct FoodEntry: Identifiable, Hashable, Codable {
    var id = UUID()
    var name: String
    var brand: String?
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var servingSize: String
    var meal: MealType

    var saturatedFat: Double = 0
    var fiber: Double = 0
    var sugar: Double = 0
    var sodium: Double = 0
    var cholesterol: Double = 0
    var isCustom: Bool = false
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
    var saturatedFat: Double
    var fiber: Double
    var sugar: Double
    var sodium: Double
    var cholesterol: Double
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

enum HealthRingColors {
    static let calories = Color(red: 0.98, green: 0.07, blue: 0.31)
    static let protein = Color(red: 0.57, green: 0.91, blue: 0.16)
    static let water = Color(red: 0.0, green: 0.78, blue: 0.98)
}

enum Theme {
    static let background = Color.black
    static let card = Color(red: 0.11, green: 0.11, blue: 0.13)
    static let cardAlt = Color(red: 0.15, green: 0.15, blue: 0.17)
    static let border = Color.white.opacity(0.08)
    static let textSecondary = Color.white.opacity(0.6)
    static let textTertiary = Color.white.opacity(0.35)
}

// MARK: - Workout Models

struct ExerciseDefinition: Identifiable, Hashable, Codable {
    var id = UUID()
    var name: String
    var bodyPart: String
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

    var topSet: SetEntry? { sets.max(by: { $0.weight < $1.weight }) }
}

struct PersonalRecord: Identifiable, Hashable, Codable {
    var id = UUID()
    var exerciseName: String
    var bestWeight: Double
    var reps: Int
    var date: Date

    // Epley formula, same estimate style as the "Est.1RM" column in the trainer's sheet
    var estimated1RM: Double { bestWeight * (1 + Double(reps) / 30.0) }
}
