import SwiftUI
import Charts

struct ReportsView: View {
    @EnvironmentObject var nutritionStore: NutritionStore
    @EnvironmentObject var workoutStore: WorkoutStore

    @State private var reportType: ReportType = .nutrition
    @State private var selectedNutritionDay: String?
    @State private var selectedExercise: String = ""
    @State private var timeGrouping: TimeGrouping = .session

    enum ReportType: String, CaseIterable, Identifiable {
        case nutrition = "Nutrition"
        case sessions  = "Sessions"
        case workouts  = "Exercises"
        var id: String { rawValue }
    }

    enum TimeGrouping: String, CaseIterable, Identifiable {
        case session = "By Session"
        case weekly  = "Weekly"
        var id: String { rawValue }
    }

    private var allExercises: [String] {
        Array(Set(workoutStore.entries.map { $0.exerciseName })).sorted()
    }

    private var allSplits: [String] {
        Array(Set(workoutStore.entries.map { $0.bodyPart })).sorted()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Picker("Report Type", selection: $reportType) {
                        ForEach(ReportType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    if reportType == .nutrition {
                        nutritionReport
                    } else if reportType == .sessions {
                        sessionsReport
                    } else {
                        workoutsReport
                    }
                }
                .padding(.vertical)
                .safeAreaPadding(.bottom, 100)
            }
            .background(
                AmbientCanvasBackground(
                    primaryColor: reportType == .nutrition ? HealthRingColors.calories : HealthRingColors.protein,
                    secondaryColor: HealthRingColors.carbs,
                    intensity: 0.16
                )
            )
            .navigationTitle("Trends")
        }
        .onAppear {
            if selectedExercise.isEmpty, let first = allExercises.first {
                selectedExercise = first
            }
        }
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: Nutrition Report
    // ─────────────────────────────────────────────────────────────

    private var nutritionReport: some View {
        let chartData = last7DaysNutrition()
        let avg = chartData.reduce(0) { $0 + $1.calories } / 7.0

        return VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    HealthBadge(icon: "flame.fill", colors: [HealthRingColors.calories, HealthRingColors.caloriesSecondary], size: 36, iconSize: 15)
                    Text("Calories — Last 7 Days")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        Text("\(Int(avg))")
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                        Text("kcal avg")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Text("daily average over the past week")
                        .font(.caption)
                        .foregroundStyle(Theme.textTertiary)
                }

                Chart(chartData, id: \.day) { data in
                    BarMark(
                        x: .value("Day", data.day),
                        y: .value("Calories", data.calories),
                        width: .ratio(0.5)
                    )
                    .foregroundStyle(
                        selectedNutritionDay == data.day
                            ? HealthRingColors.calories
                            : HealthRingColors.calories.opacity(0.45)
                    )
                    .cornerRadius(6)
                }
                .frame(height: 160)
                .chartXSelection(value: $selectedNutritionDay)
                .chartYAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(Theme.border)
                        AxisValueLabel()
                            .font(.system(size: 10, design: .rounded))
                            .foregroundStyle(Theme.textTertiary)
                    }
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .font(.system(size: 10, design: .rounded))
                            .foregroundStyle(Theme.textTertiary)
                    }
                }
                .chartPlotStyle { plot in
                    plot.background(Color.clear)
                }

                if let selected = selectedNutritionDay,
                   let stats = chartData.first(where: { $0.day == selected }) {
                    VStack(spacing: 10) {
                        HStack {
                            Text("Day Breakdown — \(selected)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                        }
                        HStack(spacing: 0) {
                            MacroDetailCell(label: "Calories", value: "\(Int(stats.calories))",
                                           color: HealthRingColors.calories)
                            Divider().frame(height: 28)
                                .overlay(Theme.border)
                            MacroDetailCell(label: "Protein", value: "\(Int(stats.protein))g",
                                           color: HealthRingColors.protein)
                            Divider().frame(height: 28)
                                .overlay(Theme.border)
                            MacroDetailCell(label: "Carbs",   value: "\(Int(stats.carbs))g",
                                           color: HealthRingColors.carbs)
                            Divider().frame(height: 28)
                                .overlay(Theme.border)
                            MacroDetailCell(label: "Fat",     value: "\(Int(stats.fat))g",
                                           color: HealthRingColors.fat)
                        }
                    }
                    .padding(12)
                    .background(Theme.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Theme.border, lineWidth: 1)
                    )
                }
            }
            .padding(18)
            .healthCard()
            .padding(.horizontal)
        }
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: Sessions Report
    // ─────────────────────────────────────────────────────────────

    private var sessionsReport: some View {
        let grouped = groupSessionsByDay()

        return VStack(spacing: 16) {
            if grouped.isEmpty {
                Text("No sessions logged yet.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .padding()
            } else {
                ForEach(grouped.sorted(by: { $0.key > $1.key }), id: \.key) { date, entries in
                    let recordedDuration = workoutStore.recordedSessions
                        .first(where: { Calendar.current.isDate($0.startDate, inSameDayAs: date) })?
                        .formattedDuration
                    SessionSummaryCard(date: date, entries: entries, recordedDuration: recordedDuration)
                }
                .padding(.horizontal)
            }
        }
    }

    private func groupSessionsByDay() -> [Date: [WorkoutLogEntry]] {
        var groups: [Date: [WorkoutLogEntry]] = [:]
        for entry in workoutStore.entries {
            let start = Calendar.current.startOfDay(for: entry.date)
            groups[start, default: []].append(entry)
        }
        return groups
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: Workouts Report
    // ─────────────────────────────────────────────────────────────

    private var workoutsReport: some View {
        let activeMuscleForSelectedExercise = MuscleGroup.resolve(from: "", exerciseName: selectedExercise)

        return VStack(spacing: 16) {
            if allSplits.isEmpty {
                Text("Log a workout to see statistics.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .padding()
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Muscle Groups Overview")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Text("Tap a card to filter chart")
                            .font(.caption2)
                            .foregroundStyle(Theme.textTertiary)
                    }
                    .padding(.horizontal)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(allSplits, id: \.self) { split in
                                let splitEntries = workoutStore.entries.filter { $0.bodyPart == split }
                                let isSelectedSplit = MuscleGroup.resolve(from: split) == activeMuscleForSelectedExercise
                                Button {
                                    if let topExercise = splitEntries.first?.exerciseName {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                                            selectedExercise = topExercise
                                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                        }
                                    }
                                } label: {
                                    SplitCard(
                                        split: split,
                                        entries: splitEntries,
                                        isSelected: isSelectedSplit
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }

            if !allExercises.isEmpty {
                let selectedMuscle = activeMuscleForSelectedExercise
                let lineAccent = selectedMuscle.primaryColor

                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        HealthBadge(icon: "chart.xyaxis.line", colors: selectedMuscle.tileGradient, size: 36, iconSize: 15)
                        Text("Exercise Trends")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Picker("Exercise", selection: $selectedExercise) {
                            ForEach(allExercises, id: \.self) { ex in
                                Text(ex).tag(ex)
                            }
                        }
                        .tint(lineAccent)
                    }

                    Picker("Grouping", selection: $timeGrouping) {
                        ForEach(TimeGrouping.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    let trends = exerciseTrends(for: selectedExercise, grouping: timeGrouping)

                    if trends.isEmpty {
                        Text("No data available.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Circle().fill(lineAccent).frame(width: 8, height: 8)
                                Text("Max Weight")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.textSecondary)
                                Spacer()
                                if let last = trends.last {
                                    HStack(alignment: .lastTextBaseline, spacing: 3) {
                                        Text("\(Int(last.maxWeight))")
                                            .font(.system(size: 22, weight: .bold, design: .rounded))
                                            .foregroundStyle(Theme.textPrimary)
                                        Text("kg")
                                            .font(.caption)
                                            .foregroundStyle(Theme.textSecondary)
                                    }
                                }
                            }

                            Chart(trends, id: \.label) { data in
                                LineMark(
                                    x: .value("Time", data.label),
                                    y: .value("Weight", data.maxWeight)
                                )
                                .interpolationMethod(.catmullRom)
                                .foregroundStyle(lineAccent)
                                .lineStyle(StrokeStyle(lineWidth: 2.5))
                                .symbol {
                                    Circle()
                                        .fill(lineAccent)
                                        .frame(width: 7, height: 7)
                                        .overlay(Circle().strokeBorder(.black, lineWidth: 1.5))
                                }
                            }
                            .frame(height: 120)
                            .chartYAxis {
                                AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                        .foregroundStyle(Theme.border)
                                    AxisValueLabel()
                                        .font(.system(size: 9, design: .rounded))
                                        .foregroundStyle(Theme.textTertiary)
                                }
                            }
                            .chartXAxis {
                                AxisMarks { _ in
                                    AxisValueLabel()
                                        .font(.system(size: 9, design: .rounded))
                                        .foregroundStyle(Theme.textTertiary)
                                }
                            }
                            .chartPlotStyle { plot in plot.background(Color.clear) }
                        }

                        if timeGrouping == .weekly {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Circle().fill(HealthRingColors.protein).frame(width: 8, height: 8)
                                    Text("Volume")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(Theme.textSecondary)
                                    Spacer()
                                    if let last = trends.last {
                                        HStack(alignment: .lastTextBaseline, spacing: 3) {
                                            Text("\(Int(last.volume))")
                                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                                .foregroundStyle(Theme.textPrimary)
                                            Text("kg vol")
                                                .font(.caption)
                                                .foregroundStyle(Theme.textSecondary)
                                        }
                                    }
                                }

                                Chart(trends, id: \.label) { data in
                                    AreaMark(
                                        x: .value("Time", data.label),
                                        y: .value("Volume", data.volume)
                                    )
                                    .interpolationMethod(.catmullRom)
                                    .foregroundStyle(HealthRingColors.protein.opacity(0.14))

                                    LineMark(
                                        x: .value("Time", data.label),
                                        y: .value("Volume", data.volume)
                                    )
                                    .interpolationMethod(.catmullRom)
                                    .foregroundStyle(HealthRingColors.protein)
                                    .lineStyle(StrokeStyle(lineWidth: 2))
                                    .symbol {
                                        Circle()
                                            .fill(HealthRingColors.protein)
                                            .frame(width: 6, height: 6)
                                            .overlay(Circle().strokeBorder(.black, lineWidth: 1.5))
                                    }
                                }
                                .frame(height: 120)
                                .chartYAxis {
                                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                            .foregroundStyle(Theme.border)
                                        AxisValueLabel()
                                            .font(.system(size: 9, design: .rounded))
                                            .foregroundStyle(Theme.textTertiary)
                                    }
                                }
                                .chartXAxis {
                                    AxisMarks { _ in
                                        AxisValueLabel()
                                            .font(.system(size: 9, design: .rounded))
                                            .foregroundStyle(Theme.textTertiary)
                                    }
                                }
                                .chartPlotStyle { plot in plot.background(Color.clear) }
                            }
                        }
                    }
                }
                .padding(18)
                .healthCard()
                .padding(.horizontal)
            }
        }
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: Data Helpers
    // ─────────────────────────────────────────────────────────────

    private func last7DaysNutrition() -> [(day: String, calories: Double, protein: Double, carbs: Double, fat: Double)] {
        let calendar = Calendar.current
        var result: [(day: String, calories: Double, protein: Double, carbs: Double, fat: Double)] = []
        for i in (0..<7).reversed() {
            let date = calendar.date(byAdding: .day, value: -i, to: Date())!
            let dayStr = Formatter.dayOfWeek.string(from: date)
            let daily = nutritionStore.dailyNutrition(for: date)
            result.append((
                day: dayStr,
                calories: daily.totalCalories,
                protein: daily.totalProtein,
                carbs: daily.totalCarbs,
                fat: daily.totalFat
            ))
        }
        return result
    }

    private func exerciseTrends(
        for exercise: String,
        grouping: TimeGrouping
    ) -> [(label: String, maxWeight: Double, volume: Double)] {
        let entries = workoutStore.entries
            .filter { $0.exerciseName == exercise }
            .sorted { $0.date < $1.date }
        guard !entries.isEmpty else { return [] }

        var result: [(label: String, maxWeight: Double, volume: Double)] = []

        switch grouping {
        case .session:
            for entry in entries.suffix(10) {
                let maxWt = entry.sets.map { $0.weight }.max() ?? 0
                let vol   = entry.sets.reduce(0.0) { $0 + ($1.weight * Double($1.reps)) }
                result.append((Formatter.shortDate.string(from: entry.date), maxWt, vol))
            }
        case .weekly:
            let calendar = Calendar.current
            var weeklyBuckets: [Date: [WorkoutLogEntry]] = [:]
            for entry in entries {
                let comps = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: entry.date)
                guard let weekDate = calendar.date(from: comps) else { continue }
                weeklyBuckets[weekDate, default: []].append(entry)
            }
            for week in weeklyBuckets.keys.sorted().suffix(10) {
                let wEntries = weeklyBuckets[week]!
                let maxWt = wEntries.flatMap { $0.sets }.map { $0.weight }.max() ?? 0
                let vol   = wEntries.reduce(0.0) { acc, e in
                    acc + e.sets.reduce(0.0) { $0 + ($1.weight * Double($1.reps)) }
                }
                result.append((Formatter.weekDate.string(from: week), maxWt, vol))
            }
        }
        return result
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: Sub-components
// ─────────────────────────────────────────────────────────────

private struct SplitCard: View {
    let split: String
    let entries: [WorkoutLogEntry]
    var isSelected: Bool = false

    private var muscle: MuscleGroup { MuscleGroup.resolve(from: split) }
    private var colors: [Color] { muscle.tileGradient }

    private var totalVol: Double {
        entries.reduce(0.0) { acc, entry in
            acc + entry.sets.reduce(0.0) { $0 + ($1.weight * Double($1.reps)) }
        }
    }

    private var sessionCount: Int {
        Set(entries.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HealthBadge(icon: muscle.icon, colors: colors, size: 44, iconSize: 18)

            Text(split)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)

            VStack(alignment: .leading, spacing: 3) {
                Text("Total Volume")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                HStack(alignment: .lastTextBaseline, spacing: 2) {
                    Text("\(Int(totalVol))")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(muscle.primaryColor)
                    Text("kg")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Sessions")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                Text("\(sessionCount)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
            }
        }
        .padding(16)
        .frame(width: 150, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(isSelected ? muscle.primaryColor.opacity(0.75) : Theme.border, lineWidth: isSelected ? 1.5 : 1)
        )
    }
}

private struct MacroDetailCell: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Theme.textTertiary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct Formatter {
    static let dayOfWeek: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "E"; return f
    }()
    static let shortDate: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMM d"; return f
    }()
    static let weekDate: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "'W'w"; return f
    }()
}

// ─────────────────────────────────────────────────────────────
// MARK: Session Summary Card
// ─────────────────────────────────────────────────────────────

struct SessionSummaryCard: View {
    let date: Date
    let entries: [WorkoutLogEntry]
    var recordedDuration: String? = nil

    private var totalVolume: Double {
        entries.reduce(0) { total, entry in
            total + entry.sets.reduce(0) { $0 + ($1.weight * Double($1.reps)) }
        }
    }

    private var totalSets: Int {
        entries.reduce(0) { $0 + $1.sets.count }
    }

    private var musclesHit: [String] {
        Array(Set(entries.map { $0.bodyPart })).sorted()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(date.formatted(.dateTime.weekday(.wide)))
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.textSecondary)
                            .textCase(.uppercase)

                        if let recordedDuration {
                            HStack(spacing: 4) {
                                Image(systemName: "stopwatch.fill")
                                    .font(.system(size: 10))
                                Text(recordedDuration)
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(HealthRingColors.protein)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(HealthRingColors.protein.opacity(0.14), in: Capsule())
                        }
                    }

                    Text(date.formatted(.dateTime.day().month(.wide).year()))
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("TOTAL VOLUME")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.textTertiary)

                    HStack(alignment: .lastTextBaseline, spacing: 2) {
                        Text("\(Int(totalVolume))")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundStyle(HealthRingColors.protein)
                        Text("kg")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }

            Divider().background(Theme.border)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("MUSCLES HIT")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.textTertiary)
                    Text(musclesHit.joined(separator: ", "))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.textPrimary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("EXERCISES")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.textTertiary)
                    Text("\(entries.count)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.textPrimary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("SETS")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.textTertiary)
                    Text("\(totalSets)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.textPrimary)
                }
            }

            VStack(spacing: 8) {
                ForEach(entries) { entry in
                    HStack {
                        Circle()
                            .fill(entry.primaryMuscle.primaryColor)
                            .frame(width: 6, height: 6)
                        Text(entry.exerciseName)
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.textSecondary)
                        Spacer()
                        let bestSet = entry.topSet
                        if let best = bestSet {
                            Text("\(Int(best.weight))kg × \(best.reps)")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.textPrimary)
                        } else {
                            Text("\(entry.sets.count) sets")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.textTertiary)
                        }
                    }
                }
            }
            .padding(12)
            .background(Theme.controlFillSubtle, in: RoundedRectangle(cornerRadius: 12))
        }
        .padding(20)
        .healthCard(radius: 20)
    }
}
