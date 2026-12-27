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
    @Published var recentFoodNames: [String] = []
    @Published var hiddenFoodNames: [String] = []

    /// Active meal/hour context when navigating from HomeView or quick-logging
    @Published var activeLogMeal: MealType = MealType.forHour(Calendar.current.component(.hour, from: Date()))
    @Published var activeLogHour: Int = Calendar.current.component(.hour, from: Date())
    @Published var lastLoggedEntryID: UUID? = nil

    private var modelContext: ModelContext

    private var dailyNutritionCache: [String: DailyNutrition] = [:]
    private var isHistoryCacheLoaded: Bool = false
    private var hasLoadedTodayOnce: Bool = false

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
        loadRecentFoods()
        loadHiddenFoods()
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

            modelContext.insert(SDNutritionGoal(goal: loaded.goal))

            for fav in loaded.favorites {
                modelContext.insert(SDFavoriteFood(fav: fav))
            }

            for (dateStr, entries) in loaded.entriesByDate {
                for entry in entries {
                    modelContext.insert(SDFoodEntry(dateString: dateStr, entry: entry))
                }
            }

            for (dateStr, amount) in loaded.waterByDate {
                modelContext.insert(SDWaterEntry(dateString: dateStr, amount: amount))
            }

            try? modelContext.save()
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

    /// Unified catalog combining custom/edited favorites and built-in foods, sorted by recency
    var allCatalogFoods: [FoodEntry] {
        var items = favorites.map { fav in
            FoodEntry(
                name: fav.name, brand: fav.brand,
                calories: fav.calories, protein: fav.protein,
                carbs: fav.carbs, fat: fav.fat,
                servingSize: fav.servingSize,
                servingAmount: fav.servingAmount,
                servingUnit: fav.servingUnit,
                meal: activeLogMeal,
                saturatedFat: fav.saturatedFat,
                fiber: fav.fiber, sugar: fav.sugar,
                sodium: fav.sodium, cholesterol: fav.cholesterol,
                equivalentGrams: fav.equivalentGrams,
                isCustom: true
            )
        }

        let dbItems = foodDatabase.filter { !hiddenFoodNames.contains($0.name) }
        items.append(contentsOf: dbItems)

        var uniqueNames = Set<String>()
        var uniqueItems = [FoodEntry]()
        for item in items {
            if !uniqueNames.contains(item.name) {
                uniqueNames.insert(item.name)
                uniqueItems.append(item)
            }
        }

        return uniqueItems.sorted {
            let i1 = recentFoodNames.firstIndex(of: $0.name) ?? Int.max
            let i2 = recentFoodNames.firstIndex(of: $1.name) ?? Int.max
            if i1 == i2 { return $0.name < $1.name }
            return i1 < i2
        }
    }

    /// Look up the base catalog definition of a food so inline quantity scrubbing always scales accurately
    func baseFood(named name: String) -> FoodEntry? {
        allCatalogFoods.first(where: { $0.name == name })
    }

    func refreshToday() {
        let now = Date()
        let todayKey = dateString(now)
        let yesterdayKey = dateString(Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now)

        today = fetchDailyNutrition(for: todayKey)
        yesterday = fetchDailyNutrition(for: yesterdayKey)
        dailyNutritionCache[todayKey] = today
        dailyNutritionCache[yesterdayKey] = yesterday
        hasLoadedTodayOnce = true
    }

    private func ensureHistoryCacheLoaded() {
        guard !isHistoryCacheLoaded else { return }
        isHistoryCacheLoaded = true

        var entriesByDate: [String: [FoodEntry]] = [:]
        let allEntriesDescriptor = FetchDescriptor<SDFoodEntry>()
        if let allSDEntries = try? modelContext.fetch(allEntriesDescriptor) {
            for sd in allSDEntries {
                entriesByDate[sd.dateString, default: []].append(sd.asStruct)
            }
        }

        var waterByDate: [String: Double] = [:]
        let allWaterDescriptor = FetchDescriptor<SDWaterEntry>()
        if let allSDWater = try? modelContext.fetch(allWaterDescriptor) {
            for sd in allSDWater {
                waterByDate[sd.dateString] = sd.amount
            }
        }

        var cache: [String: DailyNutrition] = [:]
        let allKeys = Set(entriesByDate.keys).union(waterByDate.keys)
        for key in allKeys {
            cache[key] = DailyNutrition(entries: entriesByDate[key] ?? [], water: waterByDate[key] ?? 0)
        }
        dailyNutritionCache = cache
    }

    private func fetchDailyNutrition(for dateStr: String) -> DailyNutrition {
        let entryDescriptor = FetchDescriptor<SDFoodEntry>(predicate: #Predicate { $0.dateString == dateStr })
        let sdEntries = (try? modelContext.fetch(entryDescriptor)) ?? []

        let waterDescriptor = FetchDescriptor<SDWaterEntry>(predicate: #Predicate { $0.dateString == dateStr })
        let water = (try? modelContext.fetch(waterDescriptor).first)?.amount ?? 0

        return DailyNutrition(entries: sdEntries.map { $0.asStruct }, water: water)
    }

    @discardableResult
    func addEntry(_ entry: FoodEntry) async -> FoodEntry {
        var normalized = entry
        if normalized.loggedHour == nil {
            normalized.loggedHour = Calendar.current.component(.hour, from: Date())
        }
        let sdEntry = SDFoodEntry(dateString: dateString(Date()), entry: normalized)
        modelContext.insert(sdEntry)
        try? modelContext.save()
        trackRecentFood(normalized.name)
        lastLoggedEntryID = normalized.id
        refreshToday()
        syncWidget()
        return normalized
    }

    /// Logs a food entry for one-time use today (counts toward today's overall macros, never saved to Saved Foods or recent catalog)
    @discardableResult
    func addOneTimeEntry(_ entry: FoodEntry) async -> FoodEntry {
        var normalized = entry
        if normalized.loggedHour == nil {
            normalized.loggedHour = Calendar.current.component(.hour, from: Date())
        }
        let sdEntry = SDFoodEntry(dateString: dateString(Date()), entry: normalized)
        modelContext.insert(sdEntry)
        try? modelContext.save()
        lastLoggedEntryID = normalized.id
        refreshToday()
        syncWidget()
        return normalized
    }

    /// Updates an already-logged food entry in place (e.g. inline gram/serving scrubber, meal change, or time-slot change)
    func updateLoggedEntry(_ updated: FoodEntry) {
        if let idx = today.entries.firstIndex(where: { $0.id == updated.id }) {
            today.entries[idx] = updated
        }
        let id = updated.id
        let descriptor = FetchDescriptor<SDFoodEntry>(predicate: #Predicate { $0.id == id })
        if let sdEntry = try? modelContext.fetch(descriptor).first {
            sdEntry.name = updated.name
            sdEntry.brand = updated.brand
            sdEntry.calories = updated.calories
            sdEntry.protein = updated.protein
            sdEntry.carbs = updated.carbs
            sdEntry.fat = updated.fat
            sdEntry.servingSize = updated.servingSize
            sdEntry.servingAmount = updated.servingAmount
            sdEntry.servingUnit = updated.servingUnit
            sdEntry.mealRawValue = updated.meal.rawValue
            sdEntry.loggedHour = updated.loggedHour
            sdEntry.saturatedFat = updated.saturatedFat
            sdEntry.fiber = updated.fiber
            sdEntry.sugar = updated.sugar
            sdEntry.sodium = updated.sodium
            sdEntry.cholesterol = updated.cholesterol
            sdEntry.equivalentGrams = updated.equivalentGrams
            try? modelContext.save()
            refreshToday()
            syncWidget()
        }
    }

    func deleteEntry(_ entry: FoodEntry) {
        let id = entry.id
        today.entries.removeAll { $0.id == id }
        if lastLoggedEntryID == id {
            lastLoggedEntryID = nil
        }

        Task { @MainActor in
            let descriptor = FetchDescriptor<SDFoodEntry>(predicate: #Predicate { $0.id == id })
            if let sdEntry = try? modelContext.fetch(descriptor).first {
                modelContext.delete(sdEntry)
                try? modelContext.save()
                syncWidget()
            }
        }
    }

    /// Updates a food definition inline in the catalog/favorites and propagates changes to today's logged entries
    func updateCatalogFood(originalName: String, with updatedFood: FoodEntry) {
        if let existingFav = favorites.first(where: { $0.name == originalName }) {
            let favId = existingFav.id
            let descriptor = FetchDescriptor<SDFavoriteFood>(predicate: #Predicate { $0.id == favId })
            if let sdFav = try? modelContext.fetch(descriptor).first {
                modelContext.delete(sdFav)
            }
        }

        let fav = FavoriteFood(
            name: updatedFood.name,
            brand: updatedFood.brand,
            calories: updatedFood.calories,
            protein: updatedFood.protein,
            carbs: updatedFood.carbs,
            fat: updatedFood.fat,
            servingSize: updatedFood.servingSize,
            servingAmount: updatedFood.servingAmount,
            servingUnit: updatedFood.servingUnit,
            saturatedFat: updatedFood.saturatedFat,
            fiber: updatedFood.fiber,
            sugar: updatedFood.sugar,
            sodium: updatedFood.sodium,
            cholesterol: updatedFood.cholesterol,
            equivalentGrams: updatedFood.equivalentGrams
        )
        modelContext.insert(SDFavoriteFood(fav: fav))
        try? modelContext.save()
        loadFavorites()
        updateLoggedEntriesToday(matching: originalName, with: updatedFood)
    }

    func updateLoggedEntriesToday(matching oldName: String, with newFood: FoodEntry) {
        let baseAmount = newFood.servingAmount ?? 100

        var anyUpdated = false
        for i in 0..<today.entries.count {
            if today.entries[i].name == oldName {
                let log = today.entries[i]
                let loggedAmount = log.servingAmount ?? baseAmount

                let ratio: Double
                if log.servingUnit == "g" && log.servingUnit != newFood.servingUnit, let eqGrams = newFood.equivalentGrams, eqGrams > 0 {
                    let units = loggedAmount / eqGrams
                    ratio = baseAmount > 0 ? (units / baseAmount) : 1
                } else {
                    ratio = baseAmount > 0 ? (loggedAmount / baseAmount) : 1
                }

                today.entries[i].name = newFood.name
                today.entries[i].brand = newFood.brand
                today.entries[i].calories = newFood.calories * ratio
                today.entries[i].protein = newFood.protein * ratio
                today.entries[i].carbs = newFood.carbs * ratio
                today.entries[i].fat = newFood.fat * ratio

                let id = log.id
                let descriptor = FetchDescriptor<SDFoodEntry>(predicate: #Predicate { $0.id == id })
                if let sdEntry = try? modelContext.fetch(descriptor).first {
                    sdEntry.name = newFood.name
                    sdEntry.brand = newFood.brand
                    sdEntry.calories = newFood.calories * ratio
                    sdEntry.protein = newFood.protein * ratio
                    sdEntry.carbs = newFood.carbs * ratio
                    sdEntry.fat = newFood.fat * ratio
                    try? modelContext.save()
                }
                anyUpdated = true
            }
        }

        if anyUpdated {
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
            servingSize: favorite.servingSize, servingAmount: favorite.servingAmount,
            servingUnit: favorite.servingUnit, meal: meal,
            loggedHour: Calendar.current.component(.hour, from: Date()),
            saturatedFat: favorite.saturatedFat, fiber: favorite.fiber, sugar: favorite.sugar,
            sodium: favorite.sodium, cholesterol: favorite.cholesterol,
            equivalentGrams: favorite.equivalentGrams, isCustom: true
        )
        await addEntry(entry)
    }

    func addFavorite(_ entry: FoodEntry) {
        let fav = FavoriteFood(
            name: entry.name, brand: entry.brand, calories: entry.calories, protein: entry.protein,
            carbs: entry.carbs, fat: entry.fat, servingSize: entry.servingSize, servingAmount: entry.servingAmount,
            servingUnit: entry.servingUnit, saturatedFat: entry.saturatedFat, fiber: entry.fiber,
            sugar: entry.sugar, sodium: entry.sodium, cholesterol: entry.cholesterol,
            equivalentGrams: entry.equivalentGrams
        )
        modelContext.insert(SDFavoriteFood(fav: fav))
        try? modelContext.save()
        loadFavorites()
    }

    /// Saves a custom food directly into Saved Foods (favorites) and moves it to the top of Saved Foods without logging it to today's meals
    func saveCustomFoodToCatalog(_ entry: FoodEntry) {
        if let existing = favorites.first(where: { $0.name.caseInsensitiveCompare(entry.name) == .orderedSame }) {
            let favId = existing.id
            let descriptor = FetchDescriptor<SDFavoriteFood>(predicate: #Predicate { $0.id == favId })
            if let sdFav = try? modelContext.fetch(descriptor).first {
                modelContext.delete(sdFav)
            }
        }
        if hiddenFoodNames.contains(entry.name) {
            hiddenFoodNames.removeAll { $0 == entry.name }
            saveHiddenFoods()
        }
        addFavorite(entry)
        trackRecentFood(entry.name)
    }

    func removeFavorite(_ fav: FavoriteFood) {
        let id = fav.id
        favorites.removeAll { $0.id == id }

        Task { @MainActor in
            let descriptor = FetchDescriptor<SDFavoriteFood>(predicate: #Predicate { $0.id == id })
            if let sdFav = try? modelContext.fetch(descriptor).first {
                modelContext.delete(sdFav)
                try? modelContext.save()
            }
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
        guard !hasLoadedTodayOnce else { return }
        refreshToday()
    }

    private func syncWidget() {
        SharedData.write(caloriesConsumed: today.totalCalories, calorieGoal: goal.calories)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func dailyNutrition(for date: Date) -> DailyNutrition {
        ensureHistoryCacheLoaded()
        let dateStr = dateString(date)
        return dailyNutritionCache[dateStr] ?? DailyNutrition(entries: [], water: 0)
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

    func monthlyCalories(year: Int) -> [MonthDataPoint] {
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

    func yearlyAverageDailyCalories(year: Int) -> Double {
        let months = monthlyCalories(year: year)
        let active = months.filter { $0.value > 0 }
        guard !active.isEmpty else { return 0 }
        return active.reduce(0) { $0 + $1.value } / Double(active.count)
    }

    func yearlyAverageDailyWater(year: Int) -> Double {
        let months = monthlyWater(year: year)
        let active = months.filter { $0.value > 0 }
        guard !active.isEmpty else { return 0 }
        return active.reduce(0) { $0 + $1.value } / Double(active.count)
    }

    private func loadRecentFoods() {
        if let data = UserDefaults.standard.data(forKey: "RecentFoods"),
           let decoded = try? JSONDecoder().decode([String].self, from: data) {
            recentFoodNames = decoded
        }
    }

    private func saveRecentFoods() {
        if let encoded = try? JSONEncoder().encode(recentFoodNames) {
            UserDefaults.standard.set(encoded, forKey: "RecentFoods")
        }
    }

    private func trackRecentFood(_ name: String) {
        recentFoodNames.removeAll { $0 == name }
        recentFoodNames.insert(name, at: 0)
        saveRecentFoods()
    }

    private func loadHiddenFoods() {
        if let data = UserDefaults.standard.data(forKey: "HiddenFoods"),
           let decoded = try? JSONDecoder().decode([String].self, from: data) {
            hiddenFoodNames = decoded
        }
    }

    private func saveHiddenFoods() {
        if let encoded = try? JSONEncoder().encode(hiddenFoodNames) {
            UserDefaults.standard.set(encoded, forKey: "HiddenFoods")
        }
    }

    func hideFood(name: String) {
        if !hiddenFoodNames.contains(name) {
            hiddenFoodNames.append(name)
            saveHiddenFoods()
        }
    }
}
