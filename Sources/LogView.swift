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
                        Label("Add Custom Food or Recipe", systemImage: "plus.circle.fill")
                            .foregroundStyle(.orange)
                    }
                }
                .listRowBackground(Theme.card)

                if !store.favorites.isEmpty {
                    Section {
                        ForEach(store.favorites) { favorite in
                            HStack {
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
                            HStack {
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

