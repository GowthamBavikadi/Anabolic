import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: NutritionStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    SummaryRing(nutrition: store.today, goal: store.goal)
                        .padding(.top, 8)

                    VStack(spacing: 12) {
                        ForEach(MealType.allCases) { meal in
                            MealCard(
                                meal: meal,
                                entries: store.today.entries(for: meal),
                                calories: store.today.calories(for: meal),
                                onCopyYesterday: { store.copyYesterday(meal: meal) }
                            )
                        }
                        WaterCard()
                    }
                    .padding(.horizontal)
                }
            }
            .background(Theme.background)
            .navigationTitle("Today")
            .navigationDestination(for: FoodEntry.self) { entry in
                FoodDetailView(entry: entry)
            }
            .task {
                await store.loadToday()
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        GoalSettingsView()
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        CalendarView()
                    } label: {
                        Image(systemName: "calendar")
                    }
                }
            }
        }
    }
}

private struct SummaryRing: View {
    let nutrition: DailyNutrition
    let goal: NutritionGoal

    private var remaining: Double { max(goal.calories - nutrition.totalCalories, 0) }
    private var progress: Double { min(nutrition.totalCalories / goal.calories, 1) }

    var body: some View {
        HStack(spacing: 28) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(HealthRingColors.calories, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 2) {
                    Text("\(Int(remaining))")
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("cal left")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .frame(width: 128, height: 128)

            VStack(alignment: .leading, spacing: 10) {
                MacroRow(label: "Protein", value: nutrition.totalProtein, goal: goal.protein, color: HealthRingColors.protein)
                MacroRow(label: "Carbs", value: nutrition.totalCarbs, goal: goal.carbs, color: .teal)
                MacroRow(label: "Fat", value: nutrition.totalFat, goal: goal.fat, color: .orange)
            }
        }
        .padding()
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal)
    }
}

private struct MacroRow: View {
    let label: String
    let value: Double
    let goal: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.subheadline).foregroundStyle(Theme.textSecondary)
                Spacer()
                Text("\(Int(value))g / \(Int(goal))g")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.1))
                    Capsule().fill(color)
                        .frame(width: geo.size.width * min(value / goal, 1))
                }
            }
            .frame(height: 6)
        }
        .frame(width: 190)
    }
}

private struct MealCard: View {
    let meal: MealType
    let entries: [FoodEntry]
    let calories: Double
    var onCopyYesterday: () -> Void

    @State private var expanded = false
    @State private var dragOffset: CGFloat = 0
    private let actionWidth: CGFloat = 84

    var body: some View {
        ZStack(alignment: .leading) {
            HStack(spacing: 0) {
                Button {
                    onCopyYesterday()
                    withAnimation(.snappy) { dragOffset = 0 }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "arrow.uturn.backward.circle.fill")
                            .font(.title3)
                        Text("Copy")
                            .font(.caption2)
                    }
                    .foregroundStyle(.white)
                    .frame(width: actionWidth)
                    .frame(maxHeight: .infinity)
                }
                .background(Color.blue)
                Spacer()
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            cardBody
                .offset(x: dragOffset)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            guard value.translation.width > 0 else { return }
                            dragOffset = min(value.translation.width, actionWidth)
                        }
                        .onEnded { value in
                            withAnimation(.snappy) {
                                dragOffset = dragOffset > actionWidth / 2 ? actionWidth : 0
                            }
                        }
                )
        }
    }

    private var cardBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.snappy) { expanded.toggle() }
            } label: {
                HStack {
                    Label(meal.rawValue, systemImage: meal.icon)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer()
                    Text(entries.isEmpty ? "—" : "\(Int(calories)) cal")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.textSecondary)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                }
            }
            .buttonStyle(.plain)
            .padding(16)

            if entries.isEmpty {
                Text("Nothing logged yet — swipe right to copy yesterday")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textTertiary)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
            } else if !expanded {
                Text(entries.map { "\($0.name) \(Int($0.calories)) cal" }.joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(2)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
            } else {
                VStack(spacing: 0) {
                    ForEach(entries) { entry in
                        NavigationLink(value: entry) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.name).font(.subheadline.weight(.medium)).foregroundStyle(.white)
                                    if let brand = entry.brand {
                                        Text(brand).font(.caption).foregroundStyle(Theme.textSecondary)
                                    }
                                }
                                Spacer()
                                Text("\(Int(entry.calories)) cal")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)
                                Image(systemName: "chevron.right")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Theme.textTertiary)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                        }
                        .buttonStyle(.plain)
                        if entry != entries.last {
                            Divider().overlay(Theme.border).padding(.leading, 16)
                        }
                    }
                }
                .padding(.bottom, 8)
            }
        }
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct WaterCard: View {
    @EnvironmentObject var store: NutritionStore
    private let step: Double = 250

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "drop.fill")
                .font(.title3)
                .foregroundStyle(HealthRingColors.water)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Water").font(.headline).foregroundStyle(.white)
                    Spacer()
                    Text("\(Int(store.today.water)) / \(Int(store.goal.water)) ml")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.1))
                        Capsule().fill(HealthRingColors.water)
                            .frame(width: geo.size.width * min(store.today.water / store.goal.water, 1))
                    }
                }
                .frame(height: 6)
            }

            HStack(spacing: 10) {
                Button {
                    Task { await store.setWater(max(store.today.water - step, 0)) }
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .foregroundStyle(Theme.textSecondary)
                }
                Button {
                    Task { await store.setWater(store.today.water + step) }
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(HealthRingColors.water)
                }
            }
            .font(.title3)
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

#Preview {
    HomeView().environmentObject(NutritionStore())
}

