import SwiftUI

struct GoalSettingsView: View {
    @EnvironmentObject var store: NutritionStore
    @Environment(\.dismiss) private var dismiss

    @State private var calorieText: String = ""
    @State private var weightText: String = ""
    @State private var proteinText: String = ""
    @State private var fatText: String = ""
    @State private var carbsText: String = ""

    var body: some View {
        Form {
            Section("Daily Calorie Target") {
                HStack {
                    TextField("2700", text: $calorieText)
                        .keyboardType(.numberPad)
                        .foregroundStyle(.white)
                    Text("kcal").foregroundStyle(Theme.textSecondary)
                }
            }
            .listRowBackground(Theme.card)

            Section("Body Weight (for protein suggestion)") {
                HStack {
                    TextField("e.g. 75", text: $weightText)
                        .keyboardType(.numberPad)
                        .foregroundStyle(.white)
                    Text("kg").foregroundStyle(Theme.textSecondary)
                }
            }
            .listRowBackground(Theme.card)

            Section("Macros — edit any value directly") {
                macroField("Protein", text: $proteinText, unit: "g", color: HealthRingColors.protein)
                Button("Set to 2× body weight") {
                    if let weight = Double(weightText.trimmingCharacters(in: .whitespacesAndNewlines)) {
                        proteinText = String(Int(weight * 2))
                    }
                }
                .font(.caption)
                .foregroundStyle(.orange)

                macroField("Fat", text: $fatText, unit: "g", color: .orange)
                Button("Set to 24% of calories") {
                    if let cal = Double(calorieText.trimmingCharacters(in: .whitespacesAndNewlines)) {
                        fatText = String(Int((cal * 0.24) / 9))
                    }
                }
                .font(.caption)
                .foregroundStyle(.orange)

                macroField("Carbs", text: $carbsText, unit: "g", color: .teal)
                Button("Fill remaining calories as carbs") {
                    if let cal = Double(calorieText.trimmingCharacters(in: .whitespacesAndNewlines)),
                       let p = Double(proteinText.trimmingCharacters(in: .whitespacesAndNewlines)),
                       let f = Double(fatText.trimmingCharacters(in: .whitespacesAndNewlines)) {
                        let remaining = max(cal - (p * 4) - (f * 9), 0)
                        carbsText = String(Int(remaining / 4))
                    }
                }
                .font(.caption)
                .foregroundStyle(.orange)
            }
            .listRowBackground(Theme.card)

            Section {
                Text("Each macro is independent now — set them manually, or use the quick-fill buttons as a starting point (2× body weight for protein, 24% of calories for fat, then fill the rest as carbs).")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .listRowBackground(Theme.card)
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Goals")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            calorieText = String(Int(store.goal.calories))
            weightText = store.goal.bodyWeight > 0 ? String(Int(store.goal.bodyWeight)) : ""
            proteinText = String(Int(store.goal.protein))
            fatText = String(Int(store.goal.fat))
            carbsText = String(Int(store.goal.carbs))
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
            }
        }
    }

    private func macroField(_ label: String, text: Binding<String>, unit: String, color: Color) -> some View {
        HStack {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).foregroundStyle(.white)
            Spacer()
            TextField("0", text: text)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(.white)
                .frame(width: 70)
            Text(unit).foregroundStyle(Theme.textSecondary).font(.caption)
        }
    }

    private func save() {
        if let value = Double(calorieText.trimmingCharacters(in: .whitespacesAndNewlines)) { store.goal.calories = value }
        if let value = Double(weightText.trimmingCharacters(in: .whitespacesAndNewlines)) { store.goal.bodyWeight = value }
        if let value = Double(proteinText.trimmingCharacters(in: .whitespacesAndNewlines)) { store.goal.protein = value }
        if let value = Double(fatText.trimmingCharacters(in: .whitespacesAndNewlines)) { store.goal.fat = value }
        if let value = Double(carbsText.trimmingCharacters(in: .whitespacesAndNewlines)) { store.goal.carbs = value }
        dismiss()
    }
}

#Preview {
    NavigationStack {
        GoalSettingsView().environmentObject(NutritionStore())
    }
    .preferredColorScheme(.dark)
}

