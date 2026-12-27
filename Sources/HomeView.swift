import SwiftUI
import Charts
import CoreMotion

// MARK: - Daily Body Weight Entry & Lightweight Persistence Store

struct DailyWeightEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var dateString: String // "yyyy-MM-dd"
    var date: Date
    var weightKg: Double
}

@MainActor
final class BodyWeightStore: ObservableObject {
    static let shared = BodyWeightStore()

    @Published private(set) var entries: [DailyWeightEntry] = []
    @Published private(set) var previousValueForUndo: Double? = nil

    private let storageKey = "dailyBodyWeightEntries_v1"

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    init() {
        load()
    }

    func dateKey(for date: Date = Date()) -> String {
        Self.dateFormatter.string(from: date)
    }

    var todayEntry: DailyWeightEntry? {
        let key = dateKey()
        return entries.first(where: { $0.dateString == key })
    }

    var latestEntry: DailyWeightEntry? {
        entries.first
    }

    var previousDayEntry: DailyWeightEntry? {
        let todayKey = dateKey()
        return entries.first(where: { $0.dateString != todayKey })
    }

    var displayWeight: Double {
        todayEntry?.weightKg ?? latestEntry?.weightKg ?? 70.0
    }

    var deltaFromPrevious: Double? {
        guard let current = todayEntry?.weightKg ?? latestEntry?.weightKg,
              let prev = previousDayEntry?.weightKg else { return nil }
        return current - prev
    }

    func logWeight(_ kg: Double, for date: Date = Date()) {
        let clamped = max(20.0, min(300.0, (kg * 10).rounded() / 10.0))
        let key = dateKey(for: date)
        if let existing = entries.first(where: { $0.dateString == key }) {
            previousValueForUndo = existing.weightKg
        } else {
            previousValueForUndo = nil
        }
        entries.removeAll { $0.dateString == key }
        entries.append(DailyWeightEntry(dateString: key, date: date, weightKg: clamped))
        entries.sort { $0.date > $1.date }
        save()
    }

    func undoTodayChange() {
        let key = dateKey()
        if let prev = previousValueForUndo {
            entries.removeAll { $0.dateString == key }
            entries.append(DailyWeightEntry(dateString: key, date: Date(), weightKg: prev))
            entries.sort { $0.date > $1.date }
            previousValueForUndo = nil
        } else {
            entries.removeAll { $0.dateString == key }
        }
        save()
    }

    func deleteEntry(_ entry: DailyWeightEntry) {
        entries.removeAll { $0.id == entry.id }
        save()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([DailyWeightEntry].self, from: data) else { return }
        self.entries = decoded.sorted { $0.date > $1.date }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}

// MARK: - CoreMotion Device Tilt Observer for Water Bottle Physics

@MainActor
final class BottleMotionObserver: ObservableObject {
    @Published var tiltAngleRadians: Double = 0.0
    @Published var wavePhase: Double = 0.0

    private let motionManager = CMMotionManager()
    private var timer: Timer?

    func start() {
        if motionManager.isDeviceMotionAvailable {
            motionManager.deviceMotionUpdateInterval = 1.0 / 20.0
            motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
                guard let self, let gravity = motion?.gravity else { return }
                let rawAngle = atan2(gravity.x, -gravity.y)
                let clamped = max(-.pi * 0.34, min(.pi * 0.34, rawAngle))
                let target = -clamped
                if abs(target - self.tiltAngleRadians) > 0.004 {
                    self.tiltAngleRadians += (target - self.tiltAngleRadians) * 0.25
                }
            }
        }

        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 15.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.wavePhase += 0.16
            }
        }
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
        timer?.invalidate()
        timer = nil
    }
}

// MARK: - Home Page Icon Badge (Apple Dark-Mode Grey/Black Surface)

private struct HomeIconBadge: View {
    let icon: String
    var size: CGFloat = 38
    var iconSize: CGFloat = 15

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Theme.badgeTop, Theme.badgeBottom],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                .strokeBorder(Theme.borderStrong, lineWidth: 0.8)
            Image(systemName: icon)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(Theme.textPrimary.opacity(0.92))
        }
        .frame(width: size, height: size)
    }
}

// MARK: - HomeView

struct HomeView: View {
    @EnvironmentObject var store: NutritionStore
    @EnvironmentObject var workoutStore: WorkoutStore
    @StateObject private var weightStore = BodyWeightStore.shared
    @State private var navPath = NavigationPath()
    @State private var expandedMeals: Set<MealType> = []
    @State private var openedMealDetail: MealType? = nil
    var onNavigateToLog: (MealType) -> Void = { _ in }

    var body: some View {
        NavigationStack(path: $navPath) {
            ScrollView {
                VStack(spacing: 16) {
                    HeaderRow(weightStore: weightStore)

                    SummaryRing(nutrition: store.today, goal: store.goal)

                    // Compact Daily Weight & Statistics Bar (Below Calorie Intake, Above Breakfast)
                    DailyWeightCompactBar(weightStore: weightStore)
                        .padding(.horizontal)

                    VStack(spacing: 12) {
                        ForEach(MealType.allCases) { meal in
                            MealCard(
                                meal: meal,
                                entries: store.today.entries(for: meal),
                                calories: store.today.calories(for: meal),
                                expanded: Binding(
                                    get: { expandedMeals.contains(meal) },
                                    set: { isExpanded in
                                        if isExpanded {
                                            expandedMeals.insert(meal)
                                        } else {
                                            expandedMeals.remove(meal)
                                        }
                                    }
                                ),
                                onCopyYesterday: { store.copyYesterday(meal: meal) },
                                onDelete: { entry in store.deleteEntry(entry) },
                                onAddAgain: { entry in Task { await store.addEntry(entry) } },
                                onAddFood: { onNavigateToLog(meal) }
                            )
                        }
                        WaterCard()
                    }
                    .padding(.horizontal)

                    // ── Trends & Highlights ──
                    TrendsHighlightsSection(weightStore: weightStore)
                }
                .padding(.bottom, 20)
            }
            .scrollDismissesKeyboard(.immediately)
            .background(Theme.background)
            .navigationBarHidden(true)
            .safeAreaPadding(.bottom, 100)
            .navigationDestination(for: FoodEntry.self) { entry in
                FoodDetailView(entry: entry)
            }
            .navigationDestination(for: MealType.self) { meal in
                MealDetailView(meal: meal, onAddFood: { onNavigateToLog(meal) })
                    .onAppear {
                        openedMealDetail = meal
                    }
            }
            .onChange(of: navPath.count) { _, newCount in
                if newCount == 0, let meal = openedMealDetail {
                    withAnimation(.spring(response: 0.3, dampingFraction: 1.0)) {
                        expandedMeals.remove(meal)
                    }
                    openedMealDetail = nil
                }
            }
            .task { await store.loadToday() }
        }
    }
}

// MARK: - Header (Grey/Black Apple Styling + Statistics Beside Calendar on Top Right)

private struct HeaderRow: View {
    @EnvironmentObject var store: NutritionStore
    @EnvironmentObject var workoutStore: WorkoutStore
    @ObservedObject var weightStore: BodyWeightStore

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                NavigationLink {
                    GoalSettingsView()
                } label: {
                    HomeIconBadge(icon: "slider.horizontal.3", size: 40, iconSize: 16)
                }
                .buttonStyle(.plain)

                Spacer()

                // Statistics button beside the Calendar logo on the top right
                NavigationLink {
                    HomeStatisticsHubView(weightStore: weightStore)
                        .environmentObject(store)
                        .environmentObject(workoutStore)
                } label: {
                    HomeIconBadge(icon: "chart.bar.xaxis", size: 40, iconSize: 16)
                }
                .buttonStyle(.plain)

                NavigationLink {
                    CalendarView()
                } label: {
                    HomeIconBadge(icon: "calendar", size: 40, iconSize: 16)
                }
                .buttonStyle(.plain)
            }

            Text("Today")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .tracking(-0.5)
                .foregroundStyle(Theme.textPrimary)
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }
}

// MARK: - Compact Daily Weight & Statistics Bar (Placed Below Calorie Card & Above Breakfast)

private struct DailyWeightCompactBar: View {
    @EnvironmentObject var store: NutritionStore
    @EnvironmentObject var workoutStore: WorkoutStore
    @ObservedObject var weightStore: BodyWeightStore

    @State private var isEditingWeight = false
    @State private var weightInputString = ""
    @FocusState private var isInputFocused: Bool

    private var hasLoggedToday: Bool {
        weightStore.todayEntry != nil
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                // Left: Icon + Weight readout (Tap to edit/log immediately)
                Button {
                    openInlineEditor()
                } label: {
                    HStack(spacing: 10) {
                        HomeIconBadge(icon: "scalemass.fill", size: 34, iconSize: 14)

                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 5) {
                                Text("Body Weight")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Theme.textSecondary)

                                if hasLoggedToday {
                                    Circle()
                                        .fill(Theme.textPrimary.opacity(0.75))
                                        .frame(width: 5, height: 5)
                                }
                            }

                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                if let today = weightStore.todayEntry {
                                    Text("\(String(format: "%.1f", today.weightKg)) kg")
                                        .font(.system(size: 18, weight: .bold, design: .rounded))
                                        .foregroundStyle(Theme.textPrimary)
                                } else if let latest = weightStore.latestEntry {
                                    Text("\(String(format: "%.1f", latest.weightKg)) kg")
                                        .font(.system(size: 18, weight: .bold, design: .rounded))
                                        .foregroundStyle(Theme.textPrimary.opacity(0.78))
                                    Text("Tap to log")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(Theme.textTertiary)
                                } else {
                                    Text("Tap to add weight")
                                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Theme.textPrimary)
                                }

                                if let delta = weightStore.deltaFromPrevious, abs(delta) >= 0.05 {
                                    Text(String(format: "%@%.1f kg", delta > 0 ? "+" : "", delta))
                                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Theme.textSecondary)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Theme.controlFillSubtle, in: Capsule())
                                }
                            }
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer(minLength: 4)

                // Quick 1-Tap Undo / Unmute-Edit button when logged today, or Quick '+' Log button
                if hasLoggedToday && !isEditingWeight {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            weightStore.undoTodayChange()
                        }
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(width: 30, height: 30)
                            .background(Theme.controlFillSubtle, in: Circle())
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    if isEditingWeight {
                        commitTypedWeight()
                    } else {
                        openInlineEditor()
                    }
                } label: {
                    Image(systemName: isEditingWeight ? "checkmark" : (hasLoggedToday ? "pencil" : "plus"))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(isEditingWeight ? Theme.invertedText : Theme.textPrimary)
                        .frame(width: 30, height: 30)
                        .background(
                            isEditingWeight ? Theme.invertedFill : Theme.controlFill,
                            in: Circle()
                        )
                }
                .buttonStyle(.plain)
            }

            // Compact inline weight adjuster when tapped
            if isEditingWeight {
                HStack(spacing: 10) {
                    Button {
                        nudgeWeight(by: -0.5)
                    } label: {
                        Text("-0.5")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Theme.cardAlt, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        nudgeWeight(by: -0.1)
                    } label: {
                        Text("-0.1")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Theme.cardAlt, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    HStack(spacing: 4) {
                        TextField("70.0", text: $weightInputString)
                            .keyboardType(.decimalPad)
                            .focused($isInputFocused)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 74)
                            .onSubmit { commitTypedWeight() }

                        Text("kg")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity)
                    .background(Theme.cardAlt, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Theme.borderStrong, lineWidth: 0.8)
                    )

                    Button {
                        nudgeWeight(by: 0.1)
                    } label: {
                        Text("+0.1")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Theme.cardAlt, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        nudgeWeight(by: 0.5)
                    } label: {
                        Text("+0.5")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Theme.cardAlt, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .healthCard(radius: 18)
    }

    private func openInlineEditor() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            weightInputString = String(format: "%.1f", weightStore.displayWeight)
            isEditingWeight = true
        }
    }

    private func nudgeWeight(by delta: Double) {
        let current = Double(weightInputString) ?? weightStore.displayWeight
        let updated = max(20.0, min(300.0, current + delta))
        weightInputString = String(format: "%.1f", updated)
        weightStore.logWeight(updated)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func commitTypedWeight() {
        if let val = Double(weightInputString), val > 0 {
            weightStore.logWeight(val)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        isInputFocused = false
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            isEditingWeight = false
        }
    }
}

// MARK: - Summary Ring (Apple Monochrome Grey/White Styling on Home Page)

private struct SummaryRing: View {
    let nutrition: DailyNutrition
    let goal: NutritionGoal

    private var remaining: Double { max(goal.calories - nutrition.totalCalories, 0) }
    private var progress: Double { min(nutrition.totalCalories / max(goal.calories, 1), 1) }

    var body: some View {
        HStack(spacing: 20) {
            ZStack {
                Circle()
                    .stroke(Theme.controlFillSubtle, lineWidth: 14)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        LinearGradient(
                            colors: [Theme.textPrimary.opacity(0.42), Theme.textPrimary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 14, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6, dampingFraction: 1.0), value: progress)

                VStack(spacing: 2) {
                    Text("\(Int(remaining))")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .tracking(-1)
                        .foregroundStyle(Theme.textPrimary)
                    Text("cal left")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .frame(width: 130, height: 130)

            VStack(alignment: .leading, spacing: 12) {
                MacroBar(label: "Protein", value: nutrition.totalProtein, goal: goal.protein, color: Theme.textPrimary.opacity(0.92))
                MacroBar(label: "Carbs",   value: nutrition.totalCarbs,   goal: goal.carbs,   color: Theme.textPrimary.opacity(0.60))
                MacroBar(label: "Fat",     value: nutrition.totalFat,     goal: goal.fat,     color: Theme.textPrimary.opacity(0.35))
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
                    .foregroundStyle(Theme.textPrimary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.controlFillSubtle)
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

// MARK: - Meal Card (Apple Dark-Mode Grey/Black Badges)

private struct MealCard: View {
    let meal: MealType
    let entries: [FoodEntry]
    let calories: Double
    @Binding var expanded: Bool
    var onCopyYesterday: () -> Void
    var onDelete: (FoodEntry) -> Void
    var onAddAgain: (FoodEntry) -> Void
    var onAddFood: () -> Void

    @State private var dragOffset: CGFloat = 0
    @GestureState private var dragTranslation: CGFloat = 0
    private let actionWidth: CGFloat = 84
    private let cornerRadius: CGFloat = 20

    private var displayOffset: CGFloat {
        min(max(dragOffset + dragTranslation, 0), actionWidth)
    }

    var body: some View {
        ZStack(alignment: .leading) {
            // Reveal layer — sleek dark grey/white copy action
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(white: 0.24), Color(white: 0.16)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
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
            HStack(spacing: 12) {
                HomeIconBadge(icon: meal.icon, size: 36, iconSize: 15)

                Text(meal.rawValue)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Spacer()

                if expanded {
                    NavigationLink(value: meal) {
                        Image(systemName: "chart.pie")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .frame(width: 28, height: 28)
                            .background(
                                Theme.controlFill,
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                            )
                    }
                    .buttonStyle(.fluid)
                    .accessibilityLabel("\(meal.rawValue) details")
                    .transition(.scale.combined(with: .opacity))
                }

                Button {
                    onAddFood()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .frame(width: 28, height: 28)
                        .background(
                            Theme.controlFill,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                }
                .buttonStyle(.fluid)

                Text(entries.isEmpty ? "—" : "\(Int(calories)) cal")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.leading, 6)

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 1.0)) { expanded.toggle() }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(expanded ? "Collapse \(meal.rawValue)" : "Expand \(meal.rawValue)")
            }
            .padding(16)

            // ── Body ──
            if entries.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("No Data")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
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
                            .foregroundStyle(Theme.textPrimary)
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
                    .foregroundStyle(Theme.textPrimary.opacity(0.85))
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
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 12, style: .continuous))
        .contextMenu {
            Button(role: .destructive) {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .confirmationDialog("Delete this entry?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: onDelete)
        }
    }
}

// MARK: - Water Card (ml Controls on Left + Tilt-Responsive Bottle on Right Sized to Lunch + Snacks Combined)

private struct WaterCard: View {
    @EnvironmentObject var store: NutritionStore
    @StateObject private var motion = BottleMotionObserver()

    private var fillFraction: Double {
        min(max(store.today.water / max(store.goal.water, 1), 0), 1.0)
    }

    private var percentageInt: Int {
        Int((fillFraction * 100).rounded())
    }

    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            // LEFT SIDE: ml Readout, Progress & Quick-Add Controls
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    HomeIconBadge(icon: "drop.fill", size: 36, iconSize: 15)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Water Intake")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text("\(percentageInt)% of daily goal")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }

                // Big ml counter on the left
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(Int(store.today.water))")
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                            .contentTransition(.numericText())
                        Text("ml")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Text("Goal: \(Int(store.goal.water)) ml")
                        .font(.caption)
                        .foregroundStyle(Theme.textTertiary)
                }

                Spacer(minLength: 0)

                // Quick Add / Subtract Pills
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Button {
                            adjustWater(by: 250)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "plus")
                                    .font(.system(size: 11, weight: .bold))
                                Text("250 ml")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(Theme.invertedText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(Theme.invertedFill, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            adjustWater(by: 500)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "plus")
                                    .font(.system(size: 11, weight: .bold))
                                Text("500 ml")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(Theme.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(Theme.cardAlt, in: Capsule())
                            .overlay(Capsule().strokeBorder(Theme.borderStrong, lineWidth: 0.8))
                        }
                        .buttonStyle(.plain)
                    }

                    HStack(spacing: 8) {
                        Button {
                            adjustWater(by: -250)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "minus")
                                    .font(.system(size: 10, weight: .bold))
                                Text("250 ml")
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                            }
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Theme.controlFillSubtle, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(store.today.water <= 0)

                        Spacer()
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // RIGHT SIDE: Contoured Water Bottle (Height of Lunch + Snacks Combined) With Real-Time Tilt Physics
            TiltWaterBottleView(
                fillFraction: fillFraction,
                tiltAngleRadians: motion.tiltAngleRadians,
                wavePhase: motion.wavePhase
            )
            .frame(width: 96, height: 204)
            .onTapGesture {
                adjustWater(by: 250)
            }
        }
        .padding(18)
        .frame(height: 236) // Matches the exact combined height of Lunch + Snacks cards (112 + 12 + 112)
        .healthCard(radius: 20)
        .onAppear { motion.start() }
        .onDisappear { motion.stop() }
    }

    private func adjustWater(by delta: Double) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let next = max(0, store.today.water + delta)
        withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
            Task { await store.setWater(next) }
        }
    }
}

// MARK: - Tilt-Responsive Water Bottle View & Shape

private struct TiltWaterBottleView: View {
    let fillFraction: Double
    let tiltAngleRadians: Double
    let wavePhase: Double

    var body: some View {
        ZStack {
            // Bottle glass backdrop
            WaterBottleBodyShape()
                .fill(
                    LinearGradient(
                        colors: [Color(white: 0.17), Color(white: 0.10)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            // Liquid layer inside the bottle that tilts with phone orientation
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let clampedFill = min(max(fillFraction, 0.0), 1.0)

                ZStack {
                    // Back wave layer
                    TiltedLiquidWaveShape(
                        fillFraction: clampedFill,
                        tiltAngle: tiltAngleRadians,
                        phase: wavePhase + 1.4,
                        amplitude: clampedFill > 0.01 && clampedFill < 0.99 ? 4.0 : 0.0
                    )
                    .fill(Color.white.opacity(0.24))

                    // Front primary liquid layer (clean Apple translucent silver-ice / subtle cool tone)
                    TiltedLiquidWaveShape(
                        fillFraction: clampedFill,
                        tiltAngle: tiltAngleRadians,
                        phase: wavePhase,
                        amplitude: clampedFill > 0.01 && clampedFill < 0.99 ? 3.2 : 0.0
                    )
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.78, green: 0.86, blue: 0.94).opacity(0.85),
                                Color(red: 0.46, green: 0.56, blue: 0.68).opacity(0.65)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }
                .frame(width: w, height: h)
            }
            .clipShape(WaterBottleBodyShape())

            // Bottle measurement tick marks on right glass wall
            GeometryReader { geo in
                let h = geo.size.height
                let bodyTop = h * 0.24
                let bodyBottom = h * 0.92
                let usableH = bodyBottom - bodyTop

                ForEach([0.25, 0.50, 0.75], id: \.self) { mark in
                    let y = bodyBottom - usableH * mark
                    HStack(spacing: 3) {
                        Spacer()
                        Text("\(Int(mark * 100))%")
                            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.32))
                        Rectangle()
                            .fill(Color.white.opacity(0.28))
                            .frame(width: 7, height: 1)
                    }
                    .padding(.trailing, 8)
                    .position(x: geo.size.width * 0.5, y: y)
                }
            }
            .clipShape(WaterBottleBodyShape())

            // Specular left-edge glass reflection highlight
            WaterBottleBodyShape()
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.38),
                            Color.white.opacity(0.10),
                            Color.white.opacity(0.22)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.4
                )
        }
    }
}

private struct WaterBottleBodyShape: InsettableShape {
    var insetAmount: CGFloat = 0

    func inset(by amount: CGFloat) -> some InsettableShape {
        var shape = self
        shape.insetAmount += amount
        return shape
    }

    func path(in rect: CGRect) -> Path {
        let rect = rect.insetBy(dx: insetAmount, dy: insetAmount)
        var path = Path()
        let w = rect.width
        let h = rect.height

        // Cap & neck dimensions
        let capWidth = w * 0.36
        let capLeft = (w - capWidth) * 0.5
        let capRight = capLeft + capWidth
        let capTop: CGFloat = 2
        let capBottom = h * 0.085

        let neckWidth = w * 0.30
        let neckLeft = (w - neckWidth) * 0.5
        let neckRight = neckLeft + neckWidth
        let neckBottom = h * 0.16

        let shoulderBottom = h * 0.27
        let bodyLeft = w * 0.06
        let bodyRight = w * 0.94
        let bottomRadius: CGFloat = 18

        // Start at top-left of cap
        path.move(to: CGPoint(x: capLeft + 4, y: capTop))
        path.addLine(to: CGPoint(x: capRight - 4, y: capTop))
        path.addQuadCurve(to: CGPoint(x: capRight, y: capTop + 4), control: CGPoint(x: capRight, y: capTop))
        path.addLine(to: CGPoint(x: capRight, y: capBottom))
        path.addLine(to: CGPoint(x: neckRight, y: capBottom))

        // Right neck to shoulder curve
        path.addLine(to: CGPoint(x: neckRight, y: neckBottom))
        path.addCurve(
            to: CGPoint(x: bodyRight, y: shoulderBottom),
            control1: CGPoint(x: neckRight, y: neckBottom + (shoulderBottom - neckBottom) * 0.45),
            control2: CGPoint(x: bodyRight, y: shoulderBottom - (shoulderBottom - neckBottom) * 0.45)
        )

        // Right body wall down to rounded base
        path.addLine(to: CGPoint(x: bodyRight, y: h - bottomRadius))
        path.addQuadCurve(
            to: CGPoint(x: bodyRight - bottomRadius, y: h - 2),
            control: CGPoint(x: bodyRight, y: h - 2)
        )

        // Bottom base
        path.addLine(to: CGPoint(x: bodyLeft + bottomRadius, y: h - 2))
        path.addQuadCurve(
            to: CGPoint(x: bodyLeft, y: h - bottomRadius),
            control: CGPoint(x: bodyLeft, y: h - 2)
        )

        // Left body wall up to shoulder
        path.addLine(to: CGPoint(x: bodyLeft, y: shoulderBottom))
        path.addCurve(
            to: CGPoint(x: neckLeft, y: neckBottom),
            control1: CGPoint(x: bodyLeft, y: shoulderBottom - (shoulderBottom - neckBottom) * 0.45),
            control2: CGPoint(x: neckLeft, y: neckBottom + (shoulderBottom - neckBottom) * 0.45)
        )

        // Left neck up to cap
        path.addLine(to: CGPoint(x: neckLeft, y: capBottom))
        path.addLine(to: CGPoint(x: capLeft, y: capBottom))
        path.addLine(to: CGPoint(x: capLeft, y: capTop + 4))
        path.addQuadCurve(to: CGPoint(x: capLeft + 4, y: capTop), control: CGPoint(x: capLeft, y: capTop))
        path.closeSubpath()

        return path
    }
}

private struct TiltedLiquidWaveShape: Shape {
    var fillFraction: Double
    var tiltAngle: Double
    var phase: Double
    var amplitude: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(fillFraction, tiltAngle) }
        set {
            fillFraction = newValue.first
            tiltAngle = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard fillFraction > 0.002 else { return path }

        let w = rect.width
        let h = rect.height
        let bodyTop = h * 0.08
        let bodyBottom = h * 0.98
        let usableHeight = bodyBottom - bodyTop
        let baseSurfaceY = bodyBottom - usableHeight * fillFraction
        let centerX = w * 0.5
        let slope = tan(tiltAngle)

        // Extend beyond left/right bounds so rotating/tilting never leaves corner gaps
        let startX = -w * 0.6
        let endX = w * 1.6
        let steps = 32
        let dx = (endX - startX) / Double(steps)

        let firstY = baseSurfaceY + (startX - centerX) * slope + sin(phase) * amplitude
        path.move(to: CGPoint(x: startX, y: h * 1.5))
        path.addLine(to: CGPoint(x: startX, y: firstY))

        for i in 1...steps {
            let x = startX + Double(i) * dx
            let normalizedX = (x - startX) / (endX - startX)
            let waveY = sin(normalizedX * .pi * 2.5 + phase) * amplitude
            let tiltedY = baseSurfaceY + (x - centerX) * slope + waveY
            path.addLine(to: CGPoint(x: x, y: tiltedY))
        }

        path.addLine(to: CGPoint(x: endX, y: h * 1.5))
        path.closeSubpath()
        return path
    }
}

// MARK: - Home Statistics Hub View (Opened from Top-Right Stats Button & Weight Bar Stats Button)

private struct HomeStatisticsHubView: View {
    @EnvironmentObject var store: NutritionStore
    @EnvironmentObject var workoutStore: WorkoutStore
    @ObservedObject var weightStore: BodyWeightStore

    @State private var newWeightText: String = ""

    private var sortedChronological: [DailyWeightEntry] {
        weightStore.entries.sorted { $0.date < $1.date }.suffix(30)
    }

    private var minWeight: Double {
        (sortedChronological.map(\.weightKg).min() ?? 65.0) - 1.5
    }

    private var maxWeight: Double {
        (sortedChronological.map(\.weightKg).max() ?? 75.0) + 1.5
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // 1. Body Weight Trend Card
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        HomeIconBadge(icon: "scalemass.fill", size: 36, iconSize: 15)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Body Weight Trend")
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                            Text("\(weightStore.entries.count) logged day\(weightStore.entries.count == 1 ? "" : "s")")
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                        if let latest = weightStore.latestEntry {
                            Text("\(String(format: "%.1f", latest.weightKg)) kg")
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.textPrimary)
                        }
                    }

                    if sortedChronological.isEmpty {
                        Text("Log your daily weight from the Home tab or below to track your progress curve.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.vertical, 12)
                    } else {
                        Chart(sortedChronological) { item in
                            AreaMark(
                                x: .value("Date", item.date),
                                yStart: .value("Min", minWeight),
                                yEnd: .value("Weight", item.weightKg)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Theme.textPrimary.opacity(0.22), Color.clear],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )

                            LineMark(
                                x: .value("Date", item.date),
                                y: .value("Weight", item.weightKg)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(Theme.textPrimary)
                            .lineStyle(StrokeStyle(lineWidth: 2.2))

                            PointMark(
                                x: .value("Date", item.date),
                                y: .value("Weight", item.weightKg)
                            )
                            .foregroundStyle(Theme.textPrimary)
                        }
                        .chartYScale(domain: minWeight...maxWeight)
                        .frame(height: 170)
                    }

                    // Quick log row inside Stats page
                    HStack(spacing: 10) {
                        TextField("Log today's weight (kg)...", text: $newWeightText)
                            .keyboardType(.decimalPad)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Theme.cardAlt, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        Button {
                            if let val = Double(newWeightText), val > 0 {
                                weightStore.logWeight(val)
                                newWeightText = ""
                                UINotificationFeedbackGenerator().notificationOccurred(.success)
                            }
                        } label: {
                            Text("Save")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.invertedText)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(Theme.invertedFill, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(18)
                .healthCard(radius: 20)

                // 2. Link to All Nutrition & Workout Trends
                NavigationLink {
                    AllTrendsView()
                        .environmentObject(store)
                        .environmentObject(workoutStore)
                } label: {
                    HStack(spacing: 12) {
                        HomeIconBadge(icon: "chart.xyaxis.line", size: 36, iconSize: 15)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("All Gym & Nutrition Trends")
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                            Text("Calories, workouts, volume & hydration")
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textTertiary)
                    }
                    .padding(16)
                    .healthCard(radius: 18)
                }
                .buttonStyle(.plain)

                // 3. Recent Weight History List
                if !weightStore.entries.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Weight History")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)

                        VStack(spacing: 0) {
                            ForEach(Array(weightStore.entries.prefix(14).enumerated()), id: \.element.id) { idx, entry in
                                HStack {
                                    Text(entry.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.textSecondary)
                                    Spacer()
                                    Text("\(String(format: "%.1f", entry.weightKg)) kg")
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundStyle(Theme.textPrimary)
                                    Button {
                                        withAnimation {
                                            weightStore.deleteEntry(entry)
                                        }
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.caption)
                                            .foregroundStyle(Theme.textTertiary)
                                            .padding(.leading, 10)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)

                                if idx < min(weightStore.entries.count, 14) - 1 {
                                    Divider().overlay(Theme.border).padding(.leading, 16)
                                }
                            }
                        }
                        .healthCard(radius: 16)
                    }
                }
            }
            .padding()
            .padding(.bottom, 60)
        }
        .background(Theme.background)
        .navigationTitle("Statistics")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Trends & Highlights Section (Apple Dark-Mode Grey/White Styling)

private struct TrendsHighlightsSection: View {
    @EnvironmentObject var store: NutritionStore
    @EnvironmentObject var workoutStore: WorkoutStore
    @ObservedObject var weightStore: BodyWeightStore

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
                    HomeIconBadge(icon: "chart.xyaxis.line", size: 34, iconSize: 14)
                    Text("Show All Gym Trends")
                        .font(.body.weight(.medium))
                        .foregroundStyle(Theme.textPrimary)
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
                .foregroundStyle(Theme.textPrimary)

            let calThisYear = store.yearlyAverageDailyCalories(year: currentYear)
            let calLastYear = store.yearlyAverageDailyCalories(year: currentYear - 1)
            let calAvg7 = store.averageDailyCalories(days: 7)

            // ── Calorie Highlight ──
            HighlightCard(
                icon: "flame.fill",
                title: "Calorie Intake",
                description: highlightDescription(
                    label: "calorie intake",
                    avg7: calAvg7,
                    unit: "kcal",
                    avgThisYear: calThisYear,
                    avgLastYear: calLastYear
                ),
                currentYearValue: Int(calThisYear),
                lastYearValue: Int(calLastYear),
                unit: "kcal/day",
                accentColor: Theme.textPrimary.opacity(0.88),
                currentYear: currentYear,
                destination: CalorieTrendDetailView()
                    .environmentObject(store)
            )

            let exThisYear = workoutStore.yearlyAverageMonthlySessions(year: currentYear)
            let exLastYear = workoutStore.yearlyAverageMonthlySessions(year: currentYear - 1)
            let exAvg7 = workoutStore.averageWeeklySessions(days: 7)

            // ── Exercise Highlight ──
            HighlightCard(
                icon: "figure.strengthtraining.traditional",
                title: "Workout Sessions",
                description: highlightDescription(
                    label: "workout sessions",
                    avg7: exAvg7,
                    unit: "sessions/week",
                    avgThisYear: exThisYear,
                    avgLastYear: exLastYear
                ),
                currentYearValue: Int(exThisYear),
                lastYearValue: Int(exLastYear),
                unit: "sessions/mo",
                accentColor: Theme.textPrimary.opacity(0.70),
                currentYear: currentYear,
                destination: ExerciseTrendDetailView()
                    .environmentObject(workoutStore)
            )

            let waterThisYear = store.yearlyAverageDailyWater(year: currentYear)
            let waterLastYear = store.yearlyAverageDailyWater(year: currentYear - 1)
            let waterAvg7 = store.averageDailyWater(days: 7)

            // ── Water Highlight ──
            HighlightCard(
                icon: "drop.fill",
                title: "Water Intake",
                description: highlightDescription(
                    label: "water intake",
                    avg7: waterAvg7,
                    unit: "ml",
                    avgThisYear: waterThisYear,
                    avgLastYear: waterLastYear
                ),
                currentYearValue: Int(waterThisYear),
                lastYearValue: Int(waterLastYear),
                unit: "ml/day",
                accentColor: Theme.textPrimary.opacity(0.55),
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
                HStack(spacing: 6) {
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
                    YearBar(
                        value: currentYearValue,
                        unit: unit,
                        year: currentYear,
                        color: accentColor,
                        maxValue: max(currentYearValue, lastYearValue),
                        isCurrent: true
                    )

                    YearBar(
                        value: lastYearValue,
                        unit: unit,
                        year: currentYear - 1,
                        color: Theme.controlFillStrong,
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
                            .foregroundStyle(isCurrent ? Theme.invertedText : Theme.textPrimary)
                            .padding(.leading, 8)
                    }
            }
            .frame(height: 28)
        }
    }
}

#Preview {
    HomeView()
        .environmentObject(NutritionStore())
        .environmentObject(WorkoutStore())
}
