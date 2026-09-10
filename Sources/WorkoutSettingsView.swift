import SwiftUI

struct WorkoutSettingsView: View {
    @EnvironmentObject var workoutStore: WorkoutStore

    var body: some View {
        Form {
            Section {
                Toggle("Track RPE", isOn: $workoutStore.rpeEnabled)
            }
            .listRowBackground(Theme.card)

            Section {
                Text("RPE (Rate of Perceived Exertion) is a 1–10 scale for how hard a set felt, separate from the weight and reps. It helps you judge whether you had more in the tank or were near your limit — useful for deciding whether to push harder next session. Turn it off if you'd rather log sets without it.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .listRowBackground(Theme.card)
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Workout Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        WorkoutSettingsView().environmentObject(WorkoutStore())
    }
    .preferredColorScheme(.dark)
}

