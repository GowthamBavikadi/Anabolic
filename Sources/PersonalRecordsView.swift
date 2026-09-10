import SwiftUI

struct PersonalRecordsView: View {
    @EnvironmentObject var workoutStore: WorkoutStore

    private var sortedRecords: [PersonalRecord] {
        workoutStore.personalRecords.values.sorted { $0.exerciseName < $1.exerciseName }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if sortedRecords.isEmpty {
                    VStack(spacing: 6) {
                        Image(systemName: "trophy.fill")
                            .font(.title)
                            .foregroundStyle(Theme.textTertiary)
                        Text("Log a set to start tracking personal records")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textTertiary)
                    }
                    .padding(.top, 60)
                } else {
                    ForEach(sortedRecords) { record in
                        GlassCard {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(record.exerciseName).font(.headline).foregroundStyle(.white)
                                    Text("\(Int(record.bestWeight)) kg × \(record.reps)")
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("\(Int(record.estimated1RM)) kg")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(HealthRingColors.protein)
                                    Text("est. 1RM")
                                        .font(.caption2)
                                        .foregroundStyle(Theme.textTertiary)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .padding(.top, 16)
        }
        .background(Theme.background)
        .navigationTitle("Personal Records")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        PersonalRecordsView().environmentObject(WorkoutStore())
    }
    .preferredColorScheme(.dark)
}

