import SwiftUI

struct GoalSettingsView: View {
    @EnvironmentObject var store: NutritionStore
    @Environment(\.dismiss) private var dismiss

    @State private var calorieText: String = ""
    @State private var weightText: String = ""
    @State private var proteinText: String = ""
    @State private var fatText: String = ""
    @State private var carbsText: String = ""
    @State private var waterText: String = ""

    var body: some View {
        Form {
            Section("Daily Calorie Target") {
                HStack {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(HealthRingColors.calories)
                    TextField("2700", text: $calorieText)
                        .keyboardType(.numberPad)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("kcal").foregroundStyle(Theme.textSecondary)
                }
            }
            .listRowBackground(Theme.card)

            Section("Body Weight (for smart macro calculation)") {
                HStack {
                    Image(systemName: "scalemass.fill")
                        .foregroundStyle(Theme.textSecondary)
                    TextField("e.g. 75", text: $weightText)
                        .keyboardType(.numberPad)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("kg").foregroundStyle(Theme.textSecondary)
                }
            }
            .listRowBackground(Theme.card)

            Section("Macros — edit any value or use smart presets") {
                macroField("Protein", text: $proteinText, unit: "g", color: HealthRingColors.protein)
                Button("Set to 2× body weight") {
                    if let weight = Double(weightText.trimmingCharacters(in: .whitespacesAndNewlines)) {
                        proteinText = String(Int(weight * 2))
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(HealthRingColors.protein)

                macroField("Carbs", text: $carbsText, unit: "g", color: HealthRingColors.carbs)
                Button("Fill remaining calories as carbs") {
                    if let cal = Double(calorieText.trimmingCharacters(in: .whitespacesAndNewlines)),
                       let p = Double(proteinText.trimmingCharacters(in: .whitespacesAndNewlines)),
                       let f = Double(fatText.trimmingCharacters(in: .whitespacesAndNewlines)) {
                        let remaining = max(cal - (p * 4) - (f * 9), 0)
                        carbsText = String(Int(remaining / 4))
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(HealthRingColors.carbs)

                macroField("Fat", text: $fatText, unit: "g", color: HealthRingColors.fat)
                Button("Set to 24% of calories") {
                    if let cal = Double(calorieText.trimmingCharacters(in: .whitespacesAndNewlines)) {
                        fatText = String(Int((cal * 0.24) / 9))
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(HealthRingColors.fat)
            }
            .listRowBackground(Theme.card)

            Section("Daily Water Target") {
                HStack {
                    Image(systemName: "drop.fill")
                        .foregroundStyle(HealthRingColors.water)
                    TextField("3000", text: $waterText)
                        .keyboardType(.numberPad)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("ml").foregroundStyle(Theme.textSecondary)
                }
            }
            .listRowBackground(Theme.card)
        }
        .scrollContentBackground(.hidden)
        .background(
            AmbientCanvasBackground(
                primaryColor: HealthRingColors.calories,
                secondaryColor: HealthRingColors.protein,
                intensity: 0.14
            )
        )
        .navigationTitle("Goals")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            calorieText = String(Int(store.goal.calories))
            weightText = store.goal.bodyWeight > 0 ? String(Int(store.goal.bodyWeight)) : ""
            proteinText = String(Int(store.goal.protein))
            fatText = String(Int(store.goal.fat))
            carbsText = String(Int(store.goal.carbs))
            waterText = String(Int(store.goal.water))
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .fontWeight(.bold)
                    .foregroundStyle(HealthRingColors.calories)
            }
        }
    }

    private func macroField(_ label: String, text: Binding<String>, unit: String, color: Color) -> some View {
        HStack {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).foregroundStyle(Theme.textPrimary)
            Spacer()
            TextField("0", text: text)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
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
        if let value = Double(waterText.trimmingCharacters(in: .whitespacesAndNewlines)) { store.goal.water = value }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
    }
}

#Preview {
    NavigationStack {
        GoalSettingsView().environmentObject(NutritionStore())
    }
    .preferredColorScheme(.dark)
}
