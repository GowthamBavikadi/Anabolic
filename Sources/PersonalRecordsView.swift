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
                            .foregroundStyle(Theme.textPrimary)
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

    private var muscle: MuscleGroup {
        MuscleGroup.resolve(from: "", exerciseName: pr.exerciseName)
    }

    private var exerciseColors: [Color] {
        muscle.tileGradient
    }

    var body: some View {
        HStack(spacing: 14) {
            // Trophy badge with exercise-type tint
            ZStack {
                HealthBadge(icon: "trophy.fill", colors: exerciseColors, size: 44, iconSize: 18)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(pr.exerciseName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text(pr.date.formatted(.dateTime.month(.abbreviated).day().year()))
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("\(Int(pr.bestWeight)) kg × \(pr.reps)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)

                HStack(spacing: 3) {
                    Text("1RM ~")
                        .font(.caption2)
                        .foregroundStyle(Theme.textTertiary)
                    Text("\(Int(pr.estimated1RM)) kg")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(muscle.primaryColor)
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
