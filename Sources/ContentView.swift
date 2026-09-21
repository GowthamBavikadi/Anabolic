import SwiftUI
import Combine
import WidgetKit

struct ContentView: View {
    @StateObject private var store = NutritionStore()
    @StateObject private var workoutStore = WorkoutStore()

    var body: some View {
        TabView {
            HomeView()
                .environmentObject(store)
                .tabItem { Label("Home", systemImage: "house.fill") }

            LogView()
                .environmentObject(store)
                .tabItem { Label("Log", systemImage: "plus.circle.fill") }

            WorkoutView()
                .environmentObject(workoutStore)
                .tabItem { Label("Workout", systemImage: "dumbbell.fill") }
        }
        .preferredColorScheme(.dark)
        .tint(.orange)
    }
}

final class NutritionStore: ObservableObject {
    @Published var today = DailyNutrition(entries: [])
    @Published var yesterday = DailyNutrition(entries: [])
    @Published var goal: NutritionGoal {
        didSet { persist() }
    }
    @Published var favorites: [FavoriteFood] {
        didSet { persist() }
    }
    @Published var history: [Date: DayStats] = [:]

    private var entriesByDate: [String: [FoodEntry]] {
        didSet { persist() }
    }
    private var waterByDate: [String: Double] {
        didSet { persist() }
    }

    private struct PersistedData: Codable {
        var entriesByDate: [String: [FoodEntry]]
        var waterByDate: [String: Double]
        var goal: NutritionGoal
        var favorites: [FavoriteFood]
    }

    private var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("nutrition_data.json")
    }

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private func dateString(_ date: Date) -> String { dateFormatter.string(from: date) }

    init() {
        if let data = try? Data(contentsOf: FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("nutrition_data.json")),
           let loaded = try? JSONDecoder().decode(PersistedData.self, from: data) {
            entriesByDate = loaded.entriesByDate
            waterByDate = loaded.waterByDate
            goal = loaded.goal
            favorites = loaded.favorites
        } else {
            entriesByDate = [:]
            waterByDate = [:]
            goal = NutritionGoal()
            favorites = []
        }
        refreshToday()
    }

    // Single small JSON file on the phone — no network, no server, no API.
    private func persist() {
        let data = PersistedData(entriesByDate: entriesByDate, waterByDate: waterByDate, goal: goal, favorites: favorites)
        guard let encoded = try? JSONEncoder().encode(data) else { return }
        try? encoded.write(to: fileURL, options: .atomic)
        syncWidget()
    }

    private func syncWidget() {
        SharedData.write(caloriesConsumed: today.totalCalories, calorieGoal: goal.calories)
        WidgetCenter.shared.reloadAllTimelines()
    }

    // Recomputes today/yesterday from stored data — handles the day rolling over
    // while the app was backgrounded, and is called whenever Home appears.
    func refreshToday() {
        let now = Date()
        let todayKey = dateString(now)
        let yesterdayKey = dateString(Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now)
        today = DailyNutrition(entries: entriesByDate[todayKey] ?? [], water: waterByDate[todayKey] ?? 0)
        yesterday = DailyNutrition(entries: entriesByDate[yesterdayKey] ?? [], water: waterByDate[yesterdayKey] ?? 0)
    }

    // Kept as an async function so existing call sites (.task { await store.loadToday() })
    // don't need changes — it's just a local refresh now, nothing to await over the network.
    @MainActor
    func loadToday() async {
        refreshToday()
    }

    @MainActor
    func addEntry(_ entry: FoodEntry) async {
        let key = dateString(Date())
        entriesByDate[key, default: []].append(entry)
        refreshToday()
    }

    @MainActor
    func setWater(_ amount: Double) async {
        let key = dateString(Date())
        waterByDate[key] = amount
        refreshToday()
    }

    @MainActor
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

    func isFavorite(_ name: String) -> Bool {
        favorites.contains { $0.name == name }
    }

    func toggleFavorite(_ entry: FoodEntry) {
        if let index = favorites.firstIndex(where: { $0.name == entry.name }) {
            favorites.remove(at: index)
        } else {
            favorites.append(FavoriteFood(
                name: entry.name, brand: entry.brand, calories: entry.calories,
                protein: entry.protein, carbs: entry.carbs, fat: entry.fat,
                servingSize: entry.servingSize, saturatedFat: entry.saturatedFat,
                fiber: entry.fiber, sugar: entry.sugar, sodium: entry.sodium,
                cholesterol: entry.cholesterol
            ))
        }
    }

    func copyYesterday(meal: MealType) {
        let copied = yesterday.entries(for: meal).map { entry in
            FoodEntry(
                name: entry.name, brand: entry.brand, calories: entry.calories,
                protein: entry.protein, carbs: entry.carbs, fat: entry.fat,
                servingSize: entry.servingSize, meal: entry.meal,
                saturatedFat: entry.saturatedFat, fiber: entry.fiber, sugar: entry.sugar,
                sodium: entry.sodium, cholesterol: entry.cholesterol, isCustom: entry.isCustom
            )
        }
        let key = dateString(Date())
        entriesByDate[key, default: []].append(contentsOf: copied)
        refreshToday()
    }

    func deleteEntry(_ entry: FoodEntry) {
        let key = dateString(Date())
        entriesByDate[key]?.removeAll { $0.id == entry.id }
        refreshToday()
    }

    func stats(for date: Date) -> DayStats {
        history[Calendar.current.startOfDay(for: date)]
            ?? DayStats(calorieProgress: 0, proteinProgress: 0, waterProgress: 0)
    }

    func monthStats(month: Int, year: Int) -> DayStats {
        let calendar = Calendar.current
        let matches = history.filter {
            let comps = calendar.dateComponents([.month, .year], from: $0.key)
            return comps.month == month && comps.year == year
        }
        guard !matches.isEmpty else { return DayStats(calorieProgress: 0, proteinProgress: 0, waterProgress: 0) }
        let count = Double(matches.count)
        return DayStats(
            calorieProgress: matches.reduce(0) { $0 + $1.value.calorieProgress } / count,
            proteinProgress: matches.reduce(0) { $0 + $1.value.proteinProgress } / count,
            waterProgress: matches.reduce(0) { $0 + $1.value.waterProgress } / count
        )
    }
}

#Preview {
    ContentView()
}
