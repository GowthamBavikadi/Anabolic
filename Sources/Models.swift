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
        case .breakfast: return "cup.and.saucer.fill"
        case .lunch: return "takeoutbag.and.cup.and.straw.fill"
        case .snacks: return "carrot.fill"
        case .dinner: return "fork.knife"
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
    var servingAmount: Double?
    var servingUnit: String?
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
    var servingAmount: Double?
    var servingUnit: String?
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

enum Theme {
    static let background = Color.black
    static let card = Color(red: 0.11, green: 0.11, blue: 0.12) // #1C1C1E
    static let cardAlt = Color(red: 0.14, green: 0.14, blue: 0.15) // #242426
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

// MARK: - SwiftData Persistence Models

import SwiftData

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
    
    var saturatedFat: Double
    var fiber: Double
    var sugar: Double
    var sodium: Double
    var cholesterol: Double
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
        self.saturatedFat = entry.saturatedFat
        self.fiber = entry.fiber
        self.sugar = entry.sugar
        self.sodium = entry.sodium
        self.cholesterol = entry.cholesterol
        self.isCustom = entry.isCustom
    }
    
    var asStruct: FoodEntry {
        FoodEntry(
            id: id, name: name, brand: brand, calories: calories, protein: protein,
            carbs: carbs, fat: fat, servingSize: servingSize, servingAmount: servingAmount,
            servingUnit: servingUnit, meal: MealType(rawValue: mealRawValue) ?? .snacks,
            saturatedFat: saturatedFat, fiber: fiber, sugar: sugar, sodium: sodium,
            cholesterol: cholesterol, isCustom: isCustom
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
    }
    
    var asStruct: FavoriteFood {
        FavoriteFood(
            id: id, name: name, brand: brand, calories: calories, protein: protein,
            carbs: carbs, fat: fat, servingSize: servingSize, servingAmount: servingAmount,
            servingUnit: servingUnit, saturatedFat: saturatedFat, fiber: fiber,
            sugar: sugar, sodium: sodium, cholesterol: cholesterol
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
    
    init(entry: WorkoutLogEntry) {
        self.id = entry.id
        self.exerciseName = entry.exerciseName
        self.bodyPart = entry.bodyPart
        self.date = entry.date
        self.sets = entry.sets.map { SDSetEntry(set: $0) }
        self.rpe = entry.rpe
        self.notes = entry.notes
    }
    
    var asStruct: WorkoutLogEntry {
        WorkoutLogEntry(id: id, exerciseName: exerciseName, bodyPart: bodyPart, date: date, sets: sets.map { $0.asStruct }, rpe: rpe, notes: notes)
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
    )
]
