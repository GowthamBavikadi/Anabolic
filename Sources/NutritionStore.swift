import Foundation
import SwiftUI
import SwiftData
import WidgetKit

@MainActor
final class NutritionStore: ObservableObject {
    @Published var today = DailyNutrition(entries: [])
    @Published var yesterday = DailyNutrition(entries: [])
    
    @Published var goal: NutritionGoal = NutritionGoal() {
        didSet { saveGoal() }
    }
    
    @Published var favorites: [FavoriteFood] = []
    
    private var modelContext: ModelContext
    
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    
    private func dateString(_ date: Date) -> String { dateFormatter.string(from: date) }

    init(context: ModelContext) {
        self.modelContext = context
        migrateJSONIfNeeded()
        loadGoal()
        loadFavorites()
        refreshToday()
    }
    
    // Fallback initializer for previews
    init() {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: SDFoodEntry.self, SDWaterEntry.self, SDFavoriteFood.self, SDNutritionGoal.self, configurations: config)
        self.modelContext = container.mainContext
    }

    private func migrateJSONIfNeeded() {
        let fileURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("nutrition_data.json")
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        
        struct LegacyPersistedData: Codable {
            var entriesByDate: [String: [FoodEntry]]
            var waterByDate: [String: Double]
            var goal: NutritionGoal
            var favorites: [FavoriteFood]
        }
        
        if let data = try? Data(contentsOf: fileURL),
           let loaded = try? JSONDecoder().decode(LegacyPersistedData.self, from: data) {
            
            // Migrate Goal
            modelContext.insert(SDNutritionGoal(goal: loaded.goal))
            
            // Migrate Favorites
            for fav in loaded.favorites {
                modelContext.insert(SDFavoriteFood(fav: fav))
            }
            
            // Migrate Entries
            for (dateStr, entries) in loaded.entriesByDate {
                for entry in entries {
                    modelContext.insert(SDFoodEntry(dateString: dateStr, entry: entry))
                }
            }
            
            // Migrate Water
            for (dateStr, amount) in loaded.waterByDate {
                modelContext.insert(SDWaterEntry(dateString: dateStr, amount: amount))
            }
            
            try? modelContext.save()
            
            // Delete old JSON
            try? FileManager.default.removeItem(at: fileURL)
        }
    }

    private func loadGoal() {
        let descriptor = FetchDescriptor<SDNutritionGoal>()
        if let sdGoal = try? modelContext.fetch(descriptor).first {
            goal = sdGoal.asStruct
        } else {
            let newGoal = NutritionGoal()
            modelContext.insert(SDNutritionGoal(goal: newGoal))
            try? modelContext.save()
            goal = newGoal
        }
    }
    
    private func saveGoal() {
        let descriptor = FetchDescriptor<SDNutritionGoal>()
        if let sdGoal = try? modelContext.fetch(descriptor).first {
            sdGoal.calories = goal.calories
            sdGoal.protein = goal.protein
            sdGoal.carbs = goal.carbs
            sdGoal.fat = goal.fat
            sdGoal.water = goal.water
            sdGoal.bodyWeight = goal.bodyWeight
            try? modelContext.save()
        }
        syncWidget()
    }
    
    private func loadFavorites() {
        let descriptor = FetchDescriptor<SDFavoriteFood>()
        if let sdFavs = try? modelContext.fetch(descriptor) {
            favorites = sdFavs.map { $0.asStruct }
        }
    }

    func refreshToday() {
        let now = Date()
        let todayKey = dateString(now)
        let yesterdayKey = dateString(Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now)
        
        today = fetchDailyNutrition(for: todayKey)
        yesterday = fetchDailyNutrition(for: yesterdayKey)
    }
    
    private func fetchDailyNutrition(for dateStr: String) -> DailyNutrition {
        let entryDescriptor = FetchDescriptor<SDFoodEntry>(predicate: #Predicate { $0.dateString == dateStr })
        let sdEntries = (try? modelContext.fetch(entryDescriptor)) ?? []
        
        let waterDescriptor = FetchDescriptor<SDWaterEntry>(predicate: #Predicate { $0.dateString == dateStr })
        let water = (try? modelContext.fetch(waterDescriptor).first)?.amount ?? 0
        
        return DailyNutrition(entries: sdEntries.map { $0.asStruct }, water: water)
    }

    func addEntry(_ entry: FoodEntry) async {
        let sdEntry = SDFoodEntry(dateString: dateString(Date()), entry: entry)
        modelContext.insert(sdEntry)
        try? modelContext.save()
        refreshToday()
        syncWidget()
    }

    func deleteEntry(_ entry: FoodEntry) {
        let id = entry.id
        let descriptor = FetchDescriptor<SDFoodEntry>(predicate: #Predicate { $0.id == id })
        if let sdEntry = try? modelContext.fetch(descriptor).first {
            modelContext.delete(sdEntry)
            try? modelContext.save()
            refreshToday()
            syncWidget()
        }
    }
    
    func setWater(_ amount: Double) async {
        let dateStr = dateString(Date())
        let descriptor = FetchDescriptor<SDWaterEntry>(predicate: #Predicate { $0.dateString == dateStr })
        if let sdWater = try? modelContext.fetch(descriptor).first {
            sdWater.amount = amount
        } else {
            modelContext.insert(SDWaterEntry(dateString: dateStr, amount: amount))
        }
        try? modelContext.save()
        refreshToday()
    }

    func copyYesterday(meal: MealType) {
        let ydayEntries = yesterday.entries.filter { $0.meal == meal }
        for var entry in ydayEntries {
            entry.id = UUID()
            let sdEntry = SDFoodEntry(dateString: dateString(Date()), entry: entry)
            modelContext.insert(sdEntry)
        }
        try? modelContext.save()
        refreshToday()
        syncWidget()
    }

    func quickAdd(_ favorite: FavoriteFood, meal: MealType) async {
        let entry = FoodEntry(
            name: favorite.name, brand: favorite.brand, calories: favorite.calories,
            protein: favorite.protein, carbs: favorite.carbs, fat: favorite.fat,
            servingSize: favorite.servingSize, meal: meal,
            saturatedFat: favorite.saturatedFat, fiber: favorite.fiber, sugar: favorite.sugar,
            sodium: favorite.sodium, cholesterol: favorite.cholesterol, isCustom: true
        )
        await addEntry(entry)
    }

    func addFavorite(_ entry: FoodEntry) {
        let fav = FavoriteFood(
            name: entry.name, brand: entry.brand, calories: entry.calories, protein: entry.protein,
            carbs: entry.carbs, fat: entry.fat, servingSize: entry.servingSize, servingAmount: entry.servingAmount,
            servingUnit: entry.servingUnit, saturatedFat: entry.saturatedFat, fiber: entry.fiber,
            sugar: entry.sugar, sodium: entry.sodium, cholesterol: entry.cholesterol
        )
        modelContext.insert(SDFavoriteFood(fav: fav))
        try? modelContext.save()
        loadFavorites()
    }

    func removeFavorite(_ fav: FavoriteFood) {
        let id = fav.id
        let descriptor = FetchDescriptor<SDFavoriteFood>(predicate: #Predicate { $0.id == id })
        if let sdFav = try? modelContext.fetch(descriptor).first {
            modelContext.delete(sdFav)
            try? modelContext.save()
            loadFavorites()
        }
    }

    func isFavorite(_ name: String) -> Bool {
        favorites.contains { $0.name == name }
    }

    func toggleFavorite(_ entry: FoodEntry) {
        if let index = favorites.firstIndex(where: { $0.name == entry.name }) {
            removeFavorite(favorites[index])
        } else {
            addFavorite(entry)
        }
    }

    func loadToday() async {
        refreshToday()
    }

    private func syncWidget() {
        SharedData.write(caloriesConsumed: today.totalCalories, calorieGoal: goal.calories)
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    func dailyNutrition(for date: Date) -> DailyNutrition {
        let dateStr = dateString(date)
        return fetchDailyNutrition(for: dateStr)
    }

    func stats(for date: Date) -> DayStats {
        let daily = dailyNutrition(for: date)
        guard goal.calories > 0, goal.protein > 0, goal.water > 0 else {
            return DayStats(calorieProgress: 0, proteinProgress: 0, waterProgress: 0)
        }
        return DayStats(
            calorieProgress: min(daily.totalCalories / goal.calories, 1),
            proteinProgress: min(daily.totalProtein / goal.protein, 1),
            waterProgress: min(daily.water / goal.water, 1)
        )
    }

    func monthStats(month: Int, year: Int) -> DayStats {
        let calendar = Calendar.current
        var matches: [DayStats] = []
        
        guard let date = calendar.date(from: DateComponents(year: year, month: month)),
              let range = calendar.range(of: .day, in: .month, for: date) else {
            return DayStats(calorieProgress: 0, proteinProgress: 0, waterProgress: 0)
        }
        
        for day in range {
            if let d = calendar.date(from: DateComponents(year: year, month: month, day: day)) {
                matches.append(stats(for: d))
            }
        }
        
        let count = Double(matches.count)
        if count == 0 { return DayStats(calorieProgress: 0, proteinProgress: 0, waterProgress: 0) }
        
        return DayStats(
            calorieProgress: matches.reduce(0) { $0 + $1.calorieProgress } / count,
            proteinProgress: matches.reduce(0) { $0 + $1.proteinProgress } / count,
            waterProgress: matches.reduce(0) { $0 + $1.waterProgress } / count
        )
    }

    // MARK: - Trend / Highlight Helpers

    /// Monthly calorie totals (average per day) for the last 12 months of a given year.
    func monthlyCalories(year: Int) -> [MonthDataPoint] {
        let calendar = Calendar.current
        let now = Date()
        let currentYear = calendar.component(.year, from: now)
        let currentMonth = calendar.component(.month, from: now)

        return (1...12).map { month in
            // Skip future months for the current year
            if year == currentYear && month > currentMonth {
                return MonthDataPoint(month: month, value: 0)
            }

            guard let date = calendar.date(from: DateComponents(year: year, month: month)),
                  let range = calendar.range(of: .day, in: .month, for: date) else {
                return MonthDataPoint(month: month, value: 0)
            }

            var total: Double = 0
            var daysWithData = 0
            for day in range {
                if let d = calendar.date(from: DateComponents(year: year, month: month, day: day)) {
                    let daily = dailyNutrition(for: d)
                    if daily.totalCalories > 0 {
                        total += daily.totalCalories
                        daysWithData += 1
                    }
                }
            }
            let avg = daysWithData > 0 ? total / Double(daysWithData) : 0
            return MonthDataPoint(month: month, value: avg)
        }
    }

    /// Monthly water totals (average per day in ml) for the last 12 months of a given year.
    func monthlyWater(year: Int) -> [MonthDataPoint] {
        let calendar = Calendar.current
        let now = Date()
        let currentYear = calendar.component(.year, from: now)
        let currentMonth = calendar.component(.month, from: now)

        return (1...12).map { month in
            if year == currentYear && month > currentMonth {
                return MonthDataPoint(month: month, value: 0)
            }

            guard let date = calendar.date(from: DateComponents(year: year, month: month)),
                  let range = calendar.range(of: .day, in: .month, for: date) else {
                return MonthDataPoint(month: month, value: 0)
            }

            var total: Double = 0
            var daysWithData = 0
            for day in range {
                if let d = calendar.date(from: DateComponents(year: year, month: month, day: day)) {
                    let daily = dailyNutrition(for: d)
                    if daily.water > 0 {
                        total += daily.water
                        daysWithData += 1
                    }
                }
            }
            let avg = daysWithData > 0 ? total / Double(daysWithData) : 0
            return MonthDataPoint(month: month, value: avg)
        }
    }

    /// Average daily calories over the last N days.
    func averageDailyCalories(days: Int) -> Double {
        let calendar = Calendar.current
        var total: Double = 0
        var count = 0
        for i in 0..<days {
            guard let d = calendar.date(byAdding: .day, value: -i, to: Date()) else { continue }
            let daily = dailyNutrition(for: d)
            if daily.totalCalories > 0 {
                total += daily.totalCalories
                count += 1
            }
        }
        return count > 0 ? total / Double(count) : 0
    }

    /// Average daily water over the last N days.
    func averageDailyWater(days: Int) -> Double {
        let calendar = Calendar.current
        var total: Double = 0
        var count = 0
        for i in 0..<days {
            guard let d = calendar.date(byAdding: .day, value: -i, to: Date()) else { continue }
            let daily = dailyNutrition(for: d)
            if daily.water > 0 {
                total += daily.water
                count += 1
            }
        }
        return count > 0 ? total / Double(count) : 0
    }

    /// Last 7 days calories data points (chronological order)
    func last7DaysCalories() -> [DayDataPoint] {
        let calendar = Calendar.current
        let today = Date()
        var points: [DayDataPoint] = []
        for i in (0..<7).reversed() {
            guard let d = calendar.date(byAdding: .day, value: -i, to: today),
                  let startOfDay = calendar.date(bySettingHour: 0, minute: 0, second: 0, of: d) else { continue }
            let daily = dailyNutrition(for: d)
            points.append(DayDataPoint(date: startOfDay, value: daily.totalCalories))
        }
        return points
    }

    /// Last 7 days water data points (chronological order)
    func last7DaysWater() -> [DayDataPoint] {
        let calendar = Calendar.current
        let today = Date()
        var points: [DayDataPoint] = []
        for i in (0..<7).reversed() {
            guard let d = calendar.date(byAdding: .day, value: -i, to: today),
                  let startOfDay = calendar.date(bySettingHour: 0, minute: 0, second: 0, of: d) else { continue }
            let daily = dailyNutrition(for: d)
            points.append(DayDataPoint(date: startOfDay, value: daily.water))
        }
        return points
    }

    /// Yearly average daily calories.
    func yearlyAverageDailyCalories(year: Int) -> Double {
        let months = monthlyCalories(year: year)
        let active = months.filter { $0.value > 0 }
        guard !active.isEmpty else { return 0 }
        return active.reduce(0) { $0 + $1.value } / Double(active.count)
    }

    /// Yearly average daily water.
    func yearlyAverageDailyWater(year: Int) -> Double {
        let months = monthlyWater(year: year)
        let active = months.filter { $0.value > 0 }
        guard !active.isEmpty else { return 0 }
        return active.reduce(0) { $0 + $1.value } / Double(active.count)
    }
}
