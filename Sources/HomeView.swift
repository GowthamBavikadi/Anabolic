import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: NutritionStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    HeaderRow()

                    SummaryRing(nutrition: store.today, goal: store.goal)

                    VStack(spacing: 12) {
                        ForEach(MealType.allCases) { meal in
                            MealCard(
                                meal: meal,
                                entries: store.today.entries(for: meal),
                                calories: store.today.calories(for: meal),
                                onCopyYesterday: { store.copyYesterday(meal: meal) },
                                onDelete: { entry in store.deleteEntry(entry) }
                            )
                        }
                        WaterCard()
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 20)
            }
            .background(Theme.background)
            .navigationBarHidden(true)
            .navigationDestination(for: FoodEntry.self) { entry in
                FoodDetailView(entry: entry)
            }
            .task {
                await store.loadToday()
            }
        }
    }
}

// A fully custom header, styled after Apple Health's own pattern: a small
// fixed nav area with icon buttons, and a large title that lives IN the
// scrollable content — never fights with a system large-title transition.
private struct HeaderRow: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                NavigationLink {
                    GoalSettingsView()
                } label: {
                    IconBadge(systemName: "slider.horizontal.3", color: .orange)
                }
                Spacer()
                NavigationLink {
                    CalendarView()
                } label: {
                    IconBadge(systemName: "calendar", color: .orange)
                }
            }
            Text("Today")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }
}

private struct IconBadge: View {
    let systemName: String
    let color: Color

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: 40, height: 40)
            .background(color.opacity(0.16), in: Circle())
    }
}

private struct SummaryRing: View {
    let nutrition: DailyNutrition
    let goal: NutritionGoal

    private var remaining: Double { max(goal.calories - nutrition.totalCalories, 0) }
    private var progress: Double { min(nutrition.totalCalories / goal.calories, 1) }

    var body: some View {
        HStack(spacing: 24) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 14)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        AngularGradient(
                            colors: [HealthRingColors.calories.opacity(0.6), HealthRingColors.calories],
                            center: .center, startAngle: .degrees(0), endAngle: .degrees(360)
                        ),
                        style: StrokeStyle(lineWidth: 14, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 2) {
                    Text("\(Int(remaining))")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("cal left")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .frame(width: 130, height: 130)

            VStack(alignment: .leading, spacing: 12) {
                MacroRow(label: "Protein", value: nutrition.totalProtein, goal: goal.protein, color: HealthRingColors.protein)
                MacroRow(label: "Carbs", value: nutrition.totalCarbs, goal: goal.carbs, color: .teal)
                MacroRow(label: "Fat", value: nutrition.totalFat, goal: goal.fat, color: .orange)
            }
        }
        .padding(18)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal)
    }
}

private struct MacroRow: View {
    let label: String
    let value: Double
    let goal: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(label).font(.subheadline).foregroundStyle(Theme.textSecondary)
                Spacer()
                Text("\(Int(value))g / \(Int(goal))g")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.1))
                    Capsule().fill(color)
                        .frame(width: geo.size.width * min(value / max(goal, 1), 1))
                }
            }
            .frame(height: 7)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct MealCard: View {
    let meal: MealType
    let entries: [FoodEntry]
    let calories: Double
    var onCopyYesterday: () -> Void
    var onDelete: (FoodEntry) -> Void

    @State private var expanded = false
    @State private var dragOffset: CGFloat = 0
    @GestureState private var dragTranslation: CGFloat = 0
    private let actionWidth: CGFloat = 84
    private let cornerRadius: CGFloat = 18

    private var mealColor: Color {
        switch meal {
        case .breakfast: return .orange
        case .lunch: return .yellow
        case .snacks: return HealthRingColors.protein
        case .dinner: return .indigo
        }
    }

    private var displayOffset: CGFloat {
        min(max(dragOffset + dragTranslation, 0), actionWidth)
    }

    var body: some View {
        ZStack(alignment: .leading) {
            // The reveal layer is the SAME rounded shape as the card itself,
            // so however much of it shows during the drag is always correctly rounded.
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(LinearGradient(colors: [.blue, .cyan], startPoint: .leading, endPoint: .trailing))
                .overlay(alignment: .leading) {
                    Button {
                        onCopyYesterday()
                        withAnimation(.snappy) { dragOffset = 0 }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: "arrow.uturn.backward.circle.fill")
                                .font(.title2)
                            Text("Copy")
                                .font(.caption2.weight(.semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(width: actionWidth)
                        .frame(maxHeight: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

            cardBody
                .offset(x: displayOffset)
                // simultaneousGesture lets the parent ScrollView keep receiving vertical
                // pan touches at the same time — a plain .gesture() here would claim every
                // touch that starts on the card, blocking scrolling anywhere except the
                // small margins above/below all the cards.
                .simultaneousGesture(
                    DragGesture(minimumDistance: 15)
                        .updating($dragTranslation) { value, state, _ in
                            // Only treat clearly-horizontal drags as the swipe gesture;
                            // vertical drags pass straight through to the ScrollView.
                            guard abs(value.translation.width) > abs(value.translation.height) else { return }
                            state = value.translation.width
                        }
                        .onEnded { value in
                            guard abs(value.translation.width) > abs(value.translation.height) else { return }
                            let proposed = dragOffset + value.translation.width
                            withAnimation(.snappy) {
                                dragOffset = proposed > actionWidth / 2 ? actionWidth : 0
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
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(mealColor.opacity(0.18))
                        Image(systemName: meal.icon)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(mealColor)
                    }
                    .frame(width: 34, height: 34)

                    Text(meal.rawValue)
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
                        EntryRow(entry: entry, onDelete: { onDelete(entry) })
                        if entry != entries.last {
                            Divider().overlay(Theme.border).padding(.leading, 16)
                        }
                    }
                }
                .padding(.bottom, 8)
            }
        }
        .background(Theme.card, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

private struct EntryRow: View {
    let entry: FoodEntry
    var onDelete: () -> Void
    @State private var showingDeleteConfirm = false

    var body: some View {
        HStack {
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
                }
            }
            Button {
                showingDeleteConfirm = true
            } label: {
                Image(systemName: "trash")
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
            }
            .buttonStyle(.plain)
            Image(systemName: "chevron.right")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.textTertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .confirmationDialog("Delete this entry?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: onDelete)
        }
    }
}

private struct WaterCard: View {
    @EnvironmentObject var store: NutritionStore
    private let step: Double = 250

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(HealthRingColors.water.opacity(0.18))
                Image(systemName: "drop.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(HealthRingColors.water)
            }
            .frame(width: 34, height: 34)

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
                            .frame(width: geo.size.width * min(store.today.water / max(store.goal.water, 1), 1))
                    }
                }
                .frame(height: 7)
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
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

#Preview {
    HomeView().environmentObject(NutritionStore())
}
