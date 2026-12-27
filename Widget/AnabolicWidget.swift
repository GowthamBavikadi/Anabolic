import WidgetKit
import SwiftUI

struct CalorieEntry: TimelineEntry {
    let date: Date
    let consumed: Double
    let goal: Double
}

struct Provider: TimelineProvider {

    func placeholder(in context: Context) -> CalorieEntry {
        CalorieEntry(
            date: Date(),
            consumed: 1200,
            goal: 2700
        )
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (CalorieEntry) -> Void
    ) {
        completion(currentEntry())
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<CalorieEntry>) -> Void
    ) {
        let entry = currentEntry()

        let nextUpdate =
            Calendar.current.date(
                byAdding: .minute,
                value: 30,
                to: Date()
            ) ?? Date()

        completion(
            Timeline(
                entries: [entry],
                policy: .after(nextUpdate)
            )
        )
    }

    private func currentEntry() -> CalorieEntry {
        if let snapshot = SharedData.read() {
            return CalorieEntry(
                date: Date(),
                consumed: snapshot.caloriesConsumed,
                goal: snapshot.calorieGoal
            )
        }

        return CalorieEntry(
            date: Date(),
            consumed: 0,
            goal: 2700
        )
    }
}

struct AnabolicWidgetEntryView: View {
    var entry: Provider.Entry

    @Environment(\.widgetFamily) private var family

    private var remaining: Double {
        max(entry.goal - entry.consumed, 0)
    }

    private var progress: Double {
        entry.goal > 0
            ? min(entry.consumed / entry.goal, 1)
            : 0
    }

    var body: some View {
        ZStack {
            if family == .systemMedium {
                mediumLayout
            } else {
                smallLayout
            }
        }
        .containerBackground(.black, for: .widget)
    }

    // MARK: - Small Widget

    private var smallLayout: some View {
        ZStack {
            Circle()
                .stroke(
                    Color.white.opacity(0.15),
                    lineWidth: 8
                )

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    Color(
                        red: 0.98,
                        green: 0.07,
                        blue: 0.31
                    ),
                    style: StrokeStyle(
                        lineWidth: 8,
                        lineCap: .round
                    )
                )
                .rotationEffect(.degrees(-90))

            VStack(spacing: 2) {
                Text("\(Int(remaining))")
                    .font(
                        .system(
                            size: 20,
                            weight: .bold,
                            design: .rounded
                        )
                    )
                    .foregroundStyle(.white)

                Text("cal left")
                    .font(.system(size: 9))
                    .foregroundStyle(
                        .white.opacity(0.6)
                    )
            }
        }
        .padding(14)
    }

    // MARK: - Medium Widget

    private var mediumLayout: some View {
        HStack(spacing: 16) {

            ZStack {
                Circle()
                    .stroke(
                        Color.white.opacity(0.15),
                        lineWidth: 8
                    )

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        Color(
                            red: 0.98,
                            green: 0.07,
                            blue: 0.31
                        ),
                        style: StrokeStyle(
                            lineWidth: 8,
                            lineCap: .round
                        )
                    )
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 2) {
                    Text("\(Int(remaining))")
                        .font(
                            .system(
                                size: 20,
                                weight: .bold,
                                design: .rounded
                            )
                        )
                        .foregroundStyle(.white)

                    Text("cal left")
                        .font(.system(size: 9))
                        .foregroundStyle(
                            .white.opacity(0.6)
                        )
                }
            }
            .frame(width: 100, height: 100)

            VStack(alignment: .leading, spacing: 6) {
                Text("Calories Today")
                    .font(
                        .system(
                            size: 17,
                            weight: .semibold
                        )
                    )
                    .foregroundStyle(.white)

                Text("\(Int(entry.consumed)) consumed")
                    .font(.system(size: 12))
                    .foregroundStyle(
                        .white.opacity(0.65)
                    )

                Text("\(Int(entry.goal)) goal")
                    .font(.system(size: 12))
                    .foregroundStyle(
                        .white.opacity(0.65)
                    )
            }

            Spacer()
        }
        .padding(16)
    }
}

struct AnabolicWidget: Widget {
    let kind: String = "AnabolicWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: kind,
            provider: Provider()
        ) { entry in
            AnabolicWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Calories Today")
        .description(
            "Shows your remaining calories for today."
        )
        .supportedFamilies([
            .systemSmall,
            .systemMedium
        ])
    }
}
