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

// Distinct vibrant color per body part, used for icon badges throughout Workout —
// mirrors how Apple Health color-codes different metric categories.
enum BodyPartColor {
    static func color(for bodyPart: String) -> Color {
        switch bodyPart {
        case "Push": return .blue
        case "Pull": return .purple
        case "Legs": return HealthRingColors.protein
        default: return .orange
        }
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
            }
            .background(Theme.background)
            .navigationBarHidden(true)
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

private struct HeaderRow: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                NavigationLink {
                    WorkoutSettingsView()
                } label: {
                    IconBadge(systemName: "gearshape.fill", color: .orange)
                }
                Spacer()
                NavigationLink {
                    PersonalRecordsView()
                } label: {
                    IconBadge(systemName: "trophy.fill", color: .orange)
                }
            }
            Text("Workout")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }
}

private struct IconBadge: View {
    let systemName: String
    let color: Color

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: 40, height: 40)
            .background(color.opacity(0.16), in: Circle())
    }
}

private struct SearchField: View {
    @Binding var query: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.textSecondary)
            TextField("Search exercises", text: $query)
                .foregroundStyle(.white)
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.textTertiary)
                }
            }
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal)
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
    private var color: Color { BodyPartColor.color(for: exercise.bodyPart) }

    var body: some View {
        GlassCard {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(color.opacity(0.18))
                    Image(systemName: WorkoutStore.icon(forExercise: exercise.name))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(color)
                }
                .frame(width: 34, height: 34)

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
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12), GridItem(.flexible())]

    var body: some View {
        if workoutStore.loggedExercises.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "dumbbell.fill")
                    .font(.title)
                    .foregroundStyle(Theme.textTertiary)
                Text("Search an exercise above to log your first set")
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

// GeometryReader gives the tile the EXACT width of its grid column, then forces
// a matching height — guarantees a true square that fills its 1/3 slot, rather
// than relying on aspectRatio(.fit), which shrinks to the content's small
// natural height instead of the column's actual width.
private struct ExerciseSquareTile: View {
    let exercise: ExerciseDefinition
    private var color: Color { BodyPartColor.color(for: exercise.bodyPart) }

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 12) {
                ZStack {
                    Circle().fill(color.opacity(0.18))
                    Image(systemName: WorkoutStore.icon(forExercise: exercise.name))
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(color)
                }
                .frame(width: 48, height: 48)

                Text(exercise.name)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
            }
            .frame(width: geo.size.width, height: geo.size.width)
            .padding(12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
            )
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

#Preview {
    WorkoutView().environmentObject(WorkoutStore())
}
