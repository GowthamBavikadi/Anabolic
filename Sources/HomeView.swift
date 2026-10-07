import SwiftUI

// Force file refresh for Xcode

struct HomeView: View {
    @EnvironmentObject var store: NutritionStore
    @EnvironmentObject var workoutStore: WorkoutStore
    var onNavigateToLog: () -> Void = {}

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
                                onDelete: { entry in store.deleteEntry(entry) },
                                onAddAgain: { entry in Task { await store.addEntry(entry) } },
                                onAddFood: onNavigateToLog
                            )
                        }
                        WaterCard()
                    }
                    .padding(.horizontal)

                    // ── Trends & Highlights ──
                    TrendsHighlightsSection()
                }
                .padding(.bottom, 20)
            }
            .background(Theme.background)
            .navigationBarHidden(true)
            .safeAreaPadding(.bottom, 100)
            .navigationDestination(for: FoodEntry.self) { entry in
                FoodDetailView(entry: entry)
            }
            .task { await store.loadToday() }
        }
    }
}

// MARK: - Trends & Highlights Section

private struct TrendsHighlightsSection: View {
    @EnvironmentObject var store: NutritionStore
    @EnvironmentObject var workoutStore: WorkoutStore

    private var currentYear: Int { Calendar.current.component(.year, from: Date()) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // ── Show All Gym Trends button ──
            NavigationLink {
                AllTrendsView()
                    .environmentObject(store)
                    .environmentObject(workoutStore)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "chart.xyaxis.line")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.blue)
                    Text("Show All Gym Trends")
                        .font(.body)
                        .foregroundStyle(.white)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                }
                .padding(14)
                .healthCard()
            }
            .buttonStyle(.plain)

            // ── Highlights header ──
            Text("Highlights")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)

            // ── Calorie Highlight ──
            HighlightCard(
                icon: "flame.fill",
                colors: [.orange, .red],
                title: "Calorie Intake",
                description: highlightDescription(
                    label: "calorie intake",
                    avg7: store.averageDailyCalories(days: 7),
                    unit: "kcal",
                    avgThisYear: store.yearlyAverageDailyCalories(year: currentYear),
                    avgLastYear: store.yearlyAverageDailyCalories(year: currentYear - 1)
                ),
                currentYearValue: Int(store.yearlyAverageDailyCalories(year: currentYear)),
                lastYearValue: Int(store.yearlyAverageDailyCalories(year: currentYear - 1)),
                unit: "kcal/day",
                accentColor: .orange,
                currentYear: currentYear,
                destination: CalorieTrendDetailView()
                    .environmentObject(store)
            )

            // ── Exercise Highlight ──
            HighlightCard(
                icon: "figure.strengthtraining.traditional",
                colors: [HealthRingColors.protein, .green],
                title: "Workout Sessions",
                description: highlightDescription(
                    label: "workout sessions",
                    avg7: workoutStore.averageWeeklySessions(days: 7),
                    unit: "sessions/week",
                    avgThisYear: workoutStore.yearlyAverageMonthlySessions(year: currentYear),
                    avgLastYear: workoutStore.yearlyAverageMonthlySessions(year: currentYear - 1)
                ),
                currentYearValue: Int(workoutStore.yearlyAverageMonthlySessions(year: currentYear)),
                lastYearValue: Int(workoutStore.yearlyAverageMonthlySessions(year: currentYear - 1)),
                unit: "sessions/mo",
                accentColor: HealthRingColors.protein,
                currentYear: currentYear,
                destination: ExerciseTrendDetailView()
                    .environmentObject(workoutStore)
            )

            // ── Water Highlight ──
            HighlightCard(
                icon: "drop.fill",
                colors: [HealthRingColors.water, .blue],
                title: "Water Intake",
                description: highlightDescription(
                    label: "water intake",
                    avg7: store.averageDailyWater(days: 7),
                    unit: "ml",
                    avgThisYear: store.yearlyAverageDailyWater(year: currentYear),
                    avgLastYear: store.yearlyAverageDailyWater(year: currentYear - 1)
                ),
                currentYearValue: Int(store.yearlyAverageDailyWater(year: currentYear)),
                lastYearValue: Int(store.yearlyAverageDailyWater(year: currentYear - 1)),
                unit: "ml/day",
                accentColor: HealthRingColors.water,
                currentYear: currentYear,
                destination: WaterTrendDetailView()
                    .environmentObject(store)
            )
        }
        .padding(.horizontal)
    }

    private func highlightDescription(
        label: String,
        avg7: Double,
        unit: String,
        avgThisYear: Double,
        avgLastYear: Double
    ) -> String {
        if avgThisYear > 0 && avgLastYear > 0 {
            let comparison = avgThisYear > avgLastYear ? "more" : "less"
            return "On average, your \(label) this year is \(comparison) than last year."
        } else if avg7 > 0 {
            return "Over the last 7 days, your \(label) averaged \(Int(avg7)) \(unit) a day."
        } else {
            return "Start logging to see your \(label) trends and insights."
        }
    }
}

// MARK: - Highlight Card

private struct HighlightCard<D: View>: View {
    let icon: String
    let colors: [Color]
    let title: String
    let description: String
    let currentYearValue: Int
    let lastYearValue: Int
    let unit: String
    let accentColor: Color
    let currentYear: Int
    let destination: D

    var body: some View {
        NavigationLink {
            destination
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                // Title row
                HStack(spacing: 4) {
                    Image(systemName: icon)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(accentColor)
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(accentColor)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                }

                // Description
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)

                Divider().overlay(Theme.border)

                // Year-over-year comparison bars
                VStack(alignment: .leading, spacing: 10) {
                    // Current year
                    YearBar(
                        value: currentYearValue,
                        unit: unit,
                        year: currentYear,
                        color: accentColor,
                        maxValue: max(currentYearValue, lastYearValue),
                        isCurrent: true
                    )
                    
                    // Last year
                    YearBar(
                        value: lastYearValue,
                        unit: unit,
                        year: currentYear - 1,
                        color: Color.white.opacity(0.15),
                        maxValue: max(currentYearValue, lastYearValue),
                        isCurrent: false
                    )
                }
            }
            .padding(16)
            .healthCard()
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Year Comparison Bar

private struct YearBar: View {
    let value: Int
    let unit: String
    let year: Int
    let color: Color
    let maxValue: Int
    let isCurrent: Bool

    private var fraction: CGFloat {
        guard maxValue > 0 else { return 0 }
        return CGFloat(value) / CGFloat(maxValue)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .lastTextBaseline, spacing: 4) {
                // Formatting the value to show one decimal place if it's small, otherwise integer
                Text(value < 100 && value > 0 ? String(format: "%.1f", Double(value)) : "\(value)")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                Text(unit)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
            }
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(color)
                    .frame(width: max(geo.size.width * fraction, 4))
                    .overlay(alignment: .leading) {
                        Text("\(year)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.leading, 8)
                    }
            }
            .frame(height: 28)
        }
    }
}


// MARK: - Header

private struct HeaderRow: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                NavigationLink {
                    GoalSettingsView()
                } label: {
                    HealthBadge(icon: "slider.horizontal.3", colors: [.orange, .yellow], size: 40, iconSize: 16)
                }
                Spacer()
                NavigationLink {
                    CalendarView()
                } label: {
                    HealthBadge(icon: "calendar", colors: [.orange, .red], size: 40, iconSize: 16)
                }
            }
            Text("Today")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .tracking(-0.5)
                .foregroundStyle(.white)
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }
}

// MARK: - Summary Ring

private struct SummaryRing: View {
    let nutrition: DailyNutrition
    let goal: NutritionGoal

    private var remaining: Double { max(goal.calories - nutrition.totalCalories, 0) }
    private var progress: Double { min(nutrition.totalCalories / max(goal.calories, 1), 1) }

    var body: some View {
        HStack(spacing: 20) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 14)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        AngularGradient(
                            colors: [HealthRingColors.calories.opacity(0.6), HealthRingColors.calories],
                            center: .center,
                            startAngle: .degrees(0),
                            endAngle: .degrees(360)
                        ),
                        style: StrokeStyle(lineWidth: 14, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6, dampingFraction: 1.0), value: progress)

                VStack(spacing: 2) {
                    Text("\(Int(remaining))")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .tracking(-1)
                        .foregroundStyle(.white)
                    Text("cal left")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .frame(width: 130, height: 130)

            VStack(alignment: .leading, spacing: 12) {
                MacroBar(label: "Protein", value: nutrition.totalProtein, goal: goal.protein, color: HealthRingColors.protein)
                MacroBar(label: "Carbs",   value: nutrition.totalCarbs,   goal: goal.carbs,   color: .teal)
                MacroBar(label: "Fat",     value: nutrition.totalFat,     goal: goal.fat,     color: .orange)
            }
        }
        .padding(18)
        .healthCard()
        .padding(.horizontal)
    }
}

private struct MacroBar: View {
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
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule().fill(color)
                        .frame(width: geo.size.width * min(value / max(goal, 1), 1))
                        .animation(.spring(response: 0.5, dampingFraction: 1.0), value: value)
                }
            }
            .frame(height: 7)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Meal Card

private struct MealCard: View {
    let meal: MealType
    let entries: [FoodEntry]
    let calories: Double
    var onCopyYesterday: () -> Void
    var onDelete: (FoodEntry) -> Void
    var onAddAgain: (FoodEntry) -> Void
    var onAddFood: () -> Void

    @State private var expanded = false
    @State private var dragOffset: CGFloat = 0
    @GestureState private var dragTranslation: CGFloat = 0
    private let actionWidth: CGFloat = 84
    private let cornerRadius: CGFloat = 20

    private var mealColors: [Color] {
        switch meal {
        case .breakfast: return [.orange, .red]
        case .lunch:     return [.yellow, .orange]
        case .snacks:    return [.green, .mint]
        case .dinner:    return [.indigo, .purple]
        }
    }

    private var displayOffset: CGFloat {
        min(max(dragOffset + dragTranslation, 0), actionWidth)
    }

    var body: some View {
        ZStack(alignment: .leading) {
            // Reveal layer — exact same shape as the card
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(LinearGradient(colors: [.blue, .cyan], startPoint: .leading, endPoint: .trailing))
                .overlay(alignment: .leading) {
                    Button {
                        onCopyYesterday()
                        withAnimation(.spring(response: 0.3, dampingFraction: 1.0)) { dragOffset = 0 }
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
                    .buttonStyle(.fluid)
                }

            cardBody
                .offset(x: displayOffset)
                // ─────────────────────────────────────────────────────────────
                // SCROLL FIX: Use exclusive .gesture() with minimumDistance:30.
                // By the time 30 pt of movement occurs, UIScrollView's built-in
                // UIKit pan recognizer has already claimed any vertical gesture
                // and will cancel ours before it activates. The 2.5× angle
                // guard ensures only clearly horizontal swipes ever succeed.
                // ─────────────────────────────────────────────────────────────
                .gesture(
                    DragGesture(minimumDistance: 30, coordinateSpace: .local)
                        .updating($dragTranslation) { value, state, _ in
                            let tx = value.translation.width
                            let ty = value.translation.height
                            guard tx > 0, abs(tx) > abs(ty) * 2.5 else { return }
                            state = tx
                        }
                        .onEnded { value in
                            let tx = value.translation.width
                            let ty = value.translation.height
                            guard tx > 0, abs(tx) > abs(ty) * 2.5 else { return }
                            let proposed = dragOffset + tx
                            withAnimation(.spring(response: 0.3, dampingFraction: 1.0)) {
                                dragOffset = proposed > actionWidth / 2 ? actionWidth : 0
                            }
                        }
                )
        }
    }

    private var cardBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            // ── Header row ──
            // Use onTapGesture instead of Button so there is NO press-delay
            // competing with the ScrollView's vertical pan recognition.
            HStack(spacing: 12) {
                HealthBadge(icon: meal.icon, colors: mealColors, size: 36, iconSize: 15)

                Text(meal.rawValue)
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()

                Button {
                    onAddFood()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(
                            Color.white.opacity(0.12),
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                }
                .buttonStyle(.fluid)

                Text(entries.isEmpty ? "—" : "\(Int(calories)) cal")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.leading, 6)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textTertiary)
                    .rotationEffect(.degrees(expanded ? 90 : 0))
            }
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.spring(response: 0.3, dampingFraction: 1.0)) { expanded.toggle() }
            }
            .padding(16)

            // ── Body ──
            if entries.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("No Data")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("Swipe right to copy yesterday")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textTertiary)
                }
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
                        EntryRow(
                            entry: entry,
                            onDelete: { onDelete(entry) },
                            onAddAgain: { onAddAgain(entry) }
                        )
                        if entry != entries.last {
                            Divider().overlay(Theme.border).padding(.leading, 16)
                        }
                    }
                }
                .padding(.bottom, 8)
            }
        }
        .healthCard(radius: cornerRadius)
    }
}

// MARK: - Entry Row

private struct EntryRow: View {
    let entry: FoodEntry
    var onDelete: () -> Void
    var onAddAgain: () -> Void
    @State private var showingDeleteConfirm = false

    var body: some View {
        HStack {
            NavigationLink(value: entry) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.name)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white)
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
            Button { onAddAgain() } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.body)
                    .foregroundStyle(.orange)
            }
            .buttonStyle(.fluid)

            Button { showingDeleteConfirm = true } label: {
                Image(systemName: "trash")
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
            }
            .buttonStyle(.fluid)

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

// MARK: - Water Card

private struct WaterCard: View {
    @EnvironmentObject var store: NutritionStore
    private let step: Double = 250

    var body: some View {
        HStack(spacing: 14) {
            HealthBadge(icon: "drop.fill", colors: [HealthRingColors.water, .blue], size: 36, iconSize: 15)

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
                        Capsule().fill(Color.white.opacity(0.08))
                        Capsule().fill(HealthRingColors.water)
                            .frame(width: geo.size.width * min(store.today.water / max(store.goal.water, 1), 1))
                            .animation(.spring(response: 0.4, dampingFraction: 1.0), value: store.today.water)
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
                .buttonStyle(.fluid)

                Button {
                    Task { await store.setWater(store.today.water + step) }
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(HealthRingColors.water)
                }
                .buttonStyle(.fluid)
            }
            .font(.title3)
        }
        .padding(16)
        .healthCard()
    }
}

#Preview {
    HomeView()
        .environmentObject(NutritionStore())
        .environmentObject(WorkoutStore())
}
