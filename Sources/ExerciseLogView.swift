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
    @State private var rpe: Double = 7.0
    @State private var notes: String = ""
    @State private var selectedGym: String = ""
    @State private var isAddingGymInline: Bool = false
    @State private var newGymName: String = ""
    @State private var didPreFill: Bool = false

    @FocusState private var focusedField: ExerciseField?

    private var muscle: MuscleGroup { exercise.primaryMuscle }
    private var previousSession: WorkoutLogEntry? { workoutStore.previousSession(for: exercise.name) }
    private var previousTop: SetEntry? { workoutStore.previousTopSet(for: exercise.name) }
    private var currentTop: DraftSetEntry? { sets.max(by: { ($0.weight ?? 0) < ($1.weight ?? 0) }) }
    private var delta: Double? {
        guard let prev = previousTop, let cur = currentTop, let curWeight = cur.weight, curWeight > 0 else { return nil }
        return curWeight - prev.weight
    }
    private var allSessions: [WorkoutLogEntry] { workoutStore.allSessions(for: exercise.name) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // MARK: - Previous Best & 1-Tap Progressive Overload Bar
                if let previousTop {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 8) {
                                    Text("PREVIOUS BEST")
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundStyle(Theme.textSecondary)
                                        .tracking(1.5)

                                    if let lastGym = previousSession?.gymName, !lastGym.isEmpty {
                                        HStack(spacing: 3) {
                                            Image(systemName: "mappin.and.ellipse")
                                                .font(.system(size: 9, weight: .bold))
                                            Text(lastGym)
                                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                        }
                                        .foregroundStyle(Theme.textPrimary.opacity(0.85))
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 2)
                                        .background(Theme.controlFill, in: Capsule())
                                    }
                                }

                                HStack(alignment: .firstTextBaseline, spacing: 6) {
                                    Text(formatWeight(previousTop.weight))
                                        .font(.system(size: 34, weight: .bold, design: .rounded))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("kg")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(Theme.textSecondary)
                                    Text("×")
                                        .font(.system(size: 17))
                                        .foregroundStyle(Theme.textTertiary)
                                    Text("\(previousTop.reps)")
                                        .font(.system(size: 34, weight: .bold, design: .rounded))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("reps")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }
                            Spacer()
                            if let delta {
                                VStack(spacing: 2) {
                                    Image(systemName: delta >= 0 ? "arrow.up.right" : "arrow.down.right")
                                        .font(.system(size: 13, weight: .bold))
                                    Text("\(delta >= 0 ? "+" : "")\(formatWeight(delta)) kg")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                }
                                .foregroundStyle(Theme.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(
                                    Theme.controlFill,
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                            }
                        }

                        // 1-Tap Meaningful Action Pills (Copy Last, +2.5kg, +1 Rep, Clear)
                        HStack(spacing: 8) {
                            Button {
                                applyLastSession()
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            } label: {
                                Label("Copy Last", systemImage: "doc.on.doc.fill")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.textPrimary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Theme.pill, in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Button {
                                nudgeAllSets(weightDelta: 2.5, repsDelta: 0)
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            } label: {
                                Text("+2.5 kg")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.textPrimary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Theme.controlFill, in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Button {
                                nudgeAllSets(weightDelta: 0, repsDelta: 1)
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            } label: {
                                Text("+1 Rep")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(muscle.primaryColor)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(muscle.primaryColor.opacity(0.18), in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Spacer()

                            Button {
                                clearAllSets()
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            } label: {
                                Text("Clear")
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Theme.textTertiary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Theme.card.opacity(0.90))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(Theme.border, lineWidth: 1)
                            )
                    )
                    .padding(.horizontal)
                }

                // MARK: - Gym Location (Recent Gyms Quick-Select + Inline Add Gym Option)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("GYM")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(Theme.textSecondary)
                            .tracking(1.5)
                        Spacer()
                        if !selectedGym.isEmpty {
                            Text(selectedGym)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.textPrimary.opacity(0.85))
                        }
                    }
                    .padding(.horizontal)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(workoutStore.recentGyms, id: \.self) { gym in
                                let isSelected = selectedGym.caseInsensitiveCompare(gym) == .orderedSame
                                Button {
                                    withAnimation(.spring(response: 0.26, dampingFraction: 0.85)) {
                                        if isSelected {
                                            selectedGym = ""
                                        } else {
                                            selectedGym = gym
                                            workoutStore.activeGymName = gym
                                        }
                                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: "mappin.and.ellipse")
                                            .font(.system(size: 10, weight: .bold))
                                        Text(gym)
                                            .font(.system(size: 12, weight: isSelected ? .bold : .medium, design: .rounded))
                                    }
                                    .foregroundStyle(isSelected ? Theme.invertedText : Theme.textPrimary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(
                                        isSelected ? Theme.invertedFill : Theme.card.opacity(0.94),
                                        in: Capsule()
                                    )
                                    .overlay(
                                        Capsule().strokeBorder(
                                            isSelected ? Theme.invertedFill : Theme.borderStrong,
                                            lineWidth: 1
                                        )
                                    )
                                }
                                .buttonStyle(.plain)
                                .contentShape(.contextMenuPreview, Capsule())
                                .contextMenu {
                                    Button(role: .destructive) {
                                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                            workoutStore.removeGym(gym)
                                            if selectedGym.caseInsensitiveCompare(gym) == .orderedSame {
                                                selectedGym = workoutStore.recentGyms.first ?? ""
                                            }
                                        }
                                    } label: {
                                        Label("Remove Gym", systemImage: "trash")
                                    }
                                }
                            }

                            Button {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                    isAddingGymInline.toggle()
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: isAddingGymInline ? "xmark" : "plus")
                                        .font(.system(size: 11, weight: .bold))
                                    Text(isAddingGymInline ? "Cancel" : "Add Gym")
                                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                                }
                                .foregroundStyle(Theme.textSecondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Theme.cardAlt, in: Capsule())
                                .overlay(Capsule().strokeBorder(Theme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal)
                    }

                    if isAddingGymInline {
                        HStack(spacing: 10) {
                            Image(systemName: "dumbbell.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary.opacity(0.75))
                                .frame(width: 30, height: 30)
                                .background(Theme.controlFill, in: Circle())

                            TextField("Gym name (e.g. Cult.fit, Gold's Gym)...", text: $newGymName)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                                .submitLabel(.done)
                                .onSubmit { saveNewGymInline() }

                            Button {
                                saveNewGymInline()
                            } label: {
                                Text("Add")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Theme.invertedText)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Theme.invertedFill, in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .disabled(newGymName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Theme.card.opacity(0.94), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Theme.borderStrong, lineWidth: 1)
                        )
                        .padding(.horizontal)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }

                // MARK: - Sets Stepper (horizontal 1...6 capsule selector)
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
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                }
                            } label: {
                                Text("\(count)")
                                    .font(.system(size: 17, weight: count == numberOfSets ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(count == numberOfSets ? Theme.textPrimary : Theme.textTertiary)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                                    .background {
                                        if count == numberOfSets {
                                            Capsule()
                                                .fill(Theme.controlFillStrong)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.vertical, 3)
                    .background(Theme.card.opacity(0.90), in: Capsule())
                    .overlay(Capsule().strokeBorder(Theme.border, lineWidth: 1))
                    .padding(.horizontal)
                }

                // MARK: - Set Inputs (Clean Table-like Inputs with Smart Set-1 Propagation)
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
                                .foregroundStyle(Theme.textPrimary)
                                .frame(width: 44, alignment: .leading)

                            Spacer()

                            // Weight field
                            HStack(spacing: 4) {
                                TextField("—", value: $set.weight, format: .number)
                                    .keyboardType(.decimalPad)
                                    .focused($focusedField, equals: .weight(id: set.id))
                                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Theme.textPrimary)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                    .onChange(of: set.weight) { _, newWeight in
                                        if index == 0, let w = newWeight, w > 0 {
                                            for i in 1..<sets.count where sets[i].weight == nil {
                                                sets[i].weight = w
                                            }
                                        }
                                    }
                                Text("kg")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Theme.textTertiary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 10)
                            .background(Theme.controlFillSubtle, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                            Spacer().frame(width: 8)

                            // Reps field
                            HStack(spacing: 4) {
                                TextField("—", value: $set.reps, format: .number)
                                    .keyboardType(.numberPad)
                                    .focused($focusedField, equals: .reps(id: set.id))
                                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Theme.textPrimary)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                    .onChange(of: set.reps) { _, newReps in
                                        if index == 0, let r = newReps, r > 0 {
                                            for i in 1..<sets.count where sets[i].reps == nil {
                                                sets[i].reps = r
                                            }
                                        }
                                    }
                                Text("reps")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Theme.textTertiary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 10)
                            .background(Theme.controlFillSubtle, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)

                        if index < sets.count - 1 {
                            Rectangle()
                                .fill(Theme.border)
                                .frame(height: 0.5)
                                .padding(.leading, 60)
                        }
                    }
                }
                .background(Theme.card.opacity(0.90), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Theme.border, lineWidth: 1)
                )
                .padding(.horizontal)

                // MARK: - Intensity (RPE) — Apple Clean Single-Tone Slider
                if workoutStore.rpeEnabled {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("INTENSITY (RPE)")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(Theme.textSecondary)
                                .tracking(1.5)
                            Spacer()
                            Text(String(format: "%.1f", rpe))
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.textPrimary)
                        }
                        .padding(.horizontal)

                        GeometryReader { geo in
                            let width = geo.size.width
                            let progress = max(0, min(1, (rpe - 1) / 9.0))

                            ZStack(alignment: .leading) {
                                // Track
                                Capsule()
                                    .fill(Theme.controlFill)
                                    .frame(height: 6)

                                Capsule()
                                    .fill(Theme.invertedFill)
                                    .frame(width: max(6, width * progress), height: 6)

                                // Thumb
                                Circle()
                                    .fill(Theme.invertedFill)
                                    .frame(width: 22, height: 22)
                                    .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
                                    .offset(x: max(0, min(width - 22, (width - 22) * progress)))
                                    .gesture(
                                        DragGesture(minimumDistance: 0)
                                            .onChanged { value in
                                                let newProgress = max(0, min(1, value.location.x / width))
                                                let rawRpe = 1 + newProgress * 9.0
                                                rpe = (rawRpe * 2).rounded() / 2.0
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
                        .foregroundStyle(Theme.textPrimary)
                        .padding(14)
                        .background(Theme.card.opacity(0.90), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Theme.border, lineWidth: 1)
                        )
                        .padding(.horizontal)
                }

                // MARK: - History (Recent & Older Sessions)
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
                                    NavigationLink {
                                        SessionDetailView(session: session)
                                    } label: {
                                        SessionCard(session: session)
                                    }
                                    .buttonStyle(.plain)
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
                                    CompactSessionRow(session: session)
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
        .background(
            DynamicMuscleAuroraBackground(
                primaryColor: muscle.primaryColor,
                secondaryColor: muscle.secondaryColor,
                intensity: 0.24
            )
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 30)
                .onEnded { value in
                    let isRightSwipe = value.translation.width > 65
                    let isHorizontal = abs(value.translation.width) > abs(value.translation.height) * 1.25
                    if isHorizontal && isRightSwipe {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        dismiss()
                    }
                }
        )
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !didPreFill else { return }
            didPreFill = true
            if let last = previousSession, !last.sets.isEmpty {
                let capped = Array(last.sets.prefix(6))
                numberOfSets = capped.count
                sets = capped.map { DraftSetEntry(weight: $0.weight, reps: $0.reps) }
                if let lastRpe = last.rpe {
                    rpe = lastRpe
                }
                if let lastGym = last.gymName, !lastGym.isEmpty {
                    selectedGym = lastGym
                }
            }
            if selectedGym.isEmpty {
                selectedGym = !workoutStore.activeGymName.isEmpty
                    ? workoutStore.activeGymName
                    : (workoutStore.recentGyms.first ?? "")
            }
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    save()
                } label: {
                    Text("Save")
                        .font(.body.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                }
            }
            ToolbarItemGroup(placement: .keyboard) {
                Button("-2.5") { adjustFocusedField(weightDelta: -2.5, repsDelta: -1) }
                    .font(.caption.weight(.bold))
                Button("+2.5") { adjustFocusedField(weightDelta: 2.5, repsDelta: 1) }
                    .font(.caption.weight(.bold))
                Spacer()
                Button(action: focusPrevious) {
                    Image(systemName: "chevron.up")
                        .font(.headline)
                }
                Button(action: focusNext) {
                    Image(systemName: "chevron.down")
                        .font(.headline)
                }
                Button("Done") { focusedField = nil }
                    .font(.body.weight(.semibold))
            }
        }
    }

    private func saveNewGymInline() {
        let trimmed = newGymName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        workoutStore.addGym(trimmed)
        selectedGym = trimmed
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            newGymName = ""
            isAddingGymInline = false
        }
    }

    private func formatWeight(_ w: Double) -> String {
        w == floor(w) ? "\(Int(w))" : String(format: "%.1f", w)
    }

    private func applyLastSession() {
        guard let last = previousSession, !last.sets.isEmpty else { return }
        let capped = Array(last.sets.prefix(6))
        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
            numberOfSets = capped.count
            sets = capped.map { DraftSetEntry(weight: $0.weight, reps: $0.reps) }
            if let lastRpe = last.rpe { rpe = lastRpe }
            if let lastGym = last.gymName, !lastGym.isEmpty { selectedGym = lastGym }
        }
    }

    private func nudgeAllSets(weightDelta: Double, repsDelta: Int) {
        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
            for i in sets.indices {
                if weightDelta != 0 {
                    let base = sets[i].weight ?? previousTop?.weight ?? 20
                    sets[i].weight = max(0, base + weightDelta)
                }
                if repsDelta != 0 {
                    let base = sets[i].reps ?? previousTop?.reps ?? 8
                    sets[i].reps = max(1, base + repsDelta)
                }
            }
        }
    }

    private func clearAllSets() {
        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
            sets = (0..<numberOfSets).map { _ in DraftSetEntry() }
        }
    }

    private func adjustFocusedField(weightDelta: Double, repsDelta: Int) {
        guard let focusedField else { return }
        switch focusedField {
        case .weight(let id):
            if let idx = sets.firstIndex(where: { $0.id == id }) {
                let cur = sets[idx].weight ?? previousTop?.weight ?? 20
                sets[idx].weight = max(0, cur + weightDelta)
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
        case .reps(let id):
            if let idx = sets.firstIndex(where: { $0.id == id }) {
                let cur = sets[idx].reps ?? previousTop?.reps ?? 8
                sets[idx].reps = max(1, cur + repsDelta)
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
        }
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
        let trimmedGym = selectedGym.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalSets = sets.map { $0.asSetEntry }.filter { $0.weight > 0 || $0.reps > 0 }
        guard !finalSets.isEmpty else { return }
        let entry = WorkoutLogEntry(
            exerciseName: exercise.name,
            bodyPart: exercise.bodyPart,
            date: Date(),
            sets: finalSets,
            rpe: workoutStore.rpeEnabled ? rpe : nil,
            notes: trimmedNotes,
            gymName: trimmedGym.isEmpty ? nil : trimmedGym
        )
        if !workoutStore.isSessionActive {
            workoutStore.startSession()
        }
        workoutStore.previewDayOffset = 0
        workoutStore.logEntry(entry)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
    }
}

// MARK: - Session Card (Recent Sessions)

private struct SessionCard: View {
    let session: WorkoutLogEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Theme.textPrimary.opacity(0.8))
                        .frame(width: 6, height: 6)
                    Text(session.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                }

                if let gym = session.gymName, !gym.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 9, weight: .bold))
                        Text(gym)
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Theme.controlFillSubtle, in: Capsule())
                }

                Spacer()
                if let rpe = session.rpe {
                    Text("RPE \(String(format: "%.0f", rpe))")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Theme.controlFill, in: Capsule())
                }
            }

            // Sets data
            HStack(spacing: 12) {
                ForEach(Array(session.sets.enumerated()), id: \.element.id) { index, set in
                    HStack(spacing: 3) {
                        Text("\(Int(set.weight))")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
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
        .padding(14)
        .background(Theme.card.opacity(0.90), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
    }
}

// MARK: - Compact Session Row (Older Sessions)

private struct CompactSessionRow: View {
    let session: WorkoutLogEntry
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
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(isExpanded ? nil : 1)

                Spacer()

                if let gym = session.gymName, !gym.isEmpty {
                    Text(gym)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.textTertiary)
                }

                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Theme.textTertiary)
                    .rotationEffect(.degrees(isExpanded ? -180 : 0))
            }

            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    Divider().background(Theme.border)

                    HStack {
                        Text(session.date.formatted(.dateTime.weekday(.wide).year()))
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.textSecondary)
                        Spacer()
                        if let rpe = session.rpe {
                            Text("RPE \(String(format: "%.1f", rpe))")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.textPrimary)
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

// MARK: - Session Detail View

struct SessionDetailView: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    let session: WorkoutLogEntry

    @State private var isEditing = false
    @State private var editedSets: [DraftSetEntry] = []
    @State private var editedNotes: String = ""
    @State private var editedGym: String = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // RPE & Gym Display
                HStack(spacing: 12) {
                    if let rpe = session.rpe {
                        HStack(spacing: 6) {
                            Text("RPE")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.textSecondary)
                            Text(String(format: "%.1f", rpe))
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Theme.controlFill, in: Capsule())
                        }
                    }

                    if !isEditing, let gym = session.gymName, !gym.isEmpty {
                        HStack(spacing: 5) {
                            Image(systemName: "mappin.and.ellipse")
                                .font(.system(size: 11, weight: .bold))
                            Text(gym)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(Theme.textPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Theme.controlFill, in: Capsule())
                    }
                }

                if isEditing {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("GYM")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(Theme.textSecondary)
                            .tracking(1.5)

                        TextField("Gym name", text: $editedGym)
                            .font(.body)
                            .foregroundStyle(Theme.textPrimary)
                            .padding(14)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(Theme.border, lineWidth: 1)
                            )
                    }
                }

                // Notes
                VStack(alignment: .leading, spacing: 10) {
                    Text("NOTES")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.textSecondary)
                        .tracking(1.5)

                    if isEditing {
                        TextField("How did it feel?", text: $editedNotes, axis: .vertical)
                            .font(.body)
                            .foregroundStyle(Theme.textPrimary)
                            .padding(14)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(Theme.border, lineWidth: 1)
                            )
                    } else {
                        if session.notes.isEmpty {
                            Text("No notes")
                                .font(.body)
                                .foregroundStyle(Theme.textTertiary)
                                .italic()
                        } else {
                            Text(session.notes)
                                .font(.body)
                                .foregroundStyle(Theme.textPrimary)
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }

                // Sets
                VStack(alignment: .leading, spacing: 10) {
                    Text("SETS")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.textSecondary)
                        .tracking(1.5)

                    VStack(spacing: 0) {
                        if isEditing {
                            ForEach($editedSets) { $set in
                                HStack {
                                    Text("\((editedSets.firstIndex(where: { $0.id == set.id }) ?? 0) + 1)")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(Theme.textPrimary)
                                        .frame(width: 24, alignment: .leading)
                                    TextField("Weight", value: $set.weight, format: .number)
                                        .keyboardType(.decimalPad)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(Theme.textPrimary)
                                        .multilineTextAlignment(.trailing)
                                    Text("kg")
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.textTertiary)
                                        .frame(width: 30, alignment: .leading)

                                    Spacer()

                                    TextField("Reps", value: $set.reps, format: .number)
                                        .keyboardType(.numberPad)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(Theme.textPrimary)
                                        .multilineTextAlignment(.trailing)
                                    Text("reps")
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.textTertiary)
                                        .frame(width: 40, alignment: .leading)
                                }
                                .padding(.vertical, 12)
                                .padding(.horizontal, 16)
                                Divider().background(Theme.border)
                            }
                        } else {
                            ForEach(Array(session.sets.enumerated()), id: \.element.id) { index, set in
                                HStack {
                                    Text("\(index + 1)")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(Theme.textPrimary)
                                        .frame(width: 24, alignment: .leading)

                                    Text("\(Int(set.weight))")
                                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("kg")
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.textTertiary)

                                    Spacer()

                                    Text("\(set.reps)")
                                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("reps")
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.textTertiary)
                                }
                                .padding(.vertical, 12)
                                .padding(.horizontal, 16)

                                if index < session.sets.count - 1 {
                                    Divider().background(Theme.border)
                                }
                            }
                        }
                    }
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Theme.border, lineWidth: 1)
                    )
                }

                if isEditing {
                    Button {
                        workoutStore.deleteEntry(session)
                        dismiss()
                    } label: {
                        Text("Delete Session")
                            .font(.body.weight(.medium))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .padding(.top, 10)
                }
            }
            .padding(20)
        }
        .background(Theme.background)
        .navigationTitle(session.date.formatted(.dateTime.weekday(.wide).month().day()))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if isEditing {
                    Button("Done") {
                        saveEdits()
                    }
                    .font(.body.bold())
                } else {
                    Button {
                        startEditing()
                    } label: {
                        Image(systemName: "pencil")
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
            }
        }
    }

    private func startEditing() {
        editedSets = session.sets.map { DraftSetEntry(id: $0.id, weight: $0.weight, reps: $0.reps) }
        editedNotes = session.notes
        editedGym = session.gymName ?? ""
        isEditing = true
    }

    private func saveEdits() {
        var updated = session
        updated.sets = editedSets.map { $0.asSetEntry }.filter { $0.weight > 0 || $0.reps > 0 }
        updated.notes = editedNotes
        let trimmedGym = editedGym.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.gymName = trimmedGym.isEmpty ? nil : trimmedGym
        workoutStore.updateEntry(updated)
        isEditing = false
    }
}

#Preview {
    NavigationStack {
        ExerciseLogView(exercise: ExerciseDefinition(name: "Lat Pulldown", bodyPart: "Pull"))
            .environmentObject(WorkoutStore())
    }
    .preferredColorScheme(.dark)
}
