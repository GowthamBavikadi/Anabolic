import SwiftUI

// MARK: - Muscle Group Model

enum MuscleGroup: String, CaseIterable, Identifiable {
    // Front muscles
    case chest = "Chest"
    case shoulders = "Shoulders"
    case biceps = "Biceps"
    case abs = "Abs"
    case quads = "Quads"
    case forearms = "Forearms"

    // Back muscles
    case traps = "Traps"
    case lats = "Lats"
    case triceps = "Triceps"
    case lowerBack = "Lower Back"
    case glutes = "Glutes"
    case hamstrings = "Hamstrings"
    case calves = "Calves"

    var id: String { rawValue }

    var bodyPartFilter: String {
        switch self {
        case .chest:      return "Chest"
        case .shoulders:  return "Shoulders"
        case .biceps:     return "Biceps"
        case .abs:        return "Abs"
        case .quads:      return "Legs"
        case .forearms:   return "Forearms"
        case .traps:      return "Back"
        case .lats:       return "Back"
        case .triceps:    return "Triceps"
        case .lowerBack:  return "Back"
        case .glutes:     return "Legs"
        case .hamstrings: return "Legs"
        case .calves:     return "Legs"
        }
    }

    var exerciseKeywords: [String] {
        switch self {
        case .chest:      return ["bench", "chest", "fly", "pec", "crossover", "dip", "incline chest"]
        case .shoulders:  return ["shoulder", "lateral raise", "cable lateral", "front raise", "arnold", "overhead press", "rear delt", "reverse pec"]
        case .biceps:     return ["curl", "bicep", "chin", "concentration", "ez-bar", "hammer"]
        case .abs:        return ["crunch", "plank", "ab", "core", "sit-up", "leg raise", "russian twist", "mountain climber", "rollout"]
        case .quads:      return ["squat", "leg press", "leg extension", "lunge", "hack", "goblet"]
        case .forearms:   return ["wrist", "forearm", "grip", "farmer"]
        case .traps:      return ["shrug", "trap", "face pull"]
        case .lats:       return ["lat", "pull", "row", "pulldown", "straight arm"]
        case .triceps:    return ["tricep", "pushdown", "skull", "close-grip", "dip", "extension", "kickback"]
        case .lowerBack:  return ["deadlift", "hyper", "back extension", "good morning"]
        case .glutes:     return ["hip thrust", "glute", "bridge", "kickback", "hip abduction"]
        case .hamstrings: return ["rdl", "leg curl", "romanian", "hamstring", "seated leg curl"]
        case .calves:     return ["calf", "calf raise"]
        }
    }

    var icon: String {
        switch self {
        case .chest:      return "figure.strengthtraining.traditional"
        case .shoulders:  return "figure.arms.open"
        case .biceps:     return "dumbbell.fill"
        case .abs:        return "figure.core.training"
        case .quads:      return "figure.step.training"
        case .forearms:   return "hand.raised.fill"
        case .traps:      return "figure.climbing"
        case .lats:       return "figure.climbing"
        case .triceps:    return "dumbbell.fill"
        case .lowerBack:  return "figure.strengthtraining.functional"
        case .glutes:     return "figure.step.training"
        case .hamstrings: return "figure.step.training"
        case .calves:     return "figure.step.training"
        }
    }

    /// Vibrant gradient colors for each muscle group tile — Apple Health "Browse" style.
    var tileGradient: [Color] {
        switch self {
        case .chest:      return [Color(red: 1.0, green: 0.45, blue: 0.35), Color(red: 0.95, green: 0.6, blue: 0.3)]   // coral → orange
        case .shoulders:  return [Color(red: 0.85, green: 0.35, blue: 0.85), Color(red: 0.95, green: 0.5, blue: 0.7)]   // magenta → pink
        case .biceps:     return [Color(red: 0.55, green: 0.4, blue: 0.9), Color(red: 0.7, green: 0.5, blue: 1.0)]      // purple → lavender
        case .abs:        return [Color(red: 0.3, green: 0.75, blue: 0.95), Color(red: 0.2, green: 0.6, blue: 0.9)]     // sky blue
        case .quads:      return [Color(red: 0.95, green: 0.3, blue: 0.45), Color(red: 0.9, green: 0.45, blue: 0.5)]    // rose → salmon
        case .forearms:   return [Color(red: 0.3, green: 0.85, blue: 0.75), Color(red: 0.4, green: 0.9, blue: 0.65)]    // teal → mint
        case .traps:      return [Color(red: 0.45, green: 0.55, blue: 0.95), Color(red: 0.6, green: 0.65, blue: 1.0)]   // periwinkle
        case .lats:       return [Color(red: 0.2, green: 0.7, blue: 0.45), Color(red: 0.3, green: 0.85, blue: 0.55)]    // emerald → green
        case .triceps:    return [Color(red: 0.95, green: 0.65, blue: 0.2), Color(red: 1.0, green: 0.8, blue: 0.3)]     // amber → gold
        case .lowerBack:  return [Color(red: 0.4, green: 0.75, blue: 0.95), Color(red: 0.5, green: 0.85, blue: 1.0)]    // cerulean
        case .glutes:     return [Color(red: 0.95, green: 0.35, blue: 0.55), Color(red: 1.0, green: 0.55, blue: 0.45)]  // hot pink → coral
        case .hamstrings: return [Color(red: 0.3, green: 0.8, blue: 0.85), Color(red: 0.5, green: 0.9, blue: 0.8)]     // aqua → seafoam
        case .calves:     return [Color(red: 0.55, green: 0.35, blue: 0.85), Color(red: 0.75, green: 0.45, blue: 0.95)] // violet → orchid
        }
    }
}

// MARK: - Capsule Search Bar (pill shape, icon on right)

struct CapsuleSearchBar: View {
    @Binding var text: String
    var placeholder: String = "Search"

    var body: some View {
        HStack(spacing: 10) {
            TextField(placeholder, text: $text)
                .foregroundStyle(.white)
                .font(.body)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.textTertiary)
                        .font(.system(size: 16))
                }
            }
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.textSecondary)
                .font(.system(size: 18, weight: .medium))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .glassEffect()
        .clipShape(Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
        )
        .padding(.horizontal)
    }
}

// MARK: - Body Map View (Apple Health "Browse" Style)

struct BodyMapView: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    @State private var searchText = ""

    let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    private var filteredMuscles: [MuscleGroup] {
        guard !searchText.isEmpty else { return MuscleGroup.allCases }
        return MuscleGroup.allCases.filter {
            $0.rawValue.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    // MARK: Large Title
                    Text("Exercises")
                        .font(.system(size: 34, weight: .bold, design: .default))
                        .foregroundStyle(.white)
                        .padding(.horizontal)
                        .padding(.top, 8)

                    // MARK: Capsule Search Bar
                    CapsuleSearchBar(text: $searchText, placeholder: "Exercises")

                    // MARK: Section Title
                    Text("Muscle Groups")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal)
                        .padding(.top, 4)

                    // MARK: Colorful Grid
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(filteredMuscles) { muscle in
                            NavigationLink {
                                MuscleExerciseListView(muscle: muscle)
                            } label: {
                                MuscleGroupTile(muscle: muscle)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 120)
            }
            .background(Theme.background)
            .navigationBarHidden(true)
        }
    }
}

// MARK: - Muscle Group Tile (Apple Health style vibrant card)

private struct MuscleGroupTile: View {
    let muscle: MuscleGroup

    var body: some View {
        VStack(alignment: .leading) {
            // Icon
            Image(systemName: muscle.icon)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.black.opacity(0.7))

            Spacer(minLength: 20)

            // Label
            Text(muscle.rawValue)
                .font(.system(size: 15, weight: .semibold, design: .default))
                .foregroundStyle(.black.opacity(0.85))
                .multilineTextAlignment(.leading)
                .lineLimit(2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, minHeight: 110, alignment: .leading)
        .background(
            LinearGradient(
                colors: muscle.tileGradient,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
    }
}

// MARK: - Muscle Exercise List View (Apple Health detail page style)

struct MuscleExerciseListView: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    let muscle: MuscleGroup
    @State private var query = ""
    @State private var showingAddVariation = false
    @State private var exerciseToDelete: ExerciseDefinition?

    private var accentColor: Color { muscle.tileGradient.first ?? .orange }
    private var accentSecondary: Color { muscle.tileGradient.last ?? .orange }

    private var exercises: [ExerciseDefinition] {
        let all = workoutStore.exerciseCatalog
        var result = all.filter { $0.bodyPart == muscle.bodyPartFilter }

        result.sort { ex1, ex2 in
            let count1 = workoutStore.allSessions(for: ex1.name).count
            let count2 = workoutStore.allSessions(for: ex2.name).count
            if count1 == count2 {
                return ex1.name < ex2.name
            }
            return count1 > count2
        }

        if !query.isEmpty {
            return result.filter { $0.name.localizedCaseInsensitiveContains(query) }
        }
        return result
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {

                // MARK: - Dynamic Gradient Header
                ZStack(alignment: .bottomLeading) {
                    // Multi-stop gradient that flows and fades
                    ZStack {
                        LinearGradient(
                            colors: [
                                accentColor,
                                accentSecondary.opacity(0.6),
                                .clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )

                        // Accent glow orb
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [accentColor.opacity(0.4), .clear],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: 150
                                )
                            )
                            .frame(width: 300, height: 300)
                            .offset(x: 80, y: -60)
                            .blur(radius: 30)
                    }
                    .flexibleHeaderContent()
                    .ignoresSafeArea(edges: .top)

                    // Title + subtitle
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(exercises.count) exercises")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.7))
                        Text(muscle.rawValue)
                            .font(.system(size: 34, weight: .bold, design: .default))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 16)
                }

                VStack(alignment: .leading, spacing: 16) {

                    // MARK: Search Bar
                    CapsuleSearchBar(text: $query, placeholder: "Search exercises")

                    // MARK: Exercise Cards
                    VStack(spacing: 10) {
                        ForEach(exercises, id: \.id) { exercise in
                            SwipeToDeleteRow(
                                onDelete: {
                                    exerciseToDelete = exercise
                                }
                            ) {
                                NavigationLink {
                                    ExerciseLogView(exercise: exercise)
                                } label: {
                                    ExerciseVariationRow(
                                        exercise: exercise,
                                        sessionCount: workoutStore.allSessions(for: exercise.name).count,
                                        accentColor: accentColor,
                                        accentSecondary: accentSecondary,
                                        icon: muscle.icon
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal)

                    // MARK: Add Variation
                    Button {
                        showingAddVariation = true
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(accentColor)
                                .frame(width: 32, height: 32)
                                .background(accentColor.opacity(0.12), in: Circle())
                            Text("Add Variation")
                                .font(.body.weight(.medium))
                                .foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.textTertiary)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(accentColor.opacity(0.1), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal)
                }
                .padding(.top, 16)
                .padding(.bottom, 120)
            }
        }
        .flexibleHeaderScrollView()
        .scrollDismissesKeyboard(.immediately)
        .background(Theme.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .sheet(isPresented: $showingAddVariation) {
            AddExerciseView(initialName: "", initialBodyPart: muscle.bodyPartFilter, onCreated: { _ in })
                .environmentObject(workoutStore)
        }
        .confirmationDialog(
            "Delete \"\(exerciseToDelete?.name ?? "")\"?",
            isPresented: Binding(
                get: { exerciseToDelete != nil },
                set: { if !$0 { exerciseToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let exercise = exerciseToDelete {
                    withAnimation {
                        workoutStore.deleteExercise(named: exercise.name)
                    }
                    exerciseToDelete = nil
                }
            }
        } message: {
            Text("This exercise will be removed from the catalog. Logged sessions will not be deleted.")
        }
    }
}

// MARK: - Exercise Variation Row (premium card)

private struct ExerciseVariationRow: View {
    let exercise: ExerciseDefinition
    let sessionCount: Int
    let accentColor: Color
    let accentSecondary: Color
    let icon: String

    var body: some View {
        HStack(spacing: 14) {
            // Icon with gradient background
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(
                    LinearGradient(
                        colors: [accentColor.opacity(0.5), accentSecondary.opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                if sessionCount > 0 {
                    Text("\(sessionCount) session\(sessionCount == 1 ? "" : "s") logged")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textTertiary)
                }
            }

            Spacer()

            if sessionCount > 0 {
                Text("\(sessionCount)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(accentColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(accentColor.opacity(0.1), in: Capsule())
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.card)
                .overlay(
                    // Subtle gradient border on the left edge
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [accentColor.opacity(0.2), Color.white.opacity(0.04)],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }
}

// MARK: - Swipe-to-Delete Row

private struct SwipeToDeleteRow<Content: View>: View {
    let onDelete: () -> Void
    @ViewBuilder let content: Content
    @State private var offset: CGFloat = 0
    @State private var showingDelete = false

    private let deleteWidth: CGFloat = 80

    var body: some View {
        ZStack(alignment: .trailing) {
            // Delete button behind: fill the entire height of the row
            Color.red
                .overlay(alignment: .trailing) {
                    Button(action: onDelete) {
                        Image(systemName: "trash.fill")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(.white)
                            .frame(width: deleteWidth)
                            .frame(maxHeight: .infinity)
                    }
                }

            // Content on top
            content
                .background(Theme.card)
                .offset(x: offset)
                .gesture(
                    DragGesture(minimumDistance: 20, coordinateSpace: .local)
                        .onChanged { value in
                            // Ignore mostly vertical swipes
                            guard abs(value.translation.width) > abs(value.translation.height) else { return }
                            
                            withAnimation(.interactiveSpring) {
                                if showingDelete {
                                    // If already showing delete, translation is relative to the open state
                                    offset = min(0, max(-deleteWidth, -deleteWidth + value.translation.width))
                                } else {
                                    // If closed, translation is relative to 0
                                    offset = min(0, max(-deleteWidth, value.translation.width))
                                }
                            }
                        }
                        .onEnded { value in
                            // Ignore mostly vertical swipes
                            guard abs(value.translation.width) > abs(value.translation.height) else {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    offset = showingDelete ? -deleteWidth : 0
                                }
                                return
                            }
                            
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                let totalOffset = showingDelete ? -deleteWidth + value.translation.width : value.translation.width
                                let predictedOffset = totalOffset + value.predictedEndTranslation.width
                                
                                if predictedOffset < -deleteWidth / 2 {
                                    offset = -deleteWidth
                                    showingDelete = true
                                } else {
                                    offset = 0
                                    showingDelete = false
                                }
                            }
                        }
                )
        }
        .clipped()
    }
}

#Preview {
    BodyMapView().environmentObject(WorkoutStore())
}
