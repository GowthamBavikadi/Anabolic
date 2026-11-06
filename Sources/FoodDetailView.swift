import SwiftUI

struct FoodDetailView: View {
    @EnvironmentObject var store: NutritionStore
    @Environment(\.dismiss) private var dismiss
    let entry: FoodEntry

    // Inline interactive serving scrubber state
    @State private var amountString: String = "100"
    @State private var selectedUnit: String = "g"
    @State private var selectedMeal: MealType = .breakfast
    @State private var didInitialize: Bool = false

    private var isAlreadyLoggedToday: Bool {
        store.today.entries.contains(where: { $0.id == entry.id })
    }

    private var scaledEntry: FoodEntry {
        let typed = Double(amountString) ?? (entry.servingAmount ?? 100)
        var scaled = entry.scaled(to: max(0, typed), unitOverride: selectedUnit)
        scaled.meal = selectedMeal
        scaled.loggedHour = isAlreadyLoggedToday ? (entry.loggedHour ?? selectedMeal.defaultHour) : store.activeLogHour
        return scaled
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {

                // MARK: - Title
                VStack(spacing: 4) {
                    Text(entry.name)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                    if let brand = entry.brand, !brand.isEmpty {
                        Text(brand)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Text(scaledEntry.servingSize)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.top, 12)

                // MARK: - Concentric Apple Fitness Rings (Live-Animated With Serving Scrubber!)
                ZStack {
                    // Outer ring — Calories (Move Pink-Red)
                    Circle()
                        .stroke(HealthRingColors.calories.opacity(0.15), lineWidth: 14)
                    Circle()
                        .trim(from: 0, to: calorieProgress)
                        .stroke(
                            HealthRingColors.calories,
                            style: StrokeStyle(lineWidth: 14, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: calorieProgress)

                    // Middle ring — Protein (Exercise Green)
                    Circle()
                        .stroke(HealthRingColors.protein.opacity(0.15), lineWidth: 12)
                        .padding(20)
                    Circle()
                        .trim(from: 0, to: proteinProgress)
                        .stroke(
                            HealthRingColors.protein,
                            style: StrokeStyle(lineWidth: 12, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .padding(20)
                        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: proteinProgress)

                    // Inner ring — Carbs (Stand Cyan)
                    Circle()
                        .stroke(HealthRingColors.carbs.opacity(0.15), lineWidth: 10)
                        .padding(38)
                    Circle()
                        .trim(from: 0, to: carbsProgress)
                        .stroke(
                            HealthRingColors.carbs,
                            style: StrokeStyle(lineWidth: 10, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .padding(38)
                        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: carbsProgress)

                    // Center label
                    VStack(spacing: 2) {
                        Text("\(Int(scaledEntry.calories))")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("kcal")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .frame(width: 170, height: 170)

                // MARK: - Live Macro Breakdown Row
                HStack(spacing: 24) {
                    MacroStat(label: "Protein", value: scaledEntry.protein, color: HealthRingColors.protein)
                    MacroStat(label: "Carbs", value: scaledEntry.carbs, color: HealthRingColors.carbs)
                    MacroStat(label: "Fat", value: scaledEntry.fat, color: HealthRingColors.fat)
                }

                // MARK: - Inline Serving & Meal Logger Card (Updates Original Entry If Already Logged!)
                VStack(spacing: 14) {
                    HStack {
                        Text("SERVING AMOUNT")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(Theme.textSecondary)
                            .tracking(1.3)
                        Spacer()
                        Menu {
                            ForEach(MealType.allCases) { meal in
                                Button {
                                    selectedMeal = meal
                                } label: {
                                    Label(meal.rawValue, systemImage: meal.icon)
                                }
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Text(selectedMeal.rawValue)
                                    .font(.subheadline.weight(.semibold))
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 11, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .background(Theme.cardAlt, in: Capsule())
                            .overlay(Capsule().strokeBorder(Theme.borderStrong, lineWidth: 0.8))
                        }
                    }

                    HStack(spacing: 12) {
                        Button {
                            stepAmount(by: -stepSize)
                        } label: {
                            Image(systemName: "minus")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(Theme.cardAlt, in: Circle())
                        }
                        .buttonStyle(.plain)

                        HStack(spacing: 6) {
                            TextField("Amount", text: $amountString)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: 110)

                            Text(selectedUnit)
                                .font(.headline)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(Theme.cardAlt, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                        Button {
                            stepAmount(by: stepSize)
                        } label: {
                            Image(systemName: "plus")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(Theme.cardAlt, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        Task {
                            var updatedLog = scaledEntry
                            if isAlreadyLoggedToday {
                                updatedLog.id = entry.id
                                store.updateLoggedEntry(updatedLog)
                            } else {
                                updatedLog.id = UUID()
                                await store.addEntry(updatedLog)
                            }
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                            dismiss()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: isAlreadyLoggedToday ? "checkmark.circle.fill" : "plus.circle.fill")
                                .foregroundStyle(.white)
                            Text("Log to \(selectedMeal.rawValue)")
                                .foregroundStyle(.white)
                        }
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            Theme.pill,
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(16)
                .healthCard(radius: 20)
                .padding(.horizontal)

                // MARK: - Nutrient Details
                VStack(spacing: 0) {
                    NutrientRow(label: "Saturated Fat", value: scaledEntry.saturatedFat, unit: "g")
                    NutrientRow(label: "Fiber", value: scaledEntry.fiber, unit: "g")
                    NutrientRow(label: "Sugar", value: scaledEntry.sugar, unit: "g")
                    NutrientRow(label: "Sodium", value: scaledEntry.sodium, unit: "mg")
                    NutrientRow(label: "Cholesterol", value: scaledEntry.cholesterol, unit: "mg", isLast: true)
                }
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Theme.border, lineWidth: 1)
                )
                .padding(.horizontal)
            }
            .padding(.bottom, 32)
        }
        .background(
            AmbientCanvasBackground(
                primaryColor: Color(white: 0.26),
                secondaryColor: Color(white: 0.16),
                intensity: 0.12
            )
        )
        .navigationTitle(entry.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !didInitialize else { return }
            didInitialize = true
            let baseAmount = entry.servingAmount ?? 100
            amountString = baseAmount == floor(baseAmount) ? String(Int(baseAmount)) : String(format: "%g", baseAmount)
            selectedUnit = entry.servingUnit ?? "g"
            selectedMeal = isAlreadyLoggedToday ? entry.meal : store.activeLogMeal
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    store.toggleFavorite(entry)
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Image(systemName: store.isFavorite(entry.name) ? "star.fill" : "star")
                        .foregroundStyle(store.isFavorite(entry.name) ? HealthRingColors.fat : .white)
                }
            }
        }
    }

    private var stepSize: Double {
        (selectedUnit == "g" || selectedUnit == "ml") ? 25 : 1
    }

    private func stepAmount(by delta: Double) {
        let current = Double(amountString) ?? (entry.servingAmount ?? 100)
        let next = max(selectedUnit == "g" || selectedUnit == "ml" ? 10 : 0.5, current + delta)
        amountString = next == floor(next) ? String(Int(next)) : String(format: "%.1f", next)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private var calorieProgress: CGFloat {
        guard store.goal.calories > 0 else { return 0.5 }
        return min(CGFloat(scaledEntry.calories / store.goal.calories), 1.0)
    }

    private var proteinProgress: CGFloat {
        guard store.goal.protein > 0 else { return 0.5 }
        return min(CGFloat(scaledEntry.protein / store.goal.protein), 1.0)
    }

    private var carbsProgress: CGFloat {
        guard store.goal.carbs > 0 else { return 0.5 }
        return min(CGFloat(scaledEntry.carbs / store.goal.carbs), 1.0)
    }
}

private struct MacroStat: View {
    let label: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text("\(String(format: "%.1f", value))g")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(label)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
            Circle().fill(color).frame(width: 6, height: 6)
        }
        .frame(maxWidth: .infinity)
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
        FoodDetailView(entry: FoodEntry(name: "Milk", brand: "Vijaya", calories: 285, protein: 14.5, carbs: 23, fat: 15, servingSize: "500 ml", servingAmount: 500, servingUnit: "ml", meal: .breakfast, saturatedFat: 9, fiber: 0, sugar: 12, sodium: 120, cholesterol: 24))
            .environmentObject(NutritionStore())
    }
    .preferredColorScheme(.dark)
}
