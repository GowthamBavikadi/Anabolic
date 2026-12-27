import SwiftUI

// MARK: - Optimized Food Log View (Minimal-Click Meal Layout + Untouched Add Food Sheet + One-Time Logger)

struct SheetSlot: Identifiable {
    let hour: Int
    var id: Int { hour }
}

struct LogView: View {
    @EnvironmentObject var store: NutritionStore
    @Binding var pendingMealToAdd: MealType?
    @State private var query = ""
    @State private var activeSheetSlot: SheetSlot? = nil
    @State private var editingFood: FoodEntry? = nil

    init(pendingMealToAdd: Binding<MealType?> = .constant(nil)) {
        _pendingMealToAdd = pendingMealToAdd
    }

    private var allSavedFoods: [FoodEntry] {
        var items = store.favorites.map { fav in
            FoodEntry(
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
                equivalentGrams: fav.equivalentGrams,
                isCustom: true
            )
        }

        let dbItems = foodDatabase.filter { !store.hiddenFoodNames.contains($0.name) }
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
            let i1 = store.recentFoodNames.firstIndex(of: $0.name) ?? Int.max
            let i2 = store.recentFoodNames.firstIndex(of: $1.name) ?? Int.max
            if i1 == i2 { return $0.name < $1.name }
            return i1 < i2
        }
    }

    private func timeLabel(for hour: Int) -> String {
        let h = hour % 12 == 0 ? 12 : hour % 12
        let suffix = hour < 12 ? "AM" : "PM"
        return "\(h) \(suffix)"
    }

    private func entriesForMeal(_ meal: MealType) -> [FoodEntry] {
        store.today.entries.filter { $0.meal == meal }
    }

    private func currentMealType() -> MealType {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 6...10: return .breakfast
        case 11...14: return .lunch
        case 15...17: return .snacks
        case 0...5, 24: return .snacks
        default: return .dinner
        }
    }

    private func deleteSavedFood(_ foodItem: FoodEntry) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            if let fav = store.favorites.first(where: { $0.name == foodItem.name }) {
                store.removeFavorite(fav)
            }
            store.hideFood(name: foodItem.name)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {

                    // MARK: - Header
                    HStack(alignment: .center, spacing: 10) {
                        Text("TODAY")
                            .font(.system(size: 28, weight: .black, design: .default))
                            .foregroundStyle(Theme.textPrimary)
                            .tracking(1)

                        Spacer()

                        // One-Time Food Logger (Distinct Layout, Default 100g, Simultaneous Macro Scaling)
                        NavigationLink {
                            OneTimeFoodLogView()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "bolt.fill")
                                    .font(.system(size: 11, weight: .bold))
                                Text("One-Time")
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(Theme.textPrimary.opacity(0.90))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Theme.controlFill, in: Capsule())
                            .overlay(Capsule().strokeBorder(Theme.borderStrong, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        // Strictly untouched Custom Food '+' Page
                        NavigationLink {
                            AddCustomFoodView()
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                                .frame(width: 36, height: 36)
                                .background(Theme.controlFill, in: Circle())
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
                        .padding(.top, 14)

                    // MARK: - Content
                    if !query.isEmpty {
                        SearchResultsView(query: query, store: store)
                    } else {
                        // MARK: - Optimized Compact Meal Cards (Replaces Heavy 18-Row 6AM-11PM List)
                        VStack(spacing: 8) {
                            ForEach(MealType.allCases) { meal in
                                CompactMealLogCard(
                                    meal: meal,
                                    entries: entriesForMeal(meal),
                                    onAdd: {
                                        activeSheetSlot = SheetSlot(hour: meal.defaultHour)
                                    },
                                    onDeleteEntry: { entry in
                                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                            store.deleteEntry(entry)
                                        }
                                    }
                                )
                                .id(meal)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 14)

                        // MARK: - All Saved Foods Section (Long-Press to Delete in Native Apple Way)
                        let savedFoodsList = allSavedFoods
                        if !savedFoodsList.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("Saved Foods")
                                        .font(.title3.weight(.bold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Spacer()
                                }
                                .padding(.horizontal)
                                .padding(.top, 20)

                                VStack(spacing: 8) {
                                    ForEach(savedFoodsList) { foodItem in
                                        HStack(spacing: 12) {
                                            NavigationLink(value: foodItem) {
                                                HStack {
                                                    VStack(alignment: .leading, spacing: 2) {
                                                        Text(foodItem.name)
                                                            .font(.subheadline.weight(.medium))
                                                            .foregroundStyle(Theme.textPrimary)
                                                            .lineLimit(1)
                                                        HStack(spacing: 4) {
                                                            if let brand = foodItem.brand, !brand.isEmpty {
                                                                Text(brand)
                                                                    .font(.caption)
                                                                    .foregroundStyle(Theme.textSecondary)
                                                            }
                                                            Text(foodItem.servingSize)
                                                                .font(.caption)
                                                                .foregroundStyle(Theme.textTertiary)
                                                        }
                                                    }
                                                    Spacer()
                                                    Text("\(Int(foodItem.calories)) cal")
                                                        .font(.caption.weight(.medium))
                                                        .foregroundStyle(Theme.textSecondary)
                                                }
                                                .contentShape(Rectangle())
                                            }
                                            .buttonStyle(.plain)

                                            // Edit button
                                            Button {
                                                editingFood = foodItem
                                            } label: {
                                                Image(systemName: "pencil")
                                                    .font(.system(size: 13))
                                                    .foregroundStyle(Theme.textTertiary)
                                            }
                                            .buttonStyle(.plain)

                                            // 1-Tap Quick Add
                                            Button {
                                                Task {
                                                    var entryToLog = foodItem
                                                    entryToLog.meal = currentMealType()
                                                    entryToLog.loggedHour = Calendar.current.component(.hour, from: Date())
                                                    await store.addEntry(entryToLog)
                                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                                }
                                            } label: {
                                                Image(systemName: "plus.circle.fill")
                                                    .font(.system(size: 22))
                                                    .foregroundStyle(Theme.textPrimary)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 12)
                                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .strokeBorder(Theme.border, lineWidth: 1)
                                        )
                                        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .contextMenu {
                                            Button {
                                                editingFood = foodItem
                                            } label: {
                                                Label("Edit Food", systemImage: "pencil")
                                            }
                                            Button(role: .destructive) {
                                                deleteSavedFood(foodItem)
                                            } label: {
                                                Label("Delete Food", systemImage: "trash")
                                            }
                                        }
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
            .onAppear {
                handlePendingMealIfNeeded(proxy: proxy)
            }
            .onChange(of: pendingMealToAdd) { _, _ in
                handlePendingMealIfNeeded(proxy: proxy)
            }
            }
            .navigationBarHidden(true)
            .navigationDestination(for: FoodEntry.self) { entry in
                FoodDetailView(entry: entry)
            }
            .sheet(item: $activeSheetSlot) { slot in
                AddFoodToSlotSheet(
                    hour: slot.hour,
                    timeLabel: timeLabel(for: slot.hour)
                )
                .presentationDetents([.large])
            }
            .sheet(item: $editingFood) { food in
                EditFoodSheet(food: food)
            }
        }
    }

    private func handlePendingMealIfNeeded(proxy: ScrollViewProxy) {
        guard let meal = pendingMealToAdd else { return }
        pendingMealToAdd = nil
        query = ""
        store.activeLogMeal = meal
        store.activeLogHour = meal.defaultHour
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                proxy.scrollTo(meal, anchor: .top)
            }
            activeSheetSlot = SheetSlot(hour: meal.defaultHour)
        }
    }
}

// MARK: - One-Time Food Log View (Distinct Layout • Default 100g • Simultaneous Macro Scaling)

struct OneTimeFoodLogView: View {
    @EnvironmentObject var store: NutritionStore
    @Environment(\.dismiss) private var dismiss

    @State private var foodName: String = ""
    @State private var brand: String = ""
    @State private var selectedMeal: MealType = .dinner
    @State private var selectedUnit: String = "g"
    @State private var didInitialize: Bool = false

    // Default logging amount is 100
    @State private var amountString: String = "100"

    // Displayed macro strings that update simultaneously whenever amountString changes
    @State private var caloriesString: String = ""
    @State private var proteinString: String = ""
    @State private var carbsString: String = ""
    @State private var fatString: String = ""

    // Underlying per-100-unit base values so changing amount scales all macros in real time
    @State private var basePer100Calories: Double = 0
    @State private var basePer100Protein: Double = 0
    @State private var basePer100Carbs: Double = 0
    @State private var basePer100Fat: Double = 0
    @State private var isProgrammaticMacroUpdate: Bool = false

    private let units = ["g", "ml", "slice", "piece", "serving"]
    private let quickAmounts: [Double] = [50, 100, 150, 200, 300]

    private var currentAmount: Double {
        max(Double(amountString) ?? 100, 0)
    }

    private var ratioFrom100: Double {
        currentAmount / 100.0
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {

                // MARK: - 1. Food Name & Meal Card
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Label("ONE-TIME QUICK ENTRY", systemImage: "bolt.fill")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(Theme.textSecondary)
                            .tracking(1.2)
                        Spacer()
                        Text("Not saved to catalog")
                            .font(.caption2)
                            .foregroundStyle(Theme.textTertiary)
                    }

                    TextField("Food Name (e.g. Pizza, Burger)", text: $foodName)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(Theme.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    HStack {
                        Text("Meal")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.textSecondary)
                        Spacer()
                        Picker("Meal", selection: $selectedMeal) {
                            ForEach(MealType.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 260)
                    }
                }
                .padding(16)
                .healthCard(radius: 20)
                .padding(.horizontal)

                // MARK: - 2. Logging Amount Card (Default 100g — Scales All Macros Simultaneously)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("LOGGING AMOUNT (DEFAULT 100)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(Theme.textSecondary)
                            .tracking(1.2)
                        Spacer()
                        Menu {
                            ForEach(units, id: \.self) { u in
                                Button(u) { selectedUnit = u }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text("Unit: \(selectedUnit)")
                                    .font(.caption.weight(.semibold))
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 10, weight: .semibold))
                            }
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Theme.cardAlt, in: Capsule())
                        }
                    }

                    HStack(spacing: 12) {
                        Button {
                            stepAmount(by: -25)
                        } label: {
                            Image(systemName: "minus")
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                                .frame(width: 42, height: 42)
                                .background(Theme.cardAlt, in: Circle())
                        }
                        .buttonStyle(.plain)

                        HStack(spacing: 6) {
                            TextField("100", text: $amountString)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.textPrimary)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: 120)
                                .onChange(of: amountString) { _, newValue in
                                    recalculateDisplayedMacros(forAmountString: newValue)
                                }

                            Text(selectedUnit)
                                .font(.headline)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(Theme.cardAlt, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                        Button {
                            stepAmount(by: 25)
                        } label: {
                            Image(systemName: "plus")
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                                .frame(width: 42, height: 42)
                                .background(Theme.cardAlt, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    // 1-Tap Quick Amount Presets (50, 100, 150, 200, 300)
                    HStack(spacing: 8) {
                        ForEach(quickAmounts, id: \.self) { preset in
                            let isSelected = abs(currentAmount - preset) < 0.01
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                amountString = "\(Int(preset))"
                            } label: {
                                Text("\(Int(preset))\(selectedUnit)")
                                    .font(.system(size: 12, weight: isSelected ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(isSelected ? Theme.invertedText : Theme.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 7)
                                    .background(
                                        isSelected ? Theme.invertedFill : Theme.cardAlt,
                                        in: Capsule()
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(16)
                .healthCard(radius: 20)
                .padding(.horizontal)

                // MARK: - 3. Live-Scaling Macros Bento Grid (2x2)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("NUTRITION FOR \(formatNumber(currentAmount)) \(selectedUnit.uppercased())")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(Theme.textSecondary)
                            .tracking(1.2)
                        Spacer()
                        Text("Auto-scales with amount")
                            .font(.caption2)
                            .foregroundStyle(Theme.textTertiary)
                    }
                    .padding(.horizontal, 4)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        OneTimeMacroInputTile(
                            title: "Calories",
                            unit: "kcal",
                            dotColor: HealthRingColors.calories,
                            text: $caloriesString,
                            onUserEdited: { newVal in
                                let factor = max(ratioFrom100, 0.01)
                                basePer100Calories = (Double(newVal) ?? 0) / factor
                            }
                        )

                        OneTimeMacroInputTile(
                            title: "Protein",
                            unit: "g",
                            dotColor: HealthRingColors.protein,
                            text: $proteinString,
                            onUserEdited: { newVal in
                                let factor = max(ratioFrom100, 0.01)
                                basePer100Protein = (Double(newVal) ?? 0) / factor
                            }
                        )

                        OneTimeMacroInputTile(
                            title: "Carbs",
                            unit: "g",
                            dotColor: HealthRingColors.carbs,
                            text: $carbsString,
                            onUserEdited: { newVal in
                                let factor = max(ratioFrom100, 0.01)
                                basePer100Carbs = (Double(newVal) ?? 0) / factor
                            }
                        )

                        OneTimeMacroInputTile(
                            title: "Fat",
                            unit: "g",
                            dotColor: HealthRingColors.fat,
                            text: $fatString,
                            onUserEdited: { newVal in
                                let factor = max(ratioFrom100, 0.01)
                                basePer100Fat = (Double(newVal) ?? 0) / factor
                            }
                        )
                    }
                }
                .padding(.horizontal)

                // MARK: - 4. Log Action Button (Native Apple Dark-Mode Button)
                Button {
                    logOneTimeFood()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(Theme.textPrimary)
                        Text("Log to \(selectedMeal.rawValue)")
                            .foregroundStyle(Theme.textPrimary)
                    }
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(
                        Theme.pill,
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Theme.borderStrong, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
                .padding(.top, 4)
            }
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
        .scrollDismissesKeyboard(.immediately)
        .background(
            AmbientCanvasBackground(
                primaryColor: Color(white: 0.24),
                secondaryColor: Color(white: 0.14),
                intensity: 0.12
            )
        )
        .navigationTitle("One-Time Food")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !didInitialize else { return }
            didInitialize = true
            let hour = Calendar.current.component(.hour, from: Date())
            selectedMeal = MealType.forHour(hour)
            amountString = "100"
        }
    }

    private func stepAmount(by delta: Double) {
        let cur = Double(amountString) ?? 100
        let next = max(5, cur + delta)
        amountString = formatNumber(next)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func recalculateDisplayedMacros(forAmountString newAmountStr: String) {
        guard let amt = Double(newAmountStr), amt >= 0 else { return }
        let factor = amt / 100.0
        isProgrammaticMacroUpdate = true
        if basePer100Calories > 0 {
            caloriesString = formatNumber(basePer100Calories * factor)
        }
        if basePer100Protein > 0 {
            proteinString = formatNumber(basePer100Protein * factor)
        }
        if basePer100Carbs > 0 {
            carbsString = formatNumber(basePer100Carbs * factor)
        }
        if basePer100Fat > 0 {
            fatString = formatNumber(basePer100Fat * factor)
        }
        DispatchQueue.main.async {
            isProgrammaticMacroUpdate = false
        }
    }

    private func formatNumber(_ val: Double) -> String {
        let rounded = (val * 10).rounded() / 10
        if rounded == floor(rounded) {
            return "\(Int(rounded))"
        }
        return String(format: "%.1f", rounded)
    }

    private func logOneTimeFood() {
        let trimmedName = foodName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmedName.isEmpty ? "Quick Food" : trimmedName
        let trimmedBrand = brand.trimmingCharacters(in: .whitespacesAndNewlines)
        let amt = Double(amountString) ?? 100
        let servingText = "\(formatNumber(amt)) \(selectedUnit)"

        let newEntry = FoodEntry(
            name: finalName,
            brand: trimmedBrand.isEmpty ? nil : trimmedBrand,
            calories: Double(caloriesString) ?? (basePer100Calories * ratioFrom100),
            protein: Double(proteinString) ?? (basePer100Protein * ratioFrom100),
            carbs: Double(carbsString) ?? (basePer100Carbs * ratioFrom100),
            fat: Double(fatString) ?? (basePer100Fat * ratioFrom100),
            servingSize: servingText,
            servingAmount: amt,
            servingUnit: selectedUnit,
            meal: selectedMeal,
            loggedHour: Calendar.current.component(.hour, from: Date()),
            isCustom: false
        )

        Task {
            await store.addOneTimeEntry(newEntry)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            dismiss()
        }
    }
}

private struct OneTimeMacroInputTile: View {
    let title: String
    let unit: String
    let dotColor: Color
    @Binding var text: String
    var onUserEdited: (String) -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(dotColor)
                    .frame(width: 7, height: 7)
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text(unit)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.textTertiary)
            }

            TextField("0", text: $text)
                .keyboardType(.decimalPad)
                .focused($isFocused)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
                .onChange(of: text) { _, newValue in
                    if isFocused {
                        onUserEdited(newValue)
                    }
                }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isFocused ? Theme.textPrimary.opacity(0.28) : Theme.border, lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            isFocused = true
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
                    .foregroundStyle(Theme.textPrimary.opacity(0.8))
        }
    }
}

// MARK: - Compact Meal Log Card (Clean, Fast Replacement for 18-Row Hourly List)

private struct CompactMealLogCard: View {
    let meal: MealType
    let entries: [FoodEntry]
    let onAdd: () -> Void
    let onDeleteEntry: (FoodEntry) -> Void

    @State private var isExpanded = true

    private var totalCalories: Double {
        entries.reduce(0) { $0 + $1.calories }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: meal.icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary.opacity(0.85))
                    .frame(width: 28, height: 28)
                    .background(Theme.controlFillSubtle, in: Circle())

                Text(meal.rawValue)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)

                if !entries.isEmpty {
                    Text("\(Int(totalCalories)) cal")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }

                Spacer()

                // Plus button — opens the strictly untouched AddFoodToSlotSheet
                Button(action: onAdd) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.textPrimary.opacity(0.75))
                        .frame(width: 26, height: 26)
                        .background(Theme.controlFill, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                if !entries.isEmpty {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                        isExpanded.toggle()
                    }
                } else {
                    onAdd()
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)

            if !entries.isEmpty && isExpanded {
                Divider()
                    .overlay(Theme.border)
                    .padding(.leading, 52)

                VStack(spacing: 0) {
                    ForEach(entries) { entry in
                        HStack(spacing: 8) {
                            NavigationLink(value: entry) {
                                HStack(spacing: 8) {
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(entry.name)
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(Theme.textPrimary)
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
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                onDeleteEntry(entry)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Theme.textTertiary)
                                    .frame(width: 22, height: 22)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.leading, 52)
                        .padding(.trailing, 14)
                        .padding(.vertical, 8)
                        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .contextMenu {
                            Button(role: .destructive) {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                onDeleteEntry(entry)
                            } label: {
                                Label("Delete Entry", systemImage: "trash")
                            }
                        }
                    }
                }
                .padding(.bottom, 6)
            }
        }
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
    }
}

// MARK: - Search Results View

private struct SearchResultsView: View {
    let query: String
    @ObservedObject var store: NutritionStore

    private var results: [FoodEntry] {
        let base = foodDatabase.filter { $0.matches(query: query) }
        let visible = base.filter { !store.hiddenFoodNames.contains($0.name) }
        return visible.sorted {
            let i1 = store.recentFoodNames.firstIndex(of: $0.name) ?? Int.max
            let i2 = store.recentFoodNames.firstIndex(of: $1.name) ?? Int.max
            if i1 == i2 { return $0.name < $1.name }
            return i1 < i2
        }
    }

    private var favoriteResults: [FavoriteFood] {
        let base = store.favorites.filter { $0.matches(query: query) }
        return base.sorted {
            let i1 = store.recentFoodNames.firstIndex(of: $0.name) ?? Int.max
            let i2 = store.recentFoodNames.firstIndex(of: $1.name) ?? Int.max
            if i1 == i2 { return $0.name < $1.name }
            return i1 < i2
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
                                equivalentGrams: fav.equivalentGrams,
                                isCustom: true
                            )
                            SearchFoodRow(entry: entry)
                                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .contextMenu {
                                    Button(role: .destructive) {
                                        store.removeFavorite(fav)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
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
                                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .contextMenu {
                                    Button(role: .destructive) {
                                        store.hideFood(name: entry.name)
                                    } label: {
                                        Label("Delete Food", systemImage: "trash")
                                    }
                                }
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
                                .foregroundStyle(Theme.textPrimary)
                            Text("Add \"\(query)\" as custom food")
                                .foregroundStyle(Theme.textPrimary)
                        }
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Theme.controlFill, in: Capsule())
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
                        .foregroundStyle(Theme.textPrimary)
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
                    .foregroundStyle(Theme.textPrimary.opacity(0.6))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 0.5)
        )
        .sheet(isPresented: $showingQuickLog) {
            QuickLogSheet(entry: entry)
                .presentationDetents([.medium])
        }
    }
}

// MARK: - Add Food to Time Slot Sheet (Strictly Untouched From Original)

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
        case 0...5, 24: return .snacks
        default: return .dinner
        }
    }

    private var filteredFoods: [FoodEntry] {
        let base = searchText.isEmpty ? foodDatabase : foodDatabase.filter { $0.matches(query: searchText) }
        let visible = base.filter { !store.hiddenFoodNames.contains($0.name) }
        return visible.sorted {
            let i1 = store.recentFoodNames.firstIndex(of: $0.name) ?? Int.max
            let i2 = store.recentFoodNames.firstIndex(of: $1.name) ?? Int.max
            if i1 == i2 { return $0.name < $1.name }
            return i1 < i2
        }
    }

    private var filteredFavorites: [FavoriteFood] {
        let base = searchText.isEmpty ? store.favorites : store.favorites.filter { $0.matches(query: searchText) }
        return base.sorted {
            let i1 = store.recentFoodNames.firstIndex(of: $0.name) ?? Int.max
            let i2 = store.recentFoodNames.firstIndex(of: $1.name) ?? Int.max
            if i1 == i2 { return $0.name < $1.name }
            return i1 < i2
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
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Theme.controlFill, in: Capsule())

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
                                        equivalentGrams: fav.equivalentGrams,
                                        isCustom: true
                                    )
                                    SlotFoodRow(
                                        entry: entry,
                                        mealOverride: mealForHour,
                                        slotHour: hour
                                    )
                                    .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            store.removeFavorite(fav)
                                        } label: {
                                            Label("Delete Saved Food", systemImage: "trash")
                                        }
                                    }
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
                                    slotHour: hour
                                )
                                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .contextMenu {
                                    Button(role: .destructive) {
                                        store.hideFood(name: entry.name)
                                    } label: {
                                        Label("Delete Food", systemImage: "trash")
                                    }
                                }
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
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
            }
        }
    }
}

private struct SlotFoodRow: View {
    let entry: FoodEntry
    let mealOverride: MealType
    var slotHour: Int? = nil
    @State private var showingQuickLog = false

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(entry.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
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
                    .foregroundStyle(Theme.textPrimary.opacity(0.6))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 0.5)
        )
        .sheet(isPresented: $showingQuickLog) {
            QuickLogSheet(entry: entry, defaultMeal: mealOverride, defaultHour: slotHour)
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
    var defaultHour: Int? = nil
    var onLogged: (() -> Void)? = nil

    @State private var amountString: String = ""
    @State private var selectedMeal: MealType = .breakfast
    @State private var loggedHour: Int? = nil
    @State private var selectedUnit: String = ""

    init(entry: FoodEntry, defaultMeal: MealType? = nil, defaultHour: Int? = nil, onLogged: (() -> Void)? = nil) {
        self.entry = entry
        self.defaultMeal = defaultMeal
        self.defaultHour = defaultHour
        self.onLogged = onLogged
        let baseAmount = entry.servingAmount ?? 100
        _amountString = State(initialValue: String(format: "%g", baseAmount))

        let currentHour = Calendar.current.component(.hour, from: Date())
        let currentMeal: MealType
        switch currentHour {
        case 6...10: currentMeal = .breakfast
        case 11...14: currentMeal = .lunch
        case 15...17: currentMeal = .snacks
        case 0...5, 24: currentMeal = .snacks
        default: currentMeal = .dinner
        }

        _selectedMeal = State(initialValue: defaultMeal ?? currentMeal)
        _loggedHour = State(initialValue: defaultHour ?? entry.loggedHour ?? currentHour)
        _selectedUnit = State(initialValue: entry.servingUnit ?? "g")
    }

    private var ratio: Double {
        let typedAmount = Double(amountString) ?? 0
        let baseAmount = entry.servingAmount ?? 100

        if selectedUnit == "g" && selectedUnit != entry.servingUnit, let eqGrams = entry.equivalentGrams, eqGrams > 0 {
            let units = typedAmount / eqGrams
            return baseAmount > 0 ? (units / baseAmount) : 0
        } else {
            return baseAmount > 0 ? (typedAmount / baseAmount) : 0
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Food name
                VStack(spacing: 2) {
                    Text(entry.name)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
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
                        .foregroundStyle(Theme.textPrimary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 120)

                    if let eqGrams = entry.equivalentGrams, eqGrams > 0, let baseUnit = entry.servingUnit {
                        Menu {
                            Button(baseUnit) { selectedUnit = baseUnit }
                            Button("g") { selectedUnit = "g" }
                        } label: {
                            HStack(spacing: 4) {
                                Text(selectedUnit)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 14))
                            }
                            .font(.title2)
                            .foregroundStyle(Theme.textSecondary)
                        }
                    } else {
                        Text(entry.servingUnit ?? "g")
                            .font(.title2)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Theme.borderStrong, lineWidth: 1)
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
        let generatedServingSize = "\(typedAmount == floor(typedAmount) ? String(Int(typedAmount)) : String(typedAmount)) \(selectedUnit)"

        let newEntry = FoodEntry(
            name: entry.name,
            brand: entry.brand,
            calories: entry.calories * ratio,
            protein: entry.protein * ratio,
            carbs: entry.carbs * ratio,
            fat: entry.fat * ratio,
            servingSize: generatedServingSize,
            servingAmount: typedAmount,
            servingUnit: selectedUnit,
            meal: selectedMeal,
            loggedHour: loggedHour,
            saturatedFat: entry.saturatedFat * ratio,
            fiber: entry.fiber * ratio,
            sugar: entry.sugar * ratio,
            sodium: entry.sodium * ratio,
            cholesterol: entry.cholesterol * ratio,
            isCustom: entry.isCustom
        )

        Task {
            await store.addEntry(newEntry)
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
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
                .foregroundStyle(Theme.textPrimary)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Theme.textSecondary)
            Circle().fill(color).frame(width: 5, height: 5)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Edit Food Sheet

private struct EditFoodSheet: View {
    @EnvironmentObject var store: NutritionStore
    @Environment(\.dismiss) private var dismiss
    let food: FoodEntry

    @State private var newName: String = ""
    @State private var caloriesString: String = ""
    @State private var proteinString: String = ""
    @State private var carbsString: String = ""
    @State private var fatString: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Food Details") {
                    HStack {
                        Text("Name")
                        Spacer()
                        TextField("Name", text: $newName)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("Calories")
                        Spacer()
                        TextField("0", text: $caloriesString)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("Protein (g)")
                        Spacer()
                        TextField("0", text: $proteinString)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("Carbs (g)")
                        Spacer()
                        TextField("0", text: $carbsString)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("Fat (g)")
                        Spacer()
                        TextField("0", text: $fatString)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                .listRowBackground(Theme.card)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Edit Food")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                newName = food.name
                caloriesString = String(format: "%g", food.calories)
                proteinString = String(format: "%g", food.protein)
                carbsString = String(format: "%g", food.carbs)
                fatString = String(format: "%g", food.fat)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }

                        let updatedCalories = Double(caloriesString) ?? food.calories
                        let updatedProtein = Double(proteinString) ?? food.protein
                        let updatedCarbs = Double(carbsString) ?? food.carbs
                        let updatedFat = Double(fatString) ?? food.fat

                        // If it's a favorite, remove the old one first
                        if let existingFav = store.favorites.first(where: { $0.name == food.name }) {
                            store.removeFavorite(existingFav)
                        }

                        var updated = food
                        updated.name = trimmed
                        updated.calories = updatedCalories
                        updated.protein = updatedProtein
                        updated.carbs = updatedCarbs
                        updated.fat = updatedFat

                        store.addFavorite(updated)
                        store.updateLoggedEntriesToday(matching: food.name, with: updated)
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
