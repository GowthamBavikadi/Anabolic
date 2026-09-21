import SwiftUI

struct LogView: View {
    @EnvironmentObject var store: NutritionStore
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        AddCustomFoodView()
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle().fill(Color.orange.opacity(0.18))
                                Image(systemName: "plus")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(.orange)
                            }
                            .frame(width: 34, height: 34)
                            Text("Add Custom Food or Recipe")
                                .foregroundStyle(.white)
                        }
                    }
                }
                .listRowBackground(Theme.card)

                if !store.favorites.isEmpty {
                    Section {
                        ForEach(store.favorites) { favorite in
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().fill(Color.yellow.opacity(0.18))
                                    Image(systemName: "star.fill")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(.yellow)
                                }
                                .frame(width: 30, height: 30)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(favorite.name).font(.subheadline.weight(.medium)).foregroundStyle(.white)
                                    Text(favorite.servingSize).font(.caption).foregroundStyle(Theme.textSecondary)
                                }
                                Spacer()
                                Text("\(Int(favorite.calories)) cal")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)
                                Button {
                                    Task { await store.quickAdd(favorite, meal: .snacks) }
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundStyle(.orange)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    } header: {
                        Text("Favorites")
                    }
                    .listRowBackground(Theme.card)
                }

                Section {
                    ForEach(store.today.entries) { entry in
                        NavigationLink(value: entry) {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().fill(HealthRingColors.protein.opacity(0.18))
                                    Image(systemName: entry.meal.icon)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(HealthRingColors.protein)
                                }
                                .frame(width: 30, height: 30)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.name).font(.subheadline.weight(.medium)).foregroundStyle(.white)
                                    Text(entry.servingSize).font(.caption).foregroundStyle(Theme.textSecondary)
                                }
                                Spacer()
                                Text("\(Int(entry.calories)) cal")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                    }
                } header: {
                    Text("Recent")
                }
                .listRowBackground(Theme.card)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .listStyle(.insetGrouped)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search food")
            .navigationTitle("Log food")
            .navigationDestination(for: FoodEntry.self) { entry in
                FoodDetailView(entry: entry)
            }
        }
    }
}

#Preview {
    LogView().environmentObject(NutritionStore())
}
