import SwiftUI

// MARK: - Time-Slot Based Log View

struct LogView: View {
    @EnvironmentObject var store: NutritionStore
    @State private var query = ""
    @State private var showingAddSheet = false
    @State private var selectedTimeSlot: Int? = nil
    @State private var showingAddCustom = false
    @State private var editingFavorite: FavoriteFood? = nil

    /// Generate hourly time slots from 6 AM to 11 PM
    private var timeSlots: [Int] { Array(6...23) }

    private func timeLabel(for hour: Int) -> String {
        let h = hour % 12 == 0 ? 12 : hour % 12
        let suffix = hour < 12 ? "AM" : "PM"
        return "\(h) \(suffix)"
    }

    /// Entries grouped by the hour they were logged
    private func entries(forHour hour: Int) -> [FoodEntry] {
        let calendar = Calendar.current
        return store.today.entries.filter {
            // We store entries without explicit time, so distribute by meal
            // Map meals to approximate hours
            let mealHour: Int
            switch $0.meal {
            case .breakfast: mealHour = 8
            case .lunch: mealHour = 13
            case .snacks: mealHour = 16
            case .dinner: mealHour = 20
            }
            return mealHour == hour
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {

                    // MARK: - Header
                    HStack(alignment: .center) {
                        Text("TODAY")
                            .font(.system(size: 28, weight: .black, design: .default))
                            .foregroundStyle(.white)
                            .tracking(1)
                        Spacer()
                        NavigationLink {
                            AddCustomFoodView()
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(Color.white.opacity(0.12), in: Circle())
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    // MARK: - Macro Summary Bar
                    MacroSummaryBar(store: store)
                        .padding(.top, 12)
                        .padding(.horizontal)

                    // MARK: - Search Bar
                    CapsuleSearchBar(text: $query, placeholder: "Search for a food")
                        .padding(.top, 16)

                    // MARK: - Content
                    if !query.isEmpty {
                        SearchResultsView(query: query, store: store)
                    } else {
                        // MARK: - Time-Slot Grid
                        VStack(spacing: 0) {
                            ForEach(timeSlots, id: \.self) { hour in
                                TimeSlotRow(
                                    hour: hour,
                                    label: timeLabel(for: hour),
                                    entries: entriesForTimeSlot(hour),
                                    onAdd: {
                                        selectedTimeSlot = hour
                                        showingAddSheet = true
                                    },
                                    onDeleteEntry: { entry in
                                        store.deleteEntry(entry)
                                    }
                                )
                            }
                        }
                        .padding(.top, 12)

                        // MARK: - Favorites Section
                        if !store.favorites.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("Saved Foods")
                                        .font(.title3.weight(.bold))
                                        .foregroundStyle(.white)
                                    Spacer()
                                }
                                .padding(.horizontal)
                                .padding(.top, 20)

                                VStack(spacing: 8) {
                                    ForEach(store.favorites) { favorite in
                                        HStack(spacing: 12) {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(favorite.name)
                                                    .font(.subheadline.weight(.medium))
                                                    .foregroundStyle(.white)
                                                    .lineLimit(1)
                                                HStack(spacing: 4) {
                                                    if let brand = favorite.brand, !brand.isEmpty {
                                                        Text(brand)
                                                            .font(.caption)
                                                            .foregroundStyle(Theme.textSecondary)
                                                    }
                                                    Text(favorite.servingSize)
                                                        .font(.caption)
                                                        .foregroundStyle(Theme.textTertiary)
                                                }
                                            }
                                            Spacer()
                                            Text("\(Int(favorite.calories)) cal")
                                                .font(.caption.weight(.medium))
                                                .foregroundStyle(Theme.textSecondary)

                                            // Edit button
                                            Button {
                                                editingFavorite = favorite
                                            } label: {
                                                Image(systemName: "pencil")
                                                    .font(.system(size: 13))
                                                    .foregroundStyle(Theme.textTertiary)
                                            }
                                            .buttonStyle(.plain)

                                            // Quick add
                                            Button {
                                                Task { await store.quickAdd(favorite, meal: currentMealType()) }
                                            } label: {
                                                Image(systemName: "plus.circle.fill")
                                                    .font(.system(size: 22))
                                                    .foregroundStyle(.white)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 12)
                                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                                        )
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }
                }
                .padding(.bottom, 120)
            }
            .scrollDismissesKeyboard(.immediately)
            .background(Theme.background)
            .navigationBarHidden(true)
            .navigationDestination(for: FoodEntry.self) { entry in
                FoodDetailView(entry: entry)
            }
            .sheet(isPresented: $showingAddSheet) {
                AddFoodToSlotSheet(
                    hour: selectedTimeSlot ?? 12,
                    timeLabel: timeLabel(for: selectedTimeSlot ?? 12)
                )
                .presentationDetents([.large])
            }
            .sheet(item: $editingFavorite) { favorite in
                EditFavoriteNameSheet(favorite: favorite)
            }
        }
    }

    /// Map hours to entries using meal type approximation
    private func entriesForTimeSlot(_ hour: Int) -> [FoodEntry] {
        let meal: MealType?
        switch hour {
        case 6...10: meal = .breakfast
        case 11...14: meal = .lunch
        case 15...17: meal = .snacks
        case 18...23: meal = .dinner
        case 24...5: meal = .snacks
        default: meal = nil
        }
        guard let m = meal else { return [] }
        return store.today.entries.filter { $0.meal == m }
    }

    private func currentMealType() -> MealType {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 6...10: return .breakfast
        case 11...14: return .lunch
        case 15...17: return .snacks
        case 24...5: return .snacks
        default: return .dinner
        }
    }
}

// MARK: - Macro Summary Bar

private struct MacroSummaryBar: View {
    @ObservedObject var store: NutritionStore

    var body: some View {
        HStack(spacing: 16) {
            MacroPill(
                icon: "flame.fill",
                label: "\(Int(store.today.totalCalories)) / \(Int(store.goal.calories))",
                color: HealthRingColors.calories
            )
            MacroPill(
                icon: nil,
                label: "P \(Int(store.today.totalProtein)) / \(Int(store.goal.protein))",
                color: .purple
            )
            MacroPill(
                icon: nil,
                label: "F \(Int(store.today.totalFat)) / \(Int(store.goal.fat))",
                color: .orange
            )
            MacroPill(
                icon: nil,
                label: "C \(Int(store.today.totalCarbs)) / \(Int(store.goal.carbs))",
                color: .teal
            )
        }
    }
}

private struct MacroPill: View {
    let icon: String?
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 3) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(color)
            }
            Text(label)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.8))
        }
    }
}

// MARK: - Time Slot Row

private struct TimeSlotRow: View {
    let hour: Int
    let label: String
    let entries: [FoodEntry]
    let onAdd: () -> Void
    let onDeleteEntry: (FoodEntry) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Divider line
            Rectangle()
                .fill(Color.white.opacity(0.06))
                .frame(height: 0.5)

            HStack(alignment: .top, spacing: 10) {
                // Time label
                Text(label)
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundStyle(Theme.textTertiary)
                    .frame(width: 55, alignment: .leading)

                // Plus button
                Button(action: onAdd) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.5))
                        .frame(width: 22, height: 22)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)

                // Logged entries
                if !entries.isEmpty {
                    VStack(spacing: 6) {
                        ForEach(entries) { entry in
                            NavigationLink(value: entry) {
                                HStack(spacing: 8) {
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(entry.name)
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(.white)
                                            .lineLimit(1)
                                        HStack(spacing: 4) {
                                            Text("\(Int(entry.calories)) cal")
                                                .font(.system(size: 11))
                                                .foregroundStyle(Theme.textSecondary)
                                            Text("•")
                                                .font(.system(size: 9))
                                                .foregroundStyle(Theme.textTertiary)
                                            Text(entry.servingSize)
                                                .font(.system(size: 11))
                                                .foregroundStyle(Theme.textTertiary)
                                        }
                                    }
                                    Spacer()
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.leading, 4)
                }

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, entries.isEmpty ? 14 : 10)
        }
    }
}

// MARK: - Search Results View

private struct SearchResultsView: View {
    let query: String
    @ObservedObject var store: NutritionStore

    private var results: [FoodEntry] {
        foodDatabase.filter {
            $0.name.localizedCaseInsensitiveContains(query) ||
            ($0.brand?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    private var favoriteResults: [FavoriteFood] {
        store.favorites.filter {
            $0.name.localizedCaseInsensitiveContains(query) ||
            ($0.brand?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Saved/favorite results
            if !favoriteResults.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Saved")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal)

                    VStack(spacing: 2) {
                        ForEach(favoriteResults) { fav in
                            let entry = FoodEntry(
                                name: fav.name, brand: fav.brand,
                                calories: fav.calories, protein: fav.protein,
                                carbs: fav.carbs, fat: fav.fat,
                                servingSize: fav.servingSize,
                                servingAmount: fav.servingAmount,
                                servingUnit: fav.servingUnit,
                                meal: .snacks,
                                saturatedFat: fav.saturatedFat,
                                fiber: fav.fiber, sugar: fav.sugar,
                                sodium: fav.sodium, cholesterol: fav.cholesterol,
                                isCustom: true
                            )
                            SearchFoodRow(entry: entry)
                        }
                    }
                    .padding(.horizontal)
                }
            }

            // Database results
            if !results.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("All Foods")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal)

                    VStack(spacing: 2) {
                        ForEach(results) { entry in
                            SearchFoodRow(entry: entry)
                        }
                    }
                    .padding(.horizontal)
                }
            }

            if results.isEmpty && favoriteResults.isEmpty {
                VStack(spacing: 12) {
                    Text("No results found")
                        .foregroundStyle(Theme.textSecondary)
                    NavigationLink {
                        AddCustomFoodView()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(.white)
                            Text("Add \"\(query)\" as custom food")
                                .foregroundStyle(.white)
                        }
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.1), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
            }
        }
        .padding(.top, 12)
    }
}

// MARK: - Search Food Row (compact, with brand + weight inline)

private struct SearchFoodRow: View {
    let entry: FoodEntry
    @State private var showingQuickLog = false

    var body: some View {
        HStack(spacing: 12) {
            // Tap the text to navigate to detail
            NavigationLink(value: entry) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.name)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    // Macro line: cal P F C • brand • weight
                    HStack(spacing: 4) {
                        Text("\(Int(entry.calories))")
                            .fontWeight(.semibold)
                        Text("\(Int(entry.protein))P")
                        Text("\(Int(entry.fat))F")
                        Text("\(Int(entry.carbs))C")

                        if let brand = entry.brand, !brand.isEmpty {
                            Text("•")
                            Text(brand)
                        }

                        Text("•")
                        Text(entry.servingSize)
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)
                }
            }
            .buttonStyle(.plain)

            Spacer()

            // Plus button — opens quantity sheet
            Button {
                showingQuickLog = true
            } label: {
                Image(systemName: "plus.circle")
                    .font(.system(size: 22))
                    .foregroundStyle(.white.opacity(0.6))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.5)
        )
        .sheet(isPresented: $showingQuickLog) {
            QuickLogSheet(entry: entry)
                .presentationDetents([.medium])
        }
    }
}

// MARK: - Add Food to Time Slot Sheet

private struct AddFoodToSlotSheet: View {
    @EnvironmentObject var store: NutritionStore
    @Environment(\.dismiss) private var dismiss
    let hour: Int
    let timeLabel: String
    @State private var searchText = ""

    private var mealForHour: MealType {
        switch hour {
        case 6...10: return .breakfast
        case 11...14: return .lunch
        case 15...17: return .snacks
        case 24...5: return .snacks
        default: return .dinner
        }
    }

    private var filteredFoods: [FoodEntry] {
        guard !searchText.isEmpty else { return foodDatabase }
        return foodDatabase.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            ($0.brand?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    private var filteredFavorites: [FavoriteFood] {
        if searchText.isEmpty { return store.favorites }
        return store.favorites.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            ($0.brand?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    // Header
                    HStack(spacing: 12) {
                        Text(timeLabel)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.12), in: Capsule())

                        Text("\(Int(store.today.totalCalories)) / \(Int(store.goal.calories))")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.textSecondary)

                        Spacer()
                    }
                    .padding(.horizontal)

                    // Search
                    CapsuleSearchBar(text: $searchText, placeholder: "Search for a food")

                    // Saved foods
                    if !filteredFavorites.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Saved")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textSecondary)
                                .padding(.horizontal)

                            VStack(spacing: 6) {
                                ForEach(filteredFavorites) { fav in
                                    let entry = FoodEntry(
                                        name: fav.name, brand: fav.brand,
                                        calories: fav.calories, protein: fav.protein,
                                        carbs: fav.carbs, fat: fav.fat,
                                        servingSize: fav.servingSize,
                                        servingAmount: fav.servingAmount,
                                        servingUnit: fav.servingUnit,
                                        meal: mealForHour,
                                        saturatedFat: fav.saturatedFat,
                                        fiber: fav.fiber, sugar: fav.sugar,
                                        sodium: fav.sodium, cholesterol: fav.cholesterol,
                                        isCustom: true
                                    )
                                    SlotFoodRow(
                                        entry: entry,
                                        mealOverride: mealForHour,
                                        onDismissParent: { dismiss() }
                                    )
                                }
                            }
                            .padding(.horizontal)
                        }
                    }

                    // All foods
                    VStack(alignment: .leading, spacing: 8) {
                        Text("All Foods")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.horizontal)

                        VStack(spacing: 6) {
                            ForEach(filteredFoods) { entry in
                                SlotFoodRow(
                                    entry: entry,
                                    mealOverride: mealForHour,
                                    onDismissParent: { dismiss() }
                                )
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.bottom, 40)
            }
            .background(Theme.background)
            .navigationTitle("Add Food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(.white)
                    }
                }
            }
        }
    }
}

private struct SlotFoodRow: View {
    let entry: FoodEntry
    let mealOverride: MealType
    let onDismissParent: () -> Void
    @State private var showingQuickLog = false

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(entry.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Text("\(Int(entry.calories))")
                        .fontWeight(.semibold)
                    Text("\(Int(entry.protein))P")
                    Text("\(Int(entry.fat))F")
                    Text("\(Int(entry.carbs))C")
                    if let brand = entry.brand, !brand.isEmpty {
                        Text("•")
                        Text(brand)
                    }
                    Text("•")
                    Text(entry.servingSize)
                }
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Button {
                showingQuickLog = true
            } label: {
                Image(systemName: "plus.circle")
                    .font(.system(size: 24))
                    .foregroundStyle(.white.opacity(0.6))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.5)
        )
        .sheet(isPresented: $showingQuickLog) {
            QuickLogSheet(entry: entry, defaultMeal: mealOverride, onLogged: onDismissParent)
                .presentationDetents([.medium])
        }
    }
}

// MARK: - Quick Log Sheet (quantity picker)

private struct QuickLogSheet: View {
    @EnvironmentObject var store: NutritionStore
    @Environment(\.dismiss) private var dismiss
    let entry: FoodEntry
    var defaultMeal: MealType? = nil
    var onLogged: (() -> Void)? = nil

    @State private var amountString: String = ""
    @State private var selectedMeal: MealType = .breakfast

    init(entry: FoodEntry, defaultMeal: MealType? = nil, onLogged: (() -> Void)? = nil) {
        self.entry = entry
        self.defaultMeal = defaultMeal
        self.onLogged = onLogged
        let baseAmount = entry.servingAmount ?? 100
        _amountString = State(initialValue: String(format: "%g", baseAmount))
        _selectedMeal = State(initialValue: defaultMeal ?? entry.meal)
    }

    private var ratio: Double {
        let typedAmount = Double(amountString) ?? 0
        let baseAmount = entry.servingAmount ?? 100
        return baseAmount > 0 ? (typedAmount / baseAmount) : 0
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Food name
                VStack(spacing: 2) {
                    Text(entry.name)
                        .font(.headline)
                        .foregroundStyle(.white)
                    if let brand = entry.brand, !brand.isEmpty {
                        Text(brand)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .padding(.top, 8)

                // Amount input
                HStack(spacing: 8) {
                    TextField("Amount", text: $amountString)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 120)

                    Text(entry.servingUnit ?? "g")
                        .font(.title2)
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                )
                .padding(.horizontal, 40)

                // Resulting macros
                HStack(spacing: 16) {
                    QuickMacro(label: "Cal", value: "\(Int(entry.calories * ratio))", color: .purple)
                    QuickMacro(label: "Protein", value: "\(String(format: "%.1f", entry.protein * ratio))g", color: Color(red: 0.57, green: 0.91, blue: 0.16))
                    QuickMacro(label: "Carbs", value: "\(String(format: "%.1f", entry.carbs * ratio))g", color: .teal)
                    QuickMacro(label: "Fat", value: "\(String(format: "%.1f", entry.fat * ratio))g", color: .orange)
                }
                .padding(.horizontal)

                // Meal picker
                Picker("Meal", selection: $selectedMeal) {
                    ForEach(MealType.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                Spacer()

                // Log button
                Button {
                    logFood()
                } label: {
                    Text("Log It")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.purple, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .padding(.horizontal)
                .padding(.bottom, 16)
            }
            .background(Theme.background)
            .navigationTitle("Add to Log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func logFood() {
        let typedAmount = Double(amountString) ?? 0
        let generatedServingSize = "\(typedAmount == floor(typedAmount) ? String(Int(typedAmount)) : String(typedAmount)) \(entry.servingUnit ?? "g")"

        let newEntry = FoodEntry(
            name: entry.name,
            brand: entry.brand,
            calories: entry.calories * ratio,
            protein: entry.protein * ratio,
            carbs: entry.carbs * ratio,
            fat: entry.fat * ratio,
            servingSize: generatedServingSize,
            servingAmount: typedAmount,
            servingUnit: entry.servingUnit,
            meal: selectedMeal,
            saturatedFat: entry.saturatedFat * ratio,
            fiber: entry.fiber * ratio,
            sugar: entry.sugar * ratio,
            sodium: entry.sodium * ratio,
            cholesterol: entry.cholesterol * ratio,
            isCustom: entry.isCustom
        )

        Task {
            await store.addEntry(newEntry)
            dismiss()
            onLogged?()
        }
    }
}

private struct QuickMacro: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Theme.textSecondary)
            Circle().fill(color).frame(width: 5, height: 5)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Edit Favorite Name Sheet

private struct EditFavoriteNameSheet: View {
    @EnvironmentObject var store: NutritionStore
    @Environment(\.dismiss) private var dismiss
    let favorite: FavoriteFood
    @State private var newName: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Food Name") {
                    TextField("Name", text: $newName)
                }
                .listRowBackground(Theme.card)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Edit Name")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { newName = favorite.name }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        // Remove old, add new with updated name
                        store.removeFavorite(favorite)
                        var updated = favorite
                        updated.name = trimmed
                        let entry = FoodEntry(
                            name: updated.name, brand: updated.brand,
                            calories: updated.calories, protein: updated.protein,
                            carbs: updated.carbs, fat: updated.fat,
                            servingSize: updated.servingSize, meal: .snacks,
                            saturatedFat: updated.saturatedFat, fiber: updated.fiber,
                            sugar: updated.sugar, sodium: updated.sodium,
                            cholesterol: updated.cholesterol, isCustom: true
                        )
                        store.addFavorite(entry)
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
}

#Preview {
    LogView().environmentObject(NutritionStore())
}
