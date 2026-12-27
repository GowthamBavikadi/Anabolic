import SwiftUI

struct WorkoutSettingsView: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    @StateObject private var locationManager = GymLocationManager.shared
    @AppStorage("appAppearance") private var appAppearanceRaw: String = AppAppearance.dark.rawValue
    @State private var newGymName: String = ""

    private var selectedAppearance: Binding<AppAppearance> {
        Binding(
            get: { AppAppearance(rawValue: appAppearanceRaw) ?? .dark },
            set: { newValue in
                appAppearanceRaw = newValue.rawValue
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
        )
    }

    var body: some View {
        Form {
            Section("Appearance") {
                Picker("Theme", selection: selectedAppearance) {
                    ForEach(AppAppearance.allCases) { mode in
                        Label(mode.rawValue, systemImage: mode.icon)
                            .tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.vertical, 4)

                Text("Choose between Light Mode and Dark Mode across the entire app.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .listRowBackground(Theme.card)

            Section("Saved Gyms") {
                HStack(spacing: 10) {
                    Image(systemName: "mappin.and.ellipse")
                        .foregroundStyle(Theme.textSecondary)
                    TextField("Add a gym (e.g. Cult.fit, Home Gym)", text: $newGymName)
                        .foregroundStyle(Theme.textPrimary)
                        .submitLabel(.done)
                        .onSubmit { addGym() }

                    if !newGymName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button("Add") {
                            addGym()
                        }
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    }
                }

                if workoutStore.recentGyms.isEmpty {
                    Text("No gyms added yet. Add your gym name above or tap Record Location when you're at the gym.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    ForEach(workoutStore.recentGyms, id: \.self) { gym in
                        let hasLocation = locationManager.location(for: gym) != nil
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(gym)
                                        .foregroundStyle(Theme.textPrimary)
                                    if workoutStore.activeGymName.caseInsensitiveCompare(gym) == .orderedSame {
                                        Text("Active")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(Theme.textSecondary)
                                    }
                                }
                                if hasLocation {
                                    Label("Location recorded", systemImage: "checkmark.circle.fill")
                                        .font(.caption2)
                                        .foregroundStyle(HealthRingColors.proteinSecondary)
                                }
                            }

                            Spacer()

                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                workoutStore.activeGymName = gym
                                locationManager.recordCurrentLocation(for: gym)
                            } label: {
                                if locationManager.isRecordingLocation && workoutStore.activeGymName.caseInsensitiveCompare(gym) == .orderedSame {
                                    ProgressView()
                                        .controlSize(.mini)
                                } else {
                                    HStack(spacing: 4) {
                                        Image(systemName: hasLocation ? "arrow.triangle.2.circlepath" : "location.fill")
                                            .font(.system(size: 10, weight: .semibold))
                                        Text(hasLocation ? "Update" : "Record Location")
                                            .font(.caption2.weight(.semibold))
                                    }
                                    .foregroundStyle(Theme.textPrimary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(Theme.controlFill, in: Capsule())
                                }
                            }
                            .buttonStyle(.plain)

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

            Section("Auto-End Session (Low Battery)") {
                Toggle("Auto-end when leaving gym", isOn: $locationManager.autoEndEnabled)

                Button {
                    let typed = newGymName.trimmingCharacters(in: .whitespacesAndNewlines)
                    let targetName: String
                    if !typed.isEmpty {
                        targetName = typed
                        workoutStore.addGym(typed)
                        newGymName = ""
                    } else if !workoutStore.activeGymName.isEmpty {
                        targetName = workoutStore.activeGymName
                    } else if let first = workoutStore.recentGyms.first {
                        targetName = first
                        workoutStore.activeGymName = first
                    } else {
                        targetName = "My Gym"
                        workoutStore.addGym(targetName)
                    }
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    locationManager.recordCurrentLocation(for: targetName)
                } label: {
                    HStack {
                        Image(systemName: "location.circle.fill")
                            .foregroundStyle(HealthRingColors.water)
                        Text(locationManager.isRecordingLocation ? "Recording Location..." : "Record Current Location")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        if locationManager.isRecordingLocation {
                            ProgressView()
                                .controlSize(.small)
                        }
                    }
                }
                .disabled(locationManager.isRecordingLocation)

                if locationManager.isAuthorizedForWhenInUse {
                    Button {
                        locationManager.requestAlwaysAuthorizationForBackgroundExit()
                    } label: {
                        HStack {
                            Image(systemName: "bell.badge.fill")
                                .foregroundStyle(HealthRingColors.fat)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Enable Background Auto-End")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Text("Allow \"Always\" location so iOS can end your session even when the app is closed.")
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                    }
                }

                if locationManager.isDeniedOrRestricted {
                    Text("Location permission is off. Turn it on in iOS Settings → Anabolic → Location to use Auto-End.")
                        .font(.caption)
                        .foregroundStyle(HealthRingColors.calories)
                } else if locationManager.isReducedAccuracy {
                    Text("Precise Location is recommended so gym exit detection triggers accurately.")
                        .font(.caption)
                        .foregroundStyle(HealthRingColors.fat)
                }

                if let status = locationManager.statusMessage {
                    Text(status)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }

                if locationManager.isMonitoringExit, let monitored = locationManager.activeMonitoredGymName {
                    Label("Watching exit from \(monitored) for this session", systemImage: "dot.radiowaves.left.and.right")
                        .font(.caption)
                        .foregroundStyle(HealthRingColors.proteinSecondary)
                }

                Text("Takes a single GPS reading when you record your gym. Between workouts, location is completely off. While a workout session is active (started automatically on your first logged set), iOS uses low-power cell/Wi-Fi geofencing to stop the timer when you leave—then turns location off again.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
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
                        .foregroundStyle(Theme.textPrimary)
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
