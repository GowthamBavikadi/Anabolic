import SwiftUI

struct GlassCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
            )
    }
}

struct WorkoutView: View {
    @EnvironmentObject var workoutStore: WorkoutStore
    @State private var query = ""
    @State private var showingAddExercise = false
    @State private var navigateTo: ExerciseDefinition?

    private var filteredExercises: [ExerciseDefinition] {
        guard !query.isEmpty else { return [] }
        return workoutStore.exerciseCatalog.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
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
                .padding(.top, 8)
            }
            .background(Theme.background)
            .navigationTitle("Workout")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search exercises")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        WorkoutSettingsView()
                    } label: {
                        Image(systemName: "gearshape.fill")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        PersonalRecordsView()
                    } label: {
                        Image(systemName: "trophy.fill")
                    }
                }
            }
            .sheet(isPresented: $showingAddExercise) {
                AddExerciseView(initialName: query) { created in
                    navigateTo = created
                }
            }
            .navigationDestination(item: $navigateTo) { exercise in
                ExerciseLogView(exercise: exercise)
            }
        }
    }
}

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
                GlassCard {
                    HStack {
                        Image(systemName: "plus.circle.fill").foregroundStyle(.orange)
                        Text(query.isEmpty ? "Add new exercise" : "Add \"\(query)\" as new exercise")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white)
                        Spacer()
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal)
    }
}

private struct ExerciseRow: View {
    let exercise: ExerciseDefinition

    var body: some View {
        GlassCard {
            HStack {
                Image(systemName: WorkoutStore.icon(forExercise: exercise.name))
                    .font(.title3)
                    .foregroundStyle(.orange)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name).font(.subheadline.weight(.medium)).foregroundStyle(.white)
                    Text(exercise.bodyPart).font(.caption).foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.textTertiary)
            }
        }
    }
}

private struct LoggedExercisesGrid: View {
    @ObservedObject var workoutStore: WorkoutStore
    private let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        if workoutStore.loggedExercises.isEmpty {
            VStack(spacing: 6) {
                Image(systemName: "dumbbell.fill")
                    .font(.title)
                    .foregroundStyle(Theme.textTertiary)
                Text("Search an exercise above to log your first set")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(.top, 60)
        } else {
            LazyVGrid(columns: columns, spacing: 10) {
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

private struct ExerciseSquareTile: View {
    let exercise: ExerciseDefinition

    var body: some View {
        VStack(spacing: 8) {
            Text(exercise.name)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)

            Image(systemName: WorkoutStore.icon(forExercise: exercise.name))
                .font(.title2)
                .foregroundStyle(.orange)
        }
        .frame(maxWidth: .infinity)
        .aspectRatio(1, contentMode: .fit)
        .padding(8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        )
    }
}

#Preview {
    WorkoutView().environmentObject(WorkoutStore())
}

