import SwiftUI
import Charts

// Force file refresh for Xcode

// MARK: - Calorie Trend Detail View

struct CalorieTrendDetailView: View {
    @EnvironmentObject var store: NutritionStore
    @State private var selectedPeriod: TrendPeriod = .year
    @State private var selectedMonth: String?

    private var currentYear: Int { Calendar.current.component(.year, from: Date()) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Period picker
                periodPicker

                // Daily average hero
                let avg = store.yearlyAverageDailyCalories(year: currentYear)
                VStack(alignment: .leading, spacing: 2) {
                    Text("DAILY AVERAGE")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                        .tracking(0.5)

                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        Text("\(Int(avg))")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                        Text("kcal")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }

                    Text("\(currentYear)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                // Monthly bar chart
                let data = store.monthlyCalories(year: currentYear)
                let maxVal = data.map(\.value).max() ?? 1

                Chart(data) { point in
                    BarMark(
                        x: .value("Month", point.shortName),
                        y: .value("Calories", point.value),
                        width: .ratio(0.55)
                    )
                    .foregroundStyle(HealthRingColors.calories)
                    .cornerRadius(5)
                }
                .frame(height: 200)
                .chartYScale(domain: 0...max(maxVal * 1.1, 100))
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
                .chartPlotStyle { plot in plot.background(Color.clear) }
                .chartXSelection(value: $selectedMonth)
                .chartOverlay { proxy in
                    GeometryReader { geometry in
                        ZStack(alignment: .top) {
                            Rectangle().fill(Color.clear).contentShape(Rectangle())
                                .gesture(
                                    DragGesture(minimumDistance: 0)
                                        .onChanged { value in
                                            let x = value.location.x - geometry[proxy.plotFrame!].origin.x
                                            if let month: String = proxy.value(atX: x) {
                                                selectedMonth = month
                                            }
                                        }
                                        .onEnded { _ in selectedMonth = nil }
                                )
                            
                            if let selectedMonth, let point = data.first(where: { $0.shortName == selectedMonth }) {
                                if let xPos = proxy.position(forX: selectedMonth) {
                                    VStack(alignment: .center, spacing: 0) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("DAILY AVERAGE")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(Theme.textTertiary)
                                            HStack(alignment: .lastTextBaseline, spacing: 4) {
                                                Text("\(Int(point.value))")
                                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                                    .foregroundStyle(Theme.textPrimary)
                                                Text("kcal")
                                                    .font(.system(size: 14))
                                                    .foregroundStyle(Theme.textSecondary)
                                            }
                                            Text("\(point.fullName) \(currentYear)")
                                                .font(.system(size: 12))
                                                .foregroundStyle(Theme.textSecondary)
                                        }
                                        .padding(10)
                                        .background(Theme.cardAlt, in: RoundedRectangle(cornerRadius: 10))
                                        .shadow(color: .black.opacity(0.3), radius: 5, y: 2)
                                        
                                        Rectangle()
                                            .fill(Theme.textTertiary)
                                            .frame(width: 1)
                                            .frame(maxHeight: .infinity)
                                    }
                                    .position(x: xPos, y: geometry[proxy.plotFrame!].height / 2)
                                    // ensure tooltip stays on screen
                                    .offset(y: -geometry[proxy.plotFrame!].height / 2 - 20)
                                }
                            }
                        }
                    }
                }

                // Trend badge
                trendBadge

                // Highlights section
                highlightsSection
            }
            .padding()
            .padding(.bottom, 40)
        }
        .background(
            ZStack {
                Theme.background
                VStack {
                    LinearGradient(
                        colors: [HealthRingColors.calories.opacity(0.35), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 300)
                    Spacer()
                }
            }
            .ignoresSafeArea()
        )
        .navigationTitle("Calories")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var periodPicker: some View {
        HStack(spacing: 0) {
            ForEach(TrendPeriod.allCases, id: \.self) { period in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 1.0)) {
                        selectedPeriod = period
                    }
                } label: {
                    Text(period.rawValue)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(selectedPeriod == period ? Theme.textPrimary : Theme.textTertiary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            selectedPeriod == period
                                ? Theme.controlFill
                                : Color.clear,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
    }

    private var trendBadge: some View {
        HStack {
            Text("Trend")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            let thisYear = store.yearlyAverageDailyCalories(year: currentYear)
            let lastYear = store.yearlyAverageDailyCalories(year: currentYear - 1)
            if thisYear > 0 && lastYear > 0 {
                let pct = ((thisYear - lastYear) / lastYear) * 100
                Text("\(pct >= 0 ? "+" : "")\(Int(pct))%")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(pct >= 0 ? .green : .orange)
            } else {
                Text("Unavailable")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Theme.card, in: Capsule())
    }

    private var highlightsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Highlights")
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.textPrimary)

            let limit = store.goal.calories * 7 // 7-day limit
            CumulativeProgressChart(
                data: store.last7DaysCalories(),
                limit: limit,
                color: HealthRingColors.calories,
                title: "Calorie Intake"
            )
        }
    }
}

// MARK: - Water Trend Detail View

struct WaterTrendDetailView: View {
    @EnvironmentObject var store: NutritionStore
    @State private var selectedPeriod: TrendPeriod = .year
    @State private var selectedMonth: String?

    private var currentYear: Int { Calendar.current.component(.year, from: Date()) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                periodPicker

                let avg = store.yearlyAverageDailyWater(year: currentYear)
                VStack(alignment: .leading, spacing: 2) {
                    Text("DAILY AVERAGE")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                        .tracking(0.5)

                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        Text("\(Int(avg))")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                        Text("ml")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }

                    Text("\(currentYear)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                let data = store.monthlyWater(year: currentYear)
                let maxVal = data.map(\.value).max() ?? 1

                Chart(data) { point in
                    BarMark(
                        x: .value("Month", point.shortName),
                        y: .value("Water", point.value),
                        width: .ratio(0.55)
                    )
                    .foregroundStyle(HealthRingColors.water)
                    .cornerRadius(5)
                }
                .frame(height: 200)
                .chartYScale(domain: 0...max(maxVal * 1.1, 100))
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
                .chartPlotStyle { plot in plot.background(Color.clear) }
                .chartXSelection(value: $selectedMonth)
                .chartOverlay { proxy in
                    GeometryReader { geometry in
                        ZStack(alignment: .top) {
                            Rectangle().fill(Color.clear).contentShape(Rectangle())
                                .gesture(
                                    DragGesture(minimumDistance: 0)
                                        .onChanged { value in
                                            let x = value.location.x - geometry[proxy.plotFrame!].origin.x
                                            if let month: String = proxy.value(atX: x) {
                                                selectedMonth = month
                                            }
                                        }
                                        .onEnded { _ in selectedMonth = nil }
                                )
                            
                            if let selectedMonth, let point = data.first(where: { $0.shortName == selectedMonth }) {
                                if let xPos = proxy.position(forX: selectedMonth) {
                                    VStack(alignment: .center, spacing: 0) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("DAILY AVERAGE")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(Theme.textTertiary)
                                            HStack(alignment: .lastTextBaseline, spacing: 4) {
                                                Text("\(Int(point.value))")
                                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                                    .foregroundStyle(Theme.textPrimary)
                                                Text("ml")
                                                    .font(.system(size: 14))
                                                    .foregroundStyle(Theme.textSecondary)
                                            }
                                            Text("\(point.fullName) \(currentYear)")
                                                .font(.system(size: 12))
                                                .foregroundStyle(Theme.textSecondary)
                                        }
                                        .padding(10)
                                        .background(Theme.cardAlt, in: RoundedRectangle(cornerRadius: 10))
                                        .shadow(color: .black.opacity(0.3), radius: 5, y: 2)
                                        
                                        Rectangle()
                                            .fill(Theme.textTertiary)
                                            .frame(width: 1)
                                            .frame(maxHeight: .infinity)
                                    }
                                    .position(x: xPos, y: geometry[proxy.plotFrame!].height / 2)
                                    // ensure tooltip stays on screen
                                    .offset(y: -geometry[proxy.plotFrame!].height / 2 - 20)
                                }
                            }
                        }
                    }
                }

                trendBadge

                highlightsSection
            }
            .padding()
            .padding(.bottom, 40)
        }
        .background(
            ZStack {
                Theme.background
                VStack {
                    LinearGradient(
                        colors: [HealthRingColors.water.opacity(0.3), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 300)
                    Spacer()
                }
            }
            .ignoresSafeArea()
        )
        .navigationTitle("Water Intake")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var periodPicker: some View {
        HStack(spacing: 0) {
            ForEach(TrendPeriod.allCases, id: \.self) { period in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 1.0)) {
                        selectedPeriod = period
                    }
                } label: {
                    Text(period.rawValue)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(selectedPeriod == period ? Theme.textPrimary : Theme.textTertiary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            selectedPeriod == period
                                ? Theme.controlFill
                                : Color.clear,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
    }

    private var trendBadge: some View {
        HStack {
            Text("Trend")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            let thisYear = store.yearlyAverageDailyWater(year: currentYear)
            let lastYear = store.yearlyAverageDailyWater(year: currentYear - 1)
            if thisYear > 0 && lastYear > 0 {
                let pct = ((thisYear - lastYear) / lastYear) * 100
                Text("\(pct >= 0 ? "+" : "")\(Int(pct))%")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(pct >= 0 ? HealthRingColors.water : .orange)
            } else {
                Text("Unavailable")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Theme.card, in: Capsule())
    }

    private var highlightsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Highlights")
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.textPrimary)

            let limit = store.goal.water * 7 // 7-day limit
            CumulativeProgressChart(
                data: store.last7DaysWater(),
                limit: limit,
                color: HealthRingColors.water,
                title: "Water Intake"
            )
        }
    }
}

// MARK: - Exercise Trend Detail View

struct ExerciseTrendDetailView: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    @State private var selectedPeriod: TrendPeriod = .year
    @State private var selectedMonth: String?

    private var currentYear: Int { Calendar.current.component(.year, from: Date()) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                periodPicker

                let avgMonthly = workoutStore.yearlyAverageMonthlySessions(year: currentYear)
                VStack(alignment: .leading, spacing: 2) {
                    Text("MONTHLY AVERAGE")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                        .tracking(0.5)

                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        Text(String(format: "%.1f", avgMonthly))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                        Text("sessions")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }

                    Text("\(currentYear)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                let data = workoutStore.monthlySessions(year: currentYear)
                let maxVal = data.map(\.value).max() ?? 1

                Chart(data) { point in
                    BarMark(
                        x: .value("Month", point.shortName),
                        y: .value("Sessions", point.value),
                        width: .ratio(0.55)
                    )
                    .foregroundStyle(HealthRingColors.protein)
                    .cornerRadius(5)
                }
                .frame(height: 200)
                .chartYScale(domain: 0...max(maxVal * 1.1, 1))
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
                .chartPlotStyle { plot in plot.background(Color.clear) }
                .chartXSelection(value: $selectedMonth)
                .chartOverlay { proxy in
                    GeometryReader { geometry in
                        ZStack(alignment: .top) {
                            Rectangle().fill(Color.clear).contentShape(Rectangle())
                                .gesture(
                                    DragGesture(minimumDistance: 0)
                                        .onChanged { value in
                                            let x = value.location.x - geometry[proxy.plotFrame!].origin.x
                                            if let month: String = proxy.value(atX: x) {
                                                selectedMonth = month
                                            }
                                        }
                                        .onEnded { _ in selectedMonth = nil }
                                )
                            
                            if let selectedMonth, let point = data.first(where: { $0.shortName == selectedMonth }) {
                                if let xPos = proxy.position(forX: selectedMonth) {
                                    VStack(alignment: .center, spacing: 0) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("MONTHLY AVERAGE")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(Theme.textTertiary)
                                            HStack(alignment: .lastTextBaseline, spacing: 4) {
                                                Text("\(Int(point.value))")
                                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                                    .foregroundStyle(Theme.textPrimary)
                                                Text("sessions")
                                                    .font(.system(size: 14))
                                                    .foregroundStyle(Theme.textSecondary)
                                            }
                                            Text("\(point.fullName) \(currentYear)")
                                                .font(.system(size: 12))
                                                .foregroundStyle(Theme.textSecondary)
                                        }
                                        .padding(10)
                                        .background(Theme.cardAlt, in: RoundedRectangle(cornerRadius: 10))
                                        .shadow(color: .black.opacity(0.3), radius: 5, y: 2)
                                        
                                        Rectangle()
                                            .fill(Theme.textTertiary)
                                            .frame(width: 1)
                                            .frame(maxHeight: .infinity)
                                    }
                                    .position(x: xPos, y: geometry[proxy.plotFrame!].height / 2)
                                    // ensure tooltip stays on screen
                                    .offset(y: -geometry[proxy.plotFrame!].height / 2 - 20)
                                }
                            }
                        }
                    }
                }

                trendBadge

                highlightsSection
            }
            .padding()
            .padding(.bottom, 40)
        }
        .background(
            ZStack {
                Theme.background
                VStack {
                    LinearGradient(
                        colors: [HealthRingColors.protein.opacity(0.3), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 300)
                    Spacer()
                }
            }
            .ignoresSafeArea()
        )
        .navigationTitle("Exercises")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var periodPicker: some View {
        HStack(spacing: 0) {
            ForEach(TrendPeriod.allCases, id: \.self) { period in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 1.0)) {
                        selectedPeriod = period
                    }
                } label: {
                    Text(period.rawValue)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(selectedPeriod == period ? Theme.textPrimary : Theme.textTertiary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            selectedPeriod == period
                                ? Theme.controlFill
                                : Color.clear,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
    }

    private var trendBadge: some View {
        HStack {
            Text("Trend")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            let thisYear = workoutStore.yearlyAverageMonthlySessions(year: currentYear)
            let lastYear = workoutStore.yearlyAverageMonthlySessions(year: currentYear - 1)
            if thisYear > 0 && lastYear > 0 {
                let pct = ((thisYear - lastYear) / lastYear) * 100
                Text("\(pct >= 0 ? "+" : "")\(Int(pct))%")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(pct >= 0 ? HealthRingColors.protein : .orange)
            } else {
                Text("Unavailable")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Theme.card, in: Capsule())
    }

    private var highlightsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Highlights")
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.textPrimary)

            let limit = 7.0 // Assume 1 session/day limit for the week
            CumulativeProgressChart(
                data: workoutStore.last7DaysSessions(),
                limit: limit,
                color: HealthRingColors.protein,
                title: "Workout Sessions"
            )
        }
    }
}

// MARK: - All Trends View

struct AllTrendsView: View {
    @EnvironmentObject var nutritionStore: NutritionStore
    @EnvironmentObject var workoutStore: WorkoutStore

    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                // Calorie trend
                trendTile(
                    icon: "flame.fill",
                    color: HealthRingColors.calories,
                    title: "Calories",
                    destination: CalorieTrendDetailView()
                        .environmentObject(nutritionStore)
                )

                // Water trend
                trendTile(
                    icon: "drop.fill",
                    color: HealthRingColors.water,
                    title: "Water Intake",
                    destination: WaterTrendDetailView()
                        .environmentObject(nutritionStore)
                )

                // Exercise trend
                trendTile(
                    icon: "figure.strengthtraining.traditional",
                    color: HealthRingColors.protein,
                    title: "Exercises",
                    destination: ExerciseTrendDetailView()
                        .environmentObject(workoutStore)
                )
            }
            .padding()
            .padding(.bottom, 40)
        }
        .background(Theme.background)
        .navigationTitle("All Gym Trends")
        .navigationBarTitleDisplayMode(.large)
    }

    private func trendTile<D: View>(
        icon: String, color: Color, title: String, destination: D
    ) -> some View {
        NavigationLink {
            destination
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon)
                    .font(.title2.weight(.semibold))
                Spacer()
                Text(title)
                    .font(.subheadline.weight(.bold))
            }
            .foregroundStyle(.black)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 110)
            .background(color, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

enum TrendPeriod: String, CaseIterable {
    case day = "D"
    case week = "W"
    case month = "M"
    case sixMonths = "6M"
    case year = "Y"
}

// MARK: - Cumulative Progress Chart

struct CumulativeProgressChart: View {
    let data: [DayDataPoint]
    let limit: Double
    let color: Color
    let title: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header with %
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) {
                        Circle().fill(color).frame(width: 8, height: 8)
                        Text("Last 7 Days")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(color)
                    }
                    let total = data.reduce(0) { $0 + $1.value }
                    let pct = limit > 0 ? (total / limit) * 100 : 0
                    Text("\(Int(pct))%")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(color)
                }
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) {
                        Circle().fill(Color.gray).frame(width: 8, height: 8)
                        Text("7-Day Limit")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.gray)
                    }
                    Text("100%")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(.gray)
                }
            }
            
            // Line Chart
            let cumulativeData = computeCumulative(data: data)
            let maxVal = max(limit, cumulativeData.last?.value ?? 1)
            
            Chart {
                // Limit Line
                RuleMark(y: .value("Limit", limit))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .foregroundStyle(Theme.textTertiary)
                    .annotation(position: .trailing, alignment: .leading) {
                        Text("100%")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.gray)
                    }
                
                // Cumulative Line
                ForEach(cumulativeData.indices, id: \.self) { i in
                    let point = cumulativeData[i]
                    LineMark(
                        x: .value("Date", point.shortName),
                        y: .value("Value", point.value)
                    )
                    .lineStyle(StrokeStyle(lineWidth: 3))
                    .foregroundStyle(color)
                    
                    PointMark(
                        x: .value("Date", point.shortName),
                        y: .value("Value", point.value)
                    )
                    .foregroundStyle(i == cumulativeData.count - 1 ? color : Color.gray.opacity(0.5))
                    .symbolSize(i == cumulativeData.count - 1 ? 100 : 40)
                }
            }
            .frame(height: 150)
            .chartYScale(domain: 0...(maxVal * 1.2))
            .chartXAxis {
                AxisMarks(values: .stride(by: 1)) { value in
                    let isFirst = value.index == 0
                    let isLast = value.index == cumulativeData.count - 1
                    if isFirst || isLast {
                        AxisValueLabel {
                            if let str = value.as(String.self) {
                                Text(isLast ? "Today" : str)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.gray)
                            }
                        }
                    } else {
                        AxisValueLabel { Text("•").foregroundStyle(.gray) }
                    }
                }
            }
            .chartYAxis(.hidden)
            .chartPlotStyle { plot in plot.background(Color.clear) }
        }
        .padding(20)
        .background(Color(red: 0.15, green: 0.15, blue: 0.16), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
    
    private func computeCumulative(data: [DayDataPoint]) -> [DayDataPoint] {
        var result: [DayDataPoint] = []
        var sum: Double = 0
        for point in data {
            sum += point.value
            result.append(DayDataPoint(date: point.date, value: sum))
        }
        return result
    }
}
