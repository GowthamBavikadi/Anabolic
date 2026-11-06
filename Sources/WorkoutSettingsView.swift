import SwiftUI

struct WorkoutSettingsView: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    @State private var newGymName: String = ""

    var body: some View {
        Form {
            Section("Saved Gyms") {
                HStack(spacing: 10) {
                    Image(systemName: "mappin.and.ellipse")
                        .foregroundStyle(Theme.textSecondary)
                    TextField("Add a gym (e.g. Cult.fit, Home Gym)", text: $newGymName)
                        .foregroundStyle(.white)
                        .submitLabel(.done)
                        .onSubmit { addGym() }

                    if !newGymName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button("Add") {
                            addGym()
                        }
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                    }
                }

                if workoutStore.recentGyms.isEmpty {
                    Text("No gyms added yet. Add your gyms here or directly inside any exercise log.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    ForEach(workoutStore.recentGyms, id: \.self) { gym in
                        HStack {
                            Text(gym)
                                .foregroundStyle(.white)
                            Spacer()
                            if workoutStore.activeGymName.caseInsensitiveCompare(gym) == .orderedSame {
                                Text("Active")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            Button {
                                workoutStore.removeGym(gym)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(Theme.textTertiary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .listRowBackground(Theme.card)

            Section("Active Training Split") {
                Picker("Workout Split", selection: $workoutStore.activeSplit) {
                    ForEach(WorkoutSplitType.allCases) { split in
                        Text(split.rawValue).tag(split)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.vertical, 4)

                Text("Your active split (\(workoutStore.activeSplit.rawValue)) powers the split readiness filter on the Muscle Map and highlights which day is freshest to train next.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .listRowBackground(Theme.card)

            Section("72-Hour Muscle Recovery Colors") {
                recoveryStageRow(
                    stage: .exhausted,
                    dayLabel: "Day 0 (Workout Day, e.g. Mon)",
                    detail: "Muscle looks exhausted in deep crimson-red right after logging sets."
                )
                recoveryStageRow(
                    stage: .recovering,
                    dayLabel: "Day 1 (Next Day, e.g. Tue)",
                    detail: "Partially recovered (~50–60%) — shifts to warm amber-orange."
                )
                recoveryStageRow(
                    stage: .almostRested,
                    dayLabel: "Day 2 (48h+, e.g. Wed)",
                    detail: "Nearly recovered (~82–88%) — soft rebuilding mint-emerald."
                )
                recoveryStageRow(
                    stage: .rested,
                    dayLabel: "Day 3+ (72h+, e.g. Thu)",
                    detail: "100% recovered — returns completely to its clean rested form."
                )
            }
            .listRowBackground(Theme.card)

            Section("Intensity Logging") {
                Toggle("Track RPE", isOn: $workoutStore.rpeEnabled)

                Text("RPE (Rate of Perceived Exertion) is a 1–10 scale for how hard a set felt, separate from the weight and reps. Turn it off if you'd rather log sets without it.")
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

    private func addGym() {
        let trimmed = newGymName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        workoutStore.addGym(trimmed)
        newGymName = ""
    }

    private func recoveryStageRow(stage: MuscleRecoveryStage, dayLabel: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(
                    LinearGradient(
                        colors: stage.bodyMapGradient,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 14, height: 14)
                .padding(.top, 3)

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(stage.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(dayLabel)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(stage.badgeColor)
                }
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    NavigationStack {
        WorkoutSettingsView().environmentObject(WorkoutStore())
    }
    .preferredColorScheme(.dark)
}
