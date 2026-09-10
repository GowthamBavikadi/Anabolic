import SwiftUI

struct FoodDetailView: View {
    @EnvironmentObject var store: NutritionStore
    let entry: FoodEntry

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 4) {
                    Text(entry.name).font(.title2.weight(.semibold))
                    if let brand = entry.brand {
                        Text(brand).foregroundStyle(Theme.textSecondary)
                    }
                    Text(entry.servingSize).font(.subheadline).foregroundStyle(Theme.textTertiary)
                }
                .padding(.top, 16)

                ZStack {
                    Circle().stroke(Color.white.opacity(0.1), lineWidth: 14)
                    Circle()
                        .trim(from: 0, to: 0.75)
                        .stroke(Color.purple, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack {
                        Text("\(Int(entry.calories))").font(.system(size: 30, weight: .bold, design: .rounded))
                        Text("cal").font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                }
                .frame(width: 150, height: 150)

                HStack(spacing: 32) {
                    MacroStat(label: "Carbs", value: entry.carbs, color: .teal)
                    MacroStat(label: "Fat", value: entry.fat, color: .orange)
                    MacroStat(label: "Protein", value: entry.protein, color: .purple)
                }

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
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    store.toggleFavorite(entry)
                } label: {
                    Image(systemName: store.isFavorite(entry.name) ? "star.fill" : "star")
                        .foregroundStyle(.orange)
                }
            }
        }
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

