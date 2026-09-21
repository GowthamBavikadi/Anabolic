import SwiftUI

struct ExerciseLogView: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    @Environment(\.dismiss) private var dismiss
    let exercise: ExerciseDefinition

    @State private var numberOfSets: Int = 3
    @State private var sets: [SetEntry] = [SetEntry(weight: 0, reps: 0), SetEntry(weight: 0, reps: 0), SetEntry(weight: 0, reps: 0)]
    @State private var rpe: Double = 7
    @State private var notes: String = ""

    private var previousTop: SetEntry? { workoutStore.previousTopSet(for: exercise.name) }
    private var currentTop: SetEntry? { sets.max(by: { $0.weight < $1.weight }) }
    private var delta: Double? {
        guard let prev = previousTop, let cur = currentTop else { return nil }
        return cur.weight - prev.weight
    }
    private var recentSessions: [WorkoutLogEntry] { workoutStore.recentSessions(for: exercise.name) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                // MARK: - Input section (top)

                if let previousTop {
                    GlassCard {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Previous Top Set").font(.caption).foregroundStyle(Theme.textSecondary)
                                Text("\(Int(previousTop.weight)) kg × \(previousTop.reps)")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                            }
                            Spacer()
                            if let delta {
                                Text(delta >= 0 ? "+\(Int(delta)) kg" : "\(Int(delta)) kg")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(delta >= 0 ? HealthRingColors.protein : HealthRingColors.calories)
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Sets").font(.subheadline).foregroundStyle(.white).padding(.horizontal)
                    Picker("Sets", selection: $numberOfSets) {
                        ForEach(1...6, id: \.self) { count in
                            Text("\(count)").tag(count)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 100)
                    .onChange(of: numberOfSets) { _, newCount in
                        resizeSets(to: newCount)
                    }
                }

                VStack(spacing: 10) {
                    ForEach($sets) { $set in
                        GlassCard {
                            HStack {
                                Text("Set \((sets.firstIndex(where: { $0.id == set.id }) ?? 0) + 1)")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(Theme.textSecondary)
                                    .frame(width: 50, alignment: .leading)
                                TextField("Weight", value: $set.weight, format: .number)
                                    .keyboardType(.numberPad)
                                    .foregroundStyle(.white)
                                Text("kg").foregroundStyle(Theme.textSecondary).font(.caption)
                                Divider().frame(height: 20)
                                TextField("Reps", value: $set.reps, format: .number)
                                    .keyboardType(.numberPad)
                                    .foregroundStyle(.white)
                                Text("reps").foregroundStyle(Theme.textSecondary).font(.caption)
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                if workoutStore.rpeEnabled {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("RPE: \(String(format: "%.1f", rpe))").font(.subheadline).foregroundStyle(.white)
                        Slider(value: $rpe, in: 1...10, step: 0.5).tint(.orange)
                    }
                    .padding(.horizontal)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Notes").font(.subheadline).foregroundStyle(.white)
                    TextField("Optional", text: $notes, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                }
                .padding(.horizontal)

                // MARK: - History section (below input)

                if !recentSessions.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Last \(recentSessions.count) Sessions")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.horizontal)

                        VStack(spacing: 14) {
                            ForEach(recentSessions) { session in
                                SessionTable(session: session) {
                                    workoutStore.deleteEntry(session)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .padding(.vertical)
        }
        .background(Theme.background)
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
            }
        }
    }

    private func resizeSets(to count: Int) {
        if count > sets.count {
            let last = sets.last ?? SetEntry(weight: 0, reps: 0)
            sets.append(contentsOf: (0..<(count - sets.count)).map { _ in SetEntry(weight: last.weight, reps: last.reps) })
        } else if count < sets.count {
            sets.removeLast(sets.count - count)
        }
    }

    private func save() {
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = WorkoutLogEntry(
            exerciseName: exercise.name, bodyPart: exercise.bodyPart, date: Date(),
            sets: sets.filter { $0.weight > 0 || $0.reps > 0 },
            rpe: workoutStore.rpeEnabled ? rpe : nil, notes: trimmedNotes
        )
        workoutStore.logEntry(entry)
        dismiss()
    }
}

private struct SessionTable: View {
    let session: WorkoutLogEntry
    var onDelete: () -> Void
    @State private var showingDeleteConfirm = false

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(session.date.formatted(.dateTime.month(.abbreviated).day()))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    if let rpe = session.rpe {
                        Text("RPE \(String(format: "%.1f", rpe))")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                    Button {
                        showingDeleteConfirm = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.caption)
                            .foregroundStyle(Theme.textTertiary)
                    }
                    .buttonStyle(.plain)
                }

                HStack {
                    Text("Set").font(.caption2.weight(.semibold)).foregroundStyle(Theme.textTertiary).frame(width: 40, alignment: .leading)
                    Text("Weight").font(.caption2.weight(.semibold)).foregroundStyle(Theme.textTertiary).frame(maxWidth: .infinity, alignment: .leading)
                    Text("Reps").font(.caption2.weight(.semibold)).foregroundStyle(Theme.textTertiary).frame(maxWidth: .infinity, alignment: .leading)
                }

                ForEach(Array(session.sets.enumerated()), id: \.element.id) { index, set in
                    HStack {
                        Text("\(index + 1)").font(.caption).foregroundStyle(.white).frame(width: 40, alignment: .leading)
                        Text("\(Int(set.weight)) kg").font(.caption).foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
                        Text("\(set.reps)").font(.caption).foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
        .confirmationDialog("Delete this session?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: onDelete)
        }
    }
}

#Preview {
    NavigationStack {
        ExerciseLogView(exercise: ExerciseDefinition(name: "Lat Pulldown", bodyPart: "Pull"))
            .environmentObject(WorkoutStore())
    }
    .preferredColorScheme(.dark)
}

