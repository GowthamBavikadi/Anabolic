import SwiftUI

struct AddCustomFoodView: View {
    @EnvironmentObject var store: NutritionStore
    @Environment(\.dismiss) private var dismiss

    // Step 1: Basics
    @State private var name = ""
    @State private var brand = ""
    @State private var amount = "100"
    @State private var unit = "g"
    private let units = ["g", "ml", "tbsp", "cup", "piece", "serving"]
    @State private var logToTodayMeal = false
    @State private var meal: MealType = .breakfast

    // Step 2: Macros
    @State private var calories = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""
    @State private var saturatedFat = ""
    @State private var fiber = ""
    @State private var sugar = ""
    @State private var sodium = ""
    @State private var cholesterol = ""

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        Double(amount.trimmingCharacters(in: .whitespacesAndNewlines)) != nil &&
        Double(calories.trimmingCharacters(in: .whitespacesAndNewlines)) != nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                // MARK: - Food Identity
                VStack(alignment: .leading, spacing: 16) {
                    Text("Food Details")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)

                    // Food Name
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Food Name")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                        TextField("e.g. Chicken Breast", text: $name)
                            .font(.body)
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(Theme.border, lineWidth: 1)
                            )
                    }

                    // Brand
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Brand")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                        TextField("e.g. DiSano (optional)", text: $brand)
                            .font(.body)
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(Theme.border, lineWidth: 1)
                            )
                    }

                    // Quantity
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Serving Size")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                        HStack(spacing: 10) {
                            TextField("100", text: $amount)
                                .keyboardType(.decimalPad)
                                .font(.body)
                                .foregroundStyle(Theme.textPrimary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(Theme.border, lineWidth: 1)
                                )

                            // Unit picker
                            Menu {
                                ForEach(units, id: \.self) { u in
                                    Button(u) { unit = u }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(unit)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(Theme.textPrimary)
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(Theme.textTertiary)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(Theme.border, lineWidth: 1)
                                )
                            }
                        }
                    }

                    // Optional: Log to today's meal (Off by default so saving only adds to Saved Foods)
                    VStack(alignment: .leading, spacing: 10) {
                        Toggle(isOn: $logToTodayMeal.animation(.spring(response: 0.28, dampingFraction: 0.85))) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Also log to today's meal")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(Theme.textPrimary)
                                Text(logToTodayMeal ? "Saves to Saved Foods & logs to \(meal.rawValue)" : "Saves only to Saved Foods")
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .tint(.purple)

                        if logToTodayMeal {
                            Picker("Meal", selection: $meal) {
                                ForEach(MealType.allCases) { Text($0.rawValue).tag($0) }
                            }
                            .pickerStyle(.segmented)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Theme.border, lineWidth: 1)
                    )
                }
                .padding(.horizontal)

                // Divider
                Rectangle()
                    .fill(Theme.border)
                    .frame(height: 0.5)
                    .padding(.horizontal)

                // MARK: - Macros
                VStack(alignment: .leading, spacing: 16) {
                    Text("Nutrition per serving")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)

                    // Main macros in a grid
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        MacroField(label: "Calories", value: $calories, unit: "kcal", color: .purple)
                        MacroField(label: "Protein", value: $protein, unit: "g", color: Color(red: 0.57, green: 0.91, blue: 0.16))
                        MacroField(label: "Carbs", value: $carbs, unit: "g", color: .teal)
                        MacroField(label: "Fat", value: $fat, unit: "g", color: .orange)
                    }

                    // Secondary nutrition
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Additional (optional)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textTertiary)

                        VStack(spacing: 8) {
                            InlineField(label: "Saturated Fat", value: $saturatedFat, unit: "g")
                            InlineField(label: "Fiber", value: $fiber, unit: "g")
                            InlineField(label: "Sugar", value: $sugar, unit: "g")
                            InlineField(label: "Sodium", value: $sodium, unit: "mg")
                            InlineField(label: "Cholesterol", value: $cholesterol, unit: "mg")
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.top, 16)
            .padding(.bottom, 40)
        }
        .background(Theme.background)
        .navigationTitle("Custom Food")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(!isValid)
                    .foregroundStyle(isValid ? .white : Theme.textTertiary)
                    .bold()
            }
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBrand = brand.trimmingCharacters(in: .whitespacesAndNewlines)
        let parsedAmount = Double(amount.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        let generatedServingSize = "\(parsedAmount == floor(parsedAmount) ? String(Int(parsedAmount)) : String(parsedAmount)) \(unit)"

        let entry = FoodEntry(
            name: trimmedName, brand: trimmedBrand.isEmpty ? nil : trimmedBrand,
            calories: Double(calories.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            protein: Double(protein.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            carbs: Double(carbs.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            fat: Double(fat.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            servingSize: generatedServingSize,
            servingAmount: parsedAmount,
            servingUnit: unit,
            meal: meal,
            loggedHour: Calendar.current.component(.hour, from: Date()),
            saturatedFat: Double(saturatedFat.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            fiber: Double(fiber.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            sugar: Double(sugar.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            sodium: Double(sodium.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            cholesterol: Double(cholesterol.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            isCustom: true
        )

        // Save directly into Saved Foods (and place at the top of the list)
        store.saveCustomFoodToCatalog(entry)

        if logToTodayMeal {
            Task {
                await store.addEntry(entry)
                dismiss()
            }
        } else {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            dismiss()
        }
    }
}

// MARK: - Macro Field (card with color accent)

private struct MacroField: View {
    let label: String
    @Binding var value: String
    let unit: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
            }
            HStack {
                TextField("0", text: $value)
                    .keyboardType(.decimalPad)
                    .font(.body.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
                Text(unit)
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(color.opacity(0.3), lineWidth: 1)
            )
        }
    }
}

// MARK: - Inline Field (for secondary nutrition)

private struct InlineField: View {
    let label: String
    @Binding var value: String
    let unit: String

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            TextField("0", text: $value)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 70)
            Text(unit)
                .font(.caption)
                .foregroundStyle(Theme.textTertiary)
                .frame(width: 24, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 0.5)
        )
    }
}

#Preview {
    NavigationStack {
        AddCustomFoodView().environmentObject(NutritionStore())
    }
    .preferredColorScheme(.dark)
}
