import SwiftUI

struct FoodDetailView: View {
    @EnvironmentObject var store: NutritionStore
    @Environment(\.dismiss) private var dismiss
    let entry: FoodEntry

    @State private var showingCustomLog = false

    // Ring colors
    private let calColor = Color.purple
    private let proteinColor = Color(red: 0.57, green: 0.91, blue: 0.16) // green
    private let carbsColor = Color.teal

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {

                // MARK: - Title
                VStack(spacing: 4) {
                    Text(entry.name)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                    if let brand = entry.brand, !brand.isEmpty {
                        Text(brand)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Text(entry.servingSize)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textTertiary)
                }
                .padding(.top, 16)

                // MARK: - Concentric Rings
                ZStack {
                    // Outer ring — Calories (purple)
                    Circle()
                        .stroke(calColor.opacity(0.15), lineWidth: 14)
                    Circle()
                        .trim(from: 0, to: calorieProgress)
                        .stroke(calColor, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.6), value: calorieProgress)

                    // Middle ring — Protein (green)
                    Circle()
                        .stroke(proteinColor.opacity(0.15), lineWidth: 12)
                        .padding(20)
                    Circle()
                        .trim(from: 0, to: proteinProgress)
                        .stroke(proteinColor, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .padding(20)
                        .animation(.easeOut(duration: 0.6).delay(0.1), value: proteinProgress)

                    // Inner ring — Carbs (teal)
                    Circle()
                        .stroke(carbsColor.opacity(0.15), lineWidth: 10)
                        .padding(38)
                    Circle()
                        .trim(from: 0, to: carbsProgress)
                        .stroke(carbsColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .padding(38)
                        .animation(.easeOut(duration: 0.6).delay(0.2), value: carbsProgress)

                    // Center label
                    VStack(spacing: 2) {
                        Text("\(Int(entry.calories))")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("cal")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .frame(width: 170, height: 170)

                // MARK: - Ring Legend
                HStack(spacing: 24) {
                    RingLegend(color: calColor, label: "Calories", value: "\(Int(entry.calories))")
                    RingLegend(color: proteinColor, label: "Protein", value: "\(Int(entry.protein))g")
                    RingLegend(color: carbsColor, label: "Carbs", value: "\(Int(entry.carbs))g")
                }

                // MARK: - Macro Stats
                HStack(spacing: 28) {
                    MacroStat(label: "Carbs", value: entry.carbs, color: carbsColor)
                    MacroStat(label: "Fat", value: entry.fat, color: .orange)
                    MacroStat(label: "Protein", value: entry.protein, color: proteinColor)
                }

                // MARK: - Nutrient Details
                VStack(spacing: 0) {
                    NutrientRow(label: "Saturated Fat", value: entry.saturatedFat, unit: "g")
                    NutrientRow(label: "Fiber", value: entry.fiber, unit: "g")
                    NutrientRow(label: "Sugar", value: entry.sugar, unit: "g")
                    NutrientRow(label: "Sodium", value: entry.sodium, unit: "mg")
                    NutrientRow(label: "Cholesterol", value: entry.cholesterol, unit: "mg", isLast: true)
                }
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal)
            }
            .padding(.bottom, 32)
        }
        .background(Theme.background)
        .navigationTitle(entry.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    showingCustomLog = true
                } label: {
                    Image(systemName: "plus")
                        .foregroundStyle(.white)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    store.toggleFavorite(entry)
                } label: {
                    Image(systemName: store.isFavorite(entry.name) ? "star.fill" : "star")
                        .foregroundStyle(.white)
                }
            }
        }
        .sheet(isPresented: $showingCustomLog) {
            LogCustomAmountSheet(entry: entry, onLog: {
                dismiss()
            })
            .presentationDetents([.medium])
        }
    }

    // MARK: - Ring progress values (normalized to 0...1)

    /// Calories as fraction of daily goal
    private var calorieProgress: CGFloat {
        guard store.goal.calories > 0 else { return 0.5 }
        return min(CGFloat(entry.calories / store.goal.calories), 1.0)
    }

    /// Protein as fraction of daily goal
    private var proteinProgress: CGFloat {
        guard store.goal.protein > 0 else { return 0.5 }
        return min(CGFloat(entry.protein / store.goal.protein), 1.0)
    }

    /// Carbs as fraction of daily goal
    private var carbsProgress: CGFloat {
        guard store.goal.carbs > 0 else { return 0.5 }
        return min(CGFloat(entry.carbs / store.goal.carbs), 1.0)
    }
}

// MARK: - Ring Legend

private struct RingLegend: View {
    let color: Color
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                Text(label)
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
    }
}

// MARK: - Log Custom Amount Sheet

private struct LogCustomAmountSheet: View {
    @EnvironmentObject var store: NutritionStore
    @Environment(\.dismiss) private var dismiss
    let entry: FoodEntry
    var onLog: () -> Void

    @State private var amountString: String = ""
    @State private var selectedMeal: MealType = .breakfast

    init(entry: FoodEntry, onLog: @escaping () -> Void) {
        self.entry = entry
        self.onLog = onLog
        let baseAmount = entry.servingAmount ?? 100
        _amountString = State(initialValue: String(format: "%g", baseAmount))
        _selectedMeal = State(initialValue: entry.meal)
    }

    private var ratio: Double {
        let typedAmount = Double(amountString) ?? 0
        let baseAmount = entry.servingAmount ?? 100
        return baseAmount > 0 ? (typedAmount / baseAmount) : 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("How much are you having?") {
                    HStack {
                        TextField("Amount", text: $amountString)
                            .keyboardType(.decimalPad)
                            .font(.title3.weight(.semibold))
                        Text(entry.servingUnit ?? "g")
                            .foregroundStyle(Theme.textSecondary)
                            .font(.title3)
                    }
                }

                Section("Meal") {
                    Picker("Meal", selection: $selectedMeal) {
                        ForEach(MealType.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }

                Section("You'll be adding") {
                    HStack(spacing: 16) {
                        MiniMacro(label: "Cal", value: "\(Int(entry.calories * ratio))", color: .purple)
                        MiniMacro(label: "Protein", value: "\(String(format: "%.1f", entry.protein * ratio))g", color: .green)
                        MiniMacro(label: "Carbs", value: "\(String(format: "%.1f", entry.carbs * ratio))g", color: .teal)
                        MiniMacro(label: "Fat", value: "\(String(format: "%.1f", entry.fat * ratio))g", color: .orange)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Log Amount")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Log It") {
                        save()
                    }
                    .bold()
                }
            }
        }
    }

    private func save() {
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
            onLog()
        }
    }
}

private struct MiniMacro: View {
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

private struct MacroStat: View {
    let label: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text("\(Int(value))g").font(.headline).foregroundStyle(.white)
            Text(label).font(.caption).foregroundStyle(Theme.textSecondary)
            Circle().fill(color).frame(width: 6, height: 6)
        }
    }
}

private struct NutrientRow: View {
    let label: String
    let value: Double
    let unit: String
    var isLast: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(label).font(.subheadline).foregroundStyle(.white)
                Spacer()
                Text("\(value.formatted(.number.precision(.fractionLength(0...1))))\(unit)")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            if !isLast {
                Divider().overlay(Theme.border).padding(.leading, 16)
            }
        }
    }
}

#Preview {
    NavigationStack {
        FoodDetailView(entry: FoodEntry(name: "Milk", brand: "Vijaya", calories: 285, protein: 14.5, carbs: 23, fat: 15, servingSize: "500 ml", meal: .breakfast, saturatedFat: 9, fiber: 0, sugar: 12, sodium: 120, cholesterol: 24))
            .environmentObject(NutritionStore())
    }
    .preferredColorScheme(.dark)
}
