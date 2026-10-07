import SwiftUI

struct PersonalRecordsView: View {
    @EnvironmentObject var workoutStore: WorkoutStore

    private var records: [PersonalRecord] {
        workoutStore.personalRecords.values
            .sorted { $0.exerciseName < $1.exerciseName }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if records.isEmpty {
                    VStack(spacing: 14) {
                        HealthBadge(icon: "trophy.fill", colors: [.yellow, .orange], size: 64, iconSize: 28)
                            .opacity(0.5)
                        Text("No Personal Records yet")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text("Log a workout to set your first PR")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textTertiary)
                    }
                    .padding(.top, 60)
                } else {
                    ForEach(records) { pr in
                        PRRow(pr: pr)
                    }
                }
            }
            .padding()
            .safeAreaPadding(.bottom, 100)
        }
        .background(Theme.background)
        .navigationTitle("Personal Records")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - PR Row

private struct PRRow: View {
    let pr: PersonalRecord

    private var exerciseColors: [Color] {
        let lower = pr.exerciseName.lowercased()
        if lower.contains("squat") || lower.contains("leg") || lower.contains("lunge") || lower.contains("deadlift") {
            return [.green, .teal]
        } else if lower.contains("row") || lower.contains("pull") || lower.contains("curl") {
            return [.purple, .indigo]
        } else {
            return [.blue, .indigo]
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            // Trophy badge with exercise-type tint
            ZStack {
                HealthBadge(icon: "trophy.fill", colors: [.yellow, .orange], size: 44, iconSize: 18)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(pr.exerciseName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(pr.date.formatted(.dateTime.month(.abbreviated).day().year()))
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("\(Int(pr.bestWeight)) kg × \(pr.reps)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)

                HStack(spacing: 3) {
                    Text("1RM ~")
                        .font(.caption2)
                        .foregroundStyle(Theme.textTertiary)
                    Text("\(Int(pr.estimated1RM)) kg")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.orange)
                }
            }
        }
        .padding(14)
        .healthCard(radius: 16)
    }
}

#Preview {
    NavigationStack {
        PersonalRecordsView().environmentObject(WorkoutStore())
    }
    .preferredColorScheme(.dark)
}
