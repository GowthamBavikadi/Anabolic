import SwiftUI

struct DraftSetEntry: Identifiable {
    let id: UUID
    var weight: Double?
    var reps: Int?
    
    init(id: UUID = UUID(), weight: Double? = nil, reps: Int? = nil) {
        self.id = id
        self.weight = weight
        self.reps = reps
    }
    
    var asSetEntry: SetEntry {
        SetEntry(id: id, weight: weight ?? 0, reps: reps ?? 0)
    }
}

enum ExerciseField: Hashable {
    case weight(id: UUID)
    case reps(id: UUID)
}

struct ExerciseLogView: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    @Environment(\.dismiss) private var dismiss
    let exercise: ExerciseDefinition

    @State private var numberOfSets: Int = 3
    @State private var sets: [DraftSetEntry] = [DraftSetEntry(), DraftSetEntry(), DraftSetEntry()]
    @State private var rpe: Double = 7
    @State private var notes: String = ""
    
    @FocusState private var focusedField: ExerciseField?

    private var previousTop: SetEntry? { workoutStore.previousTopSet(for: exercise.name) }
    private var currentTop: DraftSetEntry? { sets.max(by: { ($0.weight ?? 0) < ($1.weight ?? 0) }) }
    private var delta: Double? {
        guard let prev = previousTop, let cur = currentTop, let curWeight = cur.weight else { return nil }
        return curWeight - prev.weight
    }
    private var allSessions: [WorkoutLogEntry] { workoutStore.allSessions(for: exercise.name) }

    // Accent color from body part
    private var accentColor: Color {
        switch exercise.bodyPart {
        case "Chest": return Color(red: 1.0, green: 0.45, blue: 0.35)
        case "Shoulders": return Color(red: 0.85, green: 0.35, blue: 0.85)
        case "Biceps": return Color(red: 0.55, green: 0.4, blue: 0.9)
        case "Abs": return Color(red: 0.3, green: 0.75, blue: 0.95)
        case "Legs": return Color(red: 0.95, green: 0.3, blue: 0.45)
        case "Back": return Color(red: 0.2, green: 0.7, blue: 0.45)
        case "Triceps": return Color(red: 0.95, green: 0.65, blue: 0.2)
        case "Forearms": return Color(red: 0.3, green: 0.85, blue: 0.75)
        default: return .orange
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // MARK: - Previous Top Set (compact hero card)
                if let previousTop {
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("PREVIOUS BEST")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(accentColor.opacity(0.8))
                                .tracking(1.5)
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text("\(Int(previousTop.weight))")
                                    .font(.system(size: 36, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text("kg")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                                Text("×")
                                    .font(.system(size: 18))
                                    .foregroundStyle(Theme.textTertiary)
                                Text("\(previousTop.reps)")
                                    .font(.system(size: 36, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text("reps")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        Spacer()
                        if let delta {
                            VStack(spacing: 2) {
                                Image(systemName: delta >= 0 ? "arrow.up.right" : "arrow.down.right")
                                    .font(.system(size: 14, weight: .bold))
                                Text("\(delta >= 0 ? "+" : "")\(Int(delta)) kg")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(delta >= 0 ? Color(red: 0.3, green: 0.85, blue: 0.4) : HealthRingColors.calories)
                            .padding(12)
                            .background(
                                (delta >= 0 ? Color(red: 0.3, green: 0.85, blue: 0.4) : HealthRingColors.calories).opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                        }
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Theme.card)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(accentColor.opacity(0.15), lineWidth: 1)
                            )
                    )
                    .padding(.horizontal)
                }

                // MARK: - Sets Stepper (horizontal)
                VStack(alignment: .leading, spacing: 10) {
                    Text("SETS")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.textSecondary)
                        .tracking(1.5)
                        .padding(.horizontal)

                    HStack(spacing: 0) {
                        ForEach(1...6, id: \.self) { count in
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    numberOfSets = count
                                    resizeSets(to: count)
                                }
                            } label: {
                                Text("\(count)")
                                    .font(.system(size: 18, weight: count == numberOfSets ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(count == numberOfSets ? .white : Theme.textTertiary)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 44)
                                    .background {
                                        if count == numberOfSets {
                                            Capsule()
                                                .fill(accentColor.opacity(0.25))
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 4)
                    .background(Theme.card, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.06), lineWidth: 0.5))
                    .padding(.horizontal)
                }

                // MARK: - Set Inputs (table-like)
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Text("SET")
                            .frame(width: 44, alignment: .leading)
                        Spacer()
                        Text("WEIGHT")
                            .frame(maxWidth: .infinity)
                        Text("REPS")
                            .frame(maxWidth: .infinity)
                    }
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(Theme.textTertiary)
                    .tracking(1)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)

                    ForEach(Array($sets.enumerated()), id: \.element.id) { index, $set in
                        HStack(spacing: 0) {
                            // Set number badge
                            Text("\(index + 1)")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(accentColor)
                                .frame(width: 44, alignment: .leading)

                            Spacer()

                            // Weight field
                            HStack(spacing: 4) {
                                TextField("—", value: $set.weight, format: .number)
                                    .keyboardType(.decimalPad)
                                    .focused($focusedField, equals: .weight(id: set.id))
                                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                Text("kg")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Theme.textTertiary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                            Spacer().frame(width: 8)

                            // Reps field
                            HStack(spacing: 4) {
                                TextField("—", value: $set.reps, format: .number)
                                    .keyboardType(.numberPad)
                                    .focused($focusedField, equals: .reps(id: set.id))
                                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                Text("reps")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Theme.textTertiary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)

                        if index < sets.count - 1 {
                            Rectangle()
                                .fill(Color.white.opacity(0.04))
                                .frame(height: 0.5)
                                .padding(.leading, 60)
                        }
                    }
                }
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.5)
                )
                .padding(.horizontal)

                // MARK: - RPE
                if workoutStore.rpeEnabled {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("INTENSITY (RPE)")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(Theme.textSecondary)
                                .tracking(1.5)
                            Spacer()
                            Text(String(format: "%.1f", rpe))
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .foregroundStyle(rpeColor)
                        }
                        .padding(.horizontal)

                        // Custom RPE bar
                        GeometryReader { geo in
                            let width = geo.size.width
                            let progress = (rpe - 1) / 9

                            ZStack(alignment: .leading) {
                                // Track
                                Capsule()
                                    .fill(Color.white.opacity(0.08))
                                    .frame(height: 6)

                                // Fill
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(red: 0.3, green: 0.85, blue: 0.4), .yellow, .orange, HealthRingColors.calories],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: width * progress, height: 6)

                                // Thumb
                                Circle()
                                    .fill(.white)
                                    .frame(width: 22, height: 22)
                                    .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
                                    .offset(x: (width - 22) * progress)
                                    .gesture(
                                        DragGesture(minimumDistance: 0)
                                            .onChanged { value in
                                                let newProgress = max(0, min(1, value.location.x / width))
                                                let rawRpe = 1 + newProgress * 9
                                                rpe = (rawRpe * 2).rounded() / 2 // snap to 0.5
                                            }
                                    )
                            }
                        }
                        .frame(height: 22)
                        .padding(.horizontal)
                    }
                    .padding(.vertical, 4)
                }

                // MARK: - Notes
                VStack(alignment: .leading, spacing: 8) {
                    Text("NOTES")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.textSecondary)
                        .tracking(1.5)
                        .padding(.horizontal)

                    TextField("How did it feel?", text: $notes, axis: .vertical)
                        .font(.body)
                        .foregroundStyle(.white)
                        .padding(14)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.5)
                        )
                        .padding(.horizontal)
                }

                // MARK: - History
                if !allSessions.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        let recent = Array(allSessions.prefix(3))
                        let older = Array(allSessions.dropFirst(3))
                        
                        if !recent.isEmpty {
                            Text("RECENT SESSIONS")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(Theme.textSecondary)
                                .tracking(1.5)
                                .padding(.horizontal)

                            VStack(spacing: 10) {
                                ForEach(recent) { session in
                                    SessionCard(session: session, accentColor: accentColor) {
                                        workoutStore.deleteEntry(session)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                        
                        if !older.isEmpty {
                            Text("OLDER")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(Theme.textTertiary)
                                .tracking(1.5)
                                .padding(.horizontal)
                                .padding(.top, 4)
                            
                            VStack(spacing: 8) {
                                ForEach(older) { session in
                                    CompactSessionRow(session: session, accentColor: accentColor)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
            }
            .padding(.top, 8)
            .padding(.bottom, 120)
        }
        .scrollDismissesKeyboard(.immediately)
        .background(Theme.background)
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    save()
                } label: {
                    Text("Save")
                        .font(.body.weight(.bold))
                        .foregroundStyle(accentColor)
                }
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(action: focusPrevious) {
                    Image(systemName: "chevron.up")
                        .font(.headline)
                }
                Button(action: focusNext) {
                    Image(systemName: "chevron.down")
                        .font(.headline)
                }
            }
        }
    }

    // RPE color interpolation
    private var rpeColor: Color {
        if rpe < 4 { return Color(red: 0.3, green: 0.85, blue: 0.4) }
        if rpe < 7 { return .yellow }
        if rpe < 9 { return .orange }
        return HealthRingColors.calories
    }

    private func focusPrevious() {
        guard let current = focusedField else { return }
        let allFields = sets.flatMap { [ExerciseField.weight(id: $0.id), ExerciseField.reps(id: $0.id)] }
        guard let index = allFields.firstIndex(of: current), index > 0 else { return }
        focusedField = allFields[index - 1]
    }

    private func focusNext() {
        guard let current = focusedField else { return }
        let allFields = sets.flatMap { [ExerciseField.weight(id: $0.id), ExerciseField.reps(id: $0.id)] }
        guard let index = allFields.firstIndex(of: current), index < allFields.count - 1 else {
            focusedField = nil
            return
        }
        focusedField = allFields[index + 1]
    }

    private func resizeSets(to count: Int) {
        if count > sets.count {
            let last = sets.last ?? DraftSetEntry()
            sets.append(contentsOf: (0..<(count - sets.count)).map { _ in DraftSetEntry(weight: last.weight, reps: last.reps) })
        } else if count < sets.count {
            sets.removeLast(sets.count - count)
        }
    }

    private func save() {
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalSets = sets.map { $0.asSetEntry }.filter { $0.weight > 0 || $0.reps > 0 }
        let entry = WorkoutLogEntry(
            exerciseName: exercise.name, bodyPart: exercise.bodyPart, date: Date(),
            sets: finalSets,
            rpe: workoutStore.rpeEnabled ? rpe : nil, notes: trimmedNotes
        )
        workoutStore.logEntry(entry)
        dismiss()
    }
}

// MARK: - Session Card (recent sessions)

private struct SessionCard: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    let session: WorkoutLogEntry
    let accentColor: Color
    var onDelete: () -> Void
    @State private var showingDeleteConfirm = false
    @State private var isEditing = false
    @State private var editedSets: [DraftSetEntry] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(accentColor)
                        .frame(width: 6, height: 6)
                    Text(session.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                }
                Spacer()
                if let rpe = session.rpe {
                    Text("RPE \(String(format: "%.0f", rpe))")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.orange.opacity(0.12), in: Capsule())
                }
                Button {
                    if isEditing {
                        saveEdits()
                    } else {
                        editedSets = session.sets.map { DraftSetEntry(id: $0.id, weight: $0.weight, reps: $0.reps) }
                        isEditing = true
                    }
                } label: {
                    Image(systemName: isEditing ? "checkmark.circle.fill" : "pencil")
                        .font(.system(size: 13))
                        .foregroundStyle(isEditing ? .green : Theme.textTertiary)
                }
                .buttonStyle(.plain)
                
                if !isEditing {
                    Button {
                        showingDeleteConfirm = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Sets data
            if isEditing {
                ForEach($editedSets) { $set in
                    HStack {
                        Text("\((editedSets.firstIndex(where: { $0.id == set.id }) ?? 0) + 1)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(accentColor)
                            .frame(width: 20, alignment: .leading)
                        TextField("Weight", value: $set.weight, format: .number)
                            .keyboardType(.decimalPad)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white)
                        Text("kg")
                            .font(.caption2)
                            .foregroundStyle(Theme.textTertiary)
                        TextField("Reps", value: $set.reps, format: .number)
                            .keyboardType(.numberPad)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white)
                        Text("reps")
                            .font(.caption2)
                            .foregroundStyle(Theme.textTertiary)
                    }
                }
            } else {
                // Compact inline format
                HStack(spacing: 12) {
                    ForEach(Array(session.sets.enumerated()), id: \.element.id) { index, set in
                        HStack(spacing: 3) {
                            Text("\(Int(set.weight))")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("×\(set.reps)")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        if index < session.sets.count - 1 {
                            Text("·")
                                .foregroundStyle(Theme.textTertiary)
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.5)
        )
        .confirmationDialog("Delete this session?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: onDelete)
        }
    }
    
    private func saveEdits() {
        var updated = session
        updated.sets = editedSets.map { $0.asSetEntry }.filter { $0.weight > 0 || $0.reps > 0 }
        workoutStore.updateEntry(updated)
        isEditing = false
    }
}

private struct CompactSessionRow: View {
    let session: WorkoutLogEntry
    let accentColor: Color
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text(session.date.formatted(.dateTime.month(.abbreviated).day()))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 50, alignment: .leading)

                let details = session.sets.map { "\(Int($0.weight))×\($0.reps)" }.joined(separator: "  ")
                Text(details)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(isExpanded ? nil : 1)

                Spacer()
                
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Theme.textTertiary)
                    .rotationEffect(.degrees(isExpanded ? -180 : 0))
            }
            
            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    Divider().background(Color.white.opacity(0.1))
                    
                    HStack {
                        Text(session.date.formatted(.dateTime.weekday(.wide).year()))
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.textSecondary)
                        Spacer()
                        if let rpe = session.rpe {
                            Text("RPE \(String(format: "%.1f", rpe))")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(.orange)
                        }
                    }
                    
                    if !session.notes.isEmpty {
                        Text(session.notes)
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.textTertiary)
                            .italic()
                    }
                }
                .padding(.top, 4)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Theme.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                isExpanded.toggle()
            }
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
