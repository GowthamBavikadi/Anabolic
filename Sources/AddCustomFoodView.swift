import SwiftUI

struct AddCustomFoodView: View {
    @EnvironmentObject var store: NutritionStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var brand = ""
    @State private var servingSize = ""
    @State private var meal: MealType = .breakfast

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
        !servingSize.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        Double(calories.trimmingCharacters(in: .whitespacesAndNewlines)) != nil
    }

    var body: some View {
        Form {
            Section("Basics") {
                TextField("Name", text: $name)
                TextField("Brand (optional)", text: $brand)
                TextField("Serving Size (e.g. 1 cup, 100 g)", text: $servingSize)
                Picker("Meal", selection: $meal) {
                    ForEach(MealType.allCases) { Text($0.rawValue).tag($0) }
                }
            }
            .listRowBackground(Theme.card)

            Section("Per Serving") {
                numberField("Calories", $calories, unit: "kcal")
                numberField("Protein", $protein, unit: "g")
                numberField("Carbs", $carbs, unit: "g")
                numberField("Fat", $fat, unit: "g")
            }
            .listRowBackground(Theme.card)

            Section("Nutrition Label Detail") {
                numberField("Saturated Fat", $saturatedFat, unit: "g")
                numberField("Fiber", $fiber, unit: "g")
                numberField("Sugar", $sugar, unit: "g")
                numberField("Sodium", $sodium, unit: "mg")
                numberField("Cholesterol", $cholesterol, unit: "mg")
            }
            .listRowBackground(Theme.card)
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Custom Food")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(!isValid)
            }
        }
    }

    private func numberField(_ label: String, _ value: Binding<String>, unit: String) -> some View {
        HStack {
            Text(label).foregroundStyle(.white)
            Spacer()
            TextField("0", text: value)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(.white)
                .frame(width: 80)
            Text(unit).foregroundStyle(Theme.textSecondary).font(.caption)
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBrand = brand.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedServing = servingSize.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = FoodEntry(
            name: trimmedName, brand: trimmedBrand.isEmpty ? nil : trimmedBrand,
            calories: Double(calories.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            protein: Double(protein.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            carbs: Double(carbs.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            fat: Double(fat.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            servingSize: trimmedServing, meal: meal,
            saturatedFat: Double(saturatedFat.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            fiber: Double(fiber.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            sugar: Double(sugar.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            sodium: Double(sodium.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            cholesterol: Double(cholesterol.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            isCustom: true
        )
        Task {
            await store.addEntry(entry)
            dismiss()
        }
    }
}

#Preview {
    NavigationStack {
        AddCustomFoodView().environmentObject(NutritionStore())
    }
    .preferredColorScheme(.dark)
}

