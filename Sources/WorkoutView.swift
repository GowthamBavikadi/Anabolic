import SwiftUI

// MARK: - Shared Design Components (available to the whole module)

/// Apple Health–style icon badge: RoundedRectangle with a soft gradient fill and an SF Symbol centred.
struct HealthBadge: View {
    let icon: String
    let colors: [Color]
    var size: CGFloat = 40
    var iconSize: CGFloat = 17

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: colors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: colors.first?.opacity(0.32) ?? .black.opacity(0.1), radius: size * 0.12, x: 0, y: size * 0.05)

            Image(systemName: icon)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

/// Applies the standard Apple dark elevated card background + subtle specular border.
extension View {
    func healthCard(radius: CGFloat = 20) -> some View {
        self
            .background(Theme.card, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1)
            )
    }
}

/// Standard card for content with a subtle border.
struct ContentCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Theme.borderStrong, lineWidth: 1)
            )
    }
}

// MARK: - Unified Body-Part Color System (Delegated to MuscleGroup Apple HIG Palette)

enum BodyPartColor {
    static func colors(for bodyPart: String) -> [Color] {
        MuscleGroup.resolve(from: bodyPart).tileGradient
    }

    static func color(for bodyPart: String) -> Color {
        colors(for: bodyPart).first ?? .orange
    }
}

// MARK: - WorkoutView

struct WorkoutView: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    @State private var query = ""
    @State private var showingAddExercise = false
    @State private var navigateTo: ExerciseDefinition?

    private var filteredExercises: [ExerciseDefinition] {
        guard !query.isEmpty else { return [] }
        return workoutStore.exerciseCatalog.filter {
            $0.name.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    HeaderRow()
                    SearchField(query: $query)

                    if query.isEmpty {
                        LoggedExercisesGrid(workoutStore: workoutStore)
                    } else {
                        SearchResultsSection(
                            exercises: filteredExercises,
                            query: query,
                            onAddNew: { showingAddExercise = true }
                        )
                    }
                }
                .padding(.bottom, 20)
                .safeAreaPadding(.bottom, 100)
            }
            .background(Theme.background)
            .navigationBarHidden(true)
            .sheet(isPresented: $showingAddExercise) {
                AddExerciseView(initialName: query) { created in
                    navigateTo = created
                }
                .environmentObject(workoutStore)
            }
            .navigationDestination(item: $navigateTo) { exercise in
                ExerciseLogView(exercise: exercise)
            }
        }
    }
}

// MARK: - Header

private struct HeaderRow: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                NavigationLink {
                    WorkoutSettingsView()
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.title2)
                        .foregroundStyle(.blue)
                        .padding(8)
                }
                Spacer()
                NavigationLink {
                    PersonalRecordsView()
                } label: {
                    Image("trophy_icon")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(Theme.textPrimary)
                        .frame(width: 24, height: 24)
                        .padding(8)
                }
            }
            Text("Workout Categories")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .tracking(-0.5)
                .foregroundStyle(Theme.textPrimary)
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }
}

// MARK: - Search Field

private struct SearchField: View {
    @Binding var query: String

    var body: some View {
        CapsuleSearchBar(text: $query, placeholder: "Search exercises")
    }
}

// MARK: - Search Results

private struct SearchResultsSection: View {
    let exercises: [ExerciseDefinition]
    let query: String
    let onAddNew: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            ForEach(exercises) { exercise in
                NavigationLink {
                    ExerciseLogView(exercise: exercise)
                } label: {
                    ExerciseRow(exercise: exercise)
                }
                .buttonStyle(.plain)
            }

            if exercises.isEmpty {
                Text("No matching exercise")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textTertiary)
                    .padding(.top, 20)
            }

            Button(action: onAddNew) {
                ContentCard {
                    HStack {
                        Image(systemName: "plus.circle.fill").foregroundStyle(HealthRingColors.protein)
                        Text(query.isEmpty ? "Add new exercise" : "Add \"\(query)\" as new exercise")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal)
    }
}

// MARK: - Exercise Row (search results / list)

private struct ExerciseRow: View {
    let exercise: ExerciseDefinition

    var body: some View {
        ContentCard {
            HStack(spacing: 12) {
                HealthBadge(
                    icon: WorkoutStore.icon(forExercise: exercise.name),
                    colors: BodyPartColor.colors(for: exercise.bodyPart),
                    size: 36,
                    iconSize: 15
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.textPrimary)
                    Text(exercise.bodyPart)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
            }
        }
    }
}

// MARK: - Logged Exercises Grid

private struct LoggedExercisesGrid: View {
    @ObservedObject var workoutStore: WorkoutStore
    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible())
    ]

    var body: some View {
        if workoutStore.loggedExercises.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "dumbbell.fill")
                    .font(.title)
                    .foregroundStyle(Theme.textTertiary)
                Text("Search an exercise above\nto log your first set")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textTertiary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 40)
            .padding(.top, 60)
        } else {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(workoutStore.loggedExercises) { exercise in
                    NavigationLink {
                        ExerciseLogView(exercise: exercise)
                    } label: {
                        ExerciseSquareTile(exercise: exercise)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - Exercise Category Tile

private struct ExerciseSquareTile: View {
    let exercise: ExerciseDefinition

    var body: some View {
        VStack(alignment: .leading) {
            Image(systemName: WorkoutStore.icon(forExercise: exercise.name))
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.black)

            Spacer(minLength: 24)

            Text(exercise.name)
                .font(.system(size: 16, weight: .semibold, design: .default))
                .foregroundStyle(.black)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            BodyPartColor.color(for: exercise.bodyPart),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
    }
}

#Preview {
    WorkoutView().environmentObject(WorkoutStore())
}
