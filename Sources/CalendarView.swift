
import SwiftUI

enum CalendarRange: String, CaseIterable, Identifiable {
    case week = "Week", month = "Month", year = "Year"
    var id: String { rawValue }
}

struct CalendarView: View {
    @EnvironmentObject var store: NutritionStore
    @State private var range: CalendarRange = .month
    private let referenceDate = Date()
    private let calendar = Calendar.current

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Picker("Range", selection: $range) {
                    ForEach(CalendarRange.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 8)

                legend

                switch range {
                case .week: weekList
                case .month: monthGrid
                case .year: yearGrid
                }
            }
            .padding(.bottom, 32)
        }
        .background(Theme.background)
        .navigationTitle("Progress")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var legend: some View {
        HStack(spacing: 20) {
            legendItem(color: HealthRingColors.calories, label: "Calories")
            legendItem(color: HealthRingColors.protein, label: "Protein")
            legendItem(color: HealthRingColors.water, label: "Water")
        }
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.caption2).foregroundStyle(Theme.textSecondary)
        }
    }

    private var monthGrid: some View {
        let days = daysInMonth(referenceDate)
        let weekdaySymbols = calendar.veryShortWeekdaySymbols

        return VStack(spacing: 12) {
            HStack {
                ForEach(weekdaySymbols, id: \.self) { symbol in
                    Text(symbol)
                        .font(.caption2)
                        .foregroundStyle(Theme.textTertiary)
                        .frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 14) {
                ForEach(days.indices, id: \.self) { index in
                    if let date = days[index] {
                        VStack(spacing: 4) {
                            TripleRing(stats: store.stats(for: date), size: 30, lineWidth: 2.5)
                            Text("\(calendar.component(.day, from: date))")
                                .font(.caption2)
                                .foregroundStyle(calendar.isDateInToday(date) ? .white : Theme.textSecondary)
                        }
                    } else {
                        Color.clear.frame(height: 44)
                    }
                }
            }
        }
        .padding(.horizontal)
    }

    private var weekList: some View {
        let days = daysInWeek(referenceDate)
        return VStack(spacing: 14) {
            ForEach(days, id: \.self) { date in
                HStack(spacing: 16) {
                    Text(date.formatted(.dateTime.weekday(.abbreviated)))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(calendar.isDateInToday(date) ? .white : Theme.textSecondary)
                        .frame(width: 44, alignment: .leading)
                    TripleRing(stats: store.stats(for: date), size: 44, lineWidth: 4)
                    Spacer()
                    Text("\(calendar.component(.day, from: date))")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(.horizontal)
    }

    private var yearGrid: some View {
        let year = calendar.component(.year, from: referenceDate)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 24) {
            ForEach(1...12, id: \.self) { month in
                VStack(spacing: 8) {
                    TripleRing(stats: store.monthStats(month: month, year: year), size: 52, lineWidth: 5)
                    Text(monthName(month)).font(.caption).foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .padding(.horizontal)
    }

    private func daysInMonth(_ date: Date) -> [Date?] {
        guard let monthRange = calendar.range(of: .day, in: .month, for: date),
              let firstOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: date))
        else { return [] }
        let firstWeekday = calendar.component(.weekday, from: firstOfMonth) - 1
        var days: [Date?] = Array(repeating: nil, count: firstWeekday)
        days += monthRange.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: firstOfMonth) }
        return days
    }

    private func daysInWeek(_ date: Date) -> [Date] {
        guard let weekInterval = calendar.dateInterval(of: .weekOfYear, for: date) else { return [] }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: weekInterval.start) }
    }

    private func monthName(_ month: Int) -> String {
        DateFormatter().shortMonthSymbols[month - 1]
    }
}

struct TripleRing: View {
    let stats: DayStats
    var size: CGFloat = 40
    var lineWidth: CGFloat = 4

    var body: some View {
        ZStack {
            ring(progress: stats.calorieProgress, color: HealthRingColors.calories, inset: 0)
            ring(progress: stats.proteinProgress, color: HealthRingColors.protein, inset: lineWidth + 2)
            ring(progress: stats.waterProgress, color: HealthRingColors.water, inset: (lineWidth + 2) * 2)
        }
        .frame(width: size, height: size)
    }

    private func ring(progress: Double, color: Color, inset: CGFloat) -> some View {
        ZStack {
            Circle().stroke(color.opacity(0.2), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(progress, 1))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(inset)
    }
}

#Preview {
    NavigationStack {
        CalendarView().environmentObject(NutritionStore())
    }
    .preferredColorScheme(.dark)
}

