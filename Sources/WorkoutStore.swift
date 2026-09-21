import Foundation

final class WorkoutStore: ObservableObject {
    @Published var exerciseCatalog: [ExerciseDefinition]
    @Published var entries: [WorkoutLogEntry]
    @Published var personalRecords: [String: PersonalRecord]
    @Published var rpeEnabled: Bool {
        didSet { persist() }
    }

    private struct PersistedData: Codable {
        var exerciseCatalog: [ExerciseDefinition]
        var entries: [WorkoutLogEntry]
        var personalRecords: [String: PersonalRecord]
        var rpeEnabled: Bool
    }

    private var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("workout_data.json")
    }

    init() {
        if let data = try? Data(contentsOf: FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("workout_data.json")),
           let loaded = try? JSONDecoder().decode(PersistedData.self, from: data) {
            exerciseCatalog = loaded.exerciseCatalog
            entries = loaded.entries
            personalRecords = loaded.personalRecords
            rpeEnabled = loaded.rpeEnabled
        } else {
            exerciseCatalog = WorkoutStore.seedExercises()
            entries = []
            personalRecords = [:]
            rpeEnabled = true
        }
    }

    // Single small JSON file on disk — no network, no API, minimal memory footprint.
    // Called after every mutation so data survives force-quits and restarts.
    private func persist() {
        let data = PersistedData(
            exerciseCatalog: exerciseCatalog, entries: entries,
            personalRecords: personalRecords, rpeEnabled: rpeEnabled
        )
        guard let encoded = try? JSONEncoder().encode(data) else { return }
        try? encoded.write(to: fileURL, options: .atomic)
    }

    func deleteEntry(_ entry: WorkoutLogEntry) {
        entries.removeAll { $0.id == entry.id }
        persist()
    }

    // Distinct exercises that have at least one logged entry, most recently logged first —
    // this drives the square-tile grid on the Workout home screen.
    var loggedExercises: [ExerciseDefinition] {
        var seen = Set<String>()
        var result: [ExerciseDefinition] = []
        for entry in entries.sorted(by: { $0.date > $1.date }) {
            guard !seen.contains(entry.exerciseName) else { continue }
            seen.insert(entry.exerciseName)
            let match = exerciseCatalog.first { $0.name == entry.exerciseName }
                ?? ExerciseDefinition(name: entry.exerciseName, bodyPart: entry.bodyPart)
            result.append(match)
        }
        return result
    }

    func addCustomExercise(name: String, bodyPart: String) -> ExerciseDefinition {
        if let existing = exerciseCatalog.first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) {
            return existing
        }
        let exercise = ExerciseDefinition(name: name, bodyPart: bodyPart)
        exerciseCatalog.append(exercise)
        persist()
        return exercise
    }

    func recentSessions(for exerciseName: String, limit: Int = 5) -> [WorkoutLogEntry] {
        entries
            .filter { $0.exerciseName == exerciseName }
            .sorted { $0.date > $1.date }
            .prefix(limit)
            .map { $0 }
    }

    func previousTopSet(for exerciseName: String) -> SetEntry? {
        entries
            .filter { $0.exerciseName == exerciseName }
            .sorted { $0.date > $1.date }
            .first?.topSet
    }

    func logEntry(_ entry: WorkoutLogEntry) {
        entries.append(entry)
        updatePersonalRecord(for: entry)
        persist()
    }

    private func updatePersonalRecord(for entry: WorkoutLogEntry) {
        guard let top = entry.topSet else { return }
        if let existing = personalRecords[entry.exerciseName], existing.bestWeight >= top.weight {
            return
        }
        personalRecords[entry.exerciseName] = PersonalRecord(
            exerciseName: entry.exerciseName, bestWeight: top.weight, reps: top.reps, date: entry.date
        )
    }

    // Expanded catalog covering common gym variations across the PPL split
    static func seedExercises() -> [ExerciseDefinition] {
        [
            // Push
            ExerciseDefinition(name: "Bench Press", bodyPart: "Push"),
            ExerciseDefinition(name: "Incline Bench Press", bodyPart: "Push"),
            ExerciseDefinition(name: "Decline Bench Press", bodyPart: "Push"),
            ExerciseDefinition(name: "Incline Dumbbell Press", bodyPart: "Push"),
            ExerciseDefinition(name: "Flat Dumbbell Press", bodyPart: "Push"),
            ExerciseDefinition(name: "Overhead Press", bodyPart: "Push"),
            ExerciseDefinition(name: "Arnold Press", bodyPart: "Push"),
            ExerciseDefinition(name: "Dumbbell Shoulder Press", bodyPart: "Push"),
            ExerciseDefinition(name: "Lateral Raise", bodyPart: "Push"),
            ExerciseDefinition(name: "Front Raise", bodyPart: "Push"),
            ExerciseDefinition(name: "Cable Crossover", bodyPart: "Push"),
            ExerciseDefinition(name: "Chest Fly", bodyPart: "Push"),
            ExerciseDefinition(name: "Pec Deck", bodyPart: "Push"),
            ExerciseDefinition(name: "Dips", bodyPart: "Push"),
            ExerciseDefinition(name: "Tricep Pushdown", bodyPart: "Push"),
            ExerciseDefinition(name: "Overhead Tricep Extension", bodyPart: "Push"),
            ExerciseDefinition(name: "Skull Crushers", bodyPart: "Push"),
            ExerciseDefinition(name: "Close-Grip Bench Press", bodyPart: "Push"),

            // Pull
            ExerciseDefinition(name: "Lat Pulldown", bodyPart: "Pull"),
            ExerciseDefinition(name: "Wide-Grip Lat Pulldown", bodyPart: "Pull"),
            ExerciseDefinition(name: "Close-Grip Lat Pulldown", bodyPart: "Pull"),
            ExerciseDefinition(name: "Pull Up", bodyPart: "Pull"),
            ExerciseDefinition(name: "Chin Up", bodyPart: "Pull"),
            ExerciseDefinition(name: "Barbell Row", bodyPart: "Pull"),
            ExerciseDefinition(name: "T-Bar Row", bodyPart: "Pull"),
            ExerciseDefinition(name: "Seated Cable Row", bodyPart: "Pull"),
            ExerciseDefinition(name: "One-Arm Dumbbell Row", bodyPart: "Pull"),
            ExerciseDefinition(name: "Face Pull", bodyPart: "Pull"),
            ExerciseDefinition(name: "Reverse Fly", bodyPart: "Pull"),
            ExerciseDefinition(name: "Shrugs", bodyPart: "Pull"),
            ExerciseDefinition(name: "Bicep Curl", bodyPart: "Pull"),
            ExerciseDefinition(name: "Hammer Curl", bodyPart: "Pull"),
            ExerciseDefinition(name: "Preacher Curl", bodyPart: "Pull"),
            ExerciseDefinition(name: "Cable Curl", bodyPart: "Pull"),

            // Legs
            ExerciseDefinition(name: "Squat", bodyPart: "Legs"),
            ExerciseDefinition(name: "Front Squat", bodyPart: "Legs"),
            ExerciseDefinition(name: "Deadlift", bodyPart: "Legs"),
            ExerciseDefinition(name: "Romanian Deadlift", bodyPart: "Legs"),
            ExerciseDefinition(name: "Bulgarian Split Squat", bodyPart: "Legs"),
            ExerciseDefinition(name: "Walking Lunge", bodyPart: "Legs"),
            ExerciseDefinition(name: "Leg Press", bodyPart: "Legs"),
            ExerciseDefinition(name: "Hack Squat", bodyPart: "Legs"),
            ExerciseDefinition(name: "Leg Extension", bodyPart: "Legs"),
            ExerciseDefinition(name: "Leg Curl", bodyPart: "Legs"),
            ExerciseDefinition(name: "Hip Thrust", bodyPart: "Legs"),
            ExerciseDefinition(name: "Calf Raise", bodyPart: "Legs"),
            ExerciseDefinition(name: "Seated Calf Raise", bodyPart: "Legs")
        ]
    }

    // Each exercise gets its own SF Symbol (system vector icon — zero storage cost,
    // no bundled images, no API) so tiles look visually distinct from one another.
    static func icon(forExercise name: String) -> String {
        let map: [String: String] = [
            "Bench Press": "arrow.up.and.down.circle.fill",
            "Incline Bench Press": "arrow.up.forward.circle.fill",
            "Decline Bench Press": "arrow.down.forward.circle.fill",
            "Incline Dumbbell Press": "arrow.up.forward.square.fill",
            "Flat Dumbbell Press": "rectangle.fill",
            "Overhead Press": "arrow.up.to.line.circle.fill",
            "Arnold Press": "arrow.triangle.2.circlepath.circle.fill",
            "Dumbbell Shoulder Press": "arrow.up.circle.fill",
            "Lateral Raise": "arrow.left.and.right.circle.fill",
            "Front Raise": "arrow.up.circle",
            "Cable Crossover": "arrow.triangle.crossing.circle.fill",
            "Chest Fly": "figure.arms.open",
            "Pec Deck": "rectangle.compress.vertical",
            "Dips": "arrow.down.to.line.circle.fill",
            "Tricep Pushdown": "arrow.down.circle.fill",
            "Overhead Tricep Extension": "arrow.up.and.down.and.sparkles",
            "Skull Crushers": "bolt.fill",
            "Close-Grip Bench Press": "arrow.up.and.down.square.fill",

            "Lat Pulldown": "arrow.down.circle.fill",
            "Wide-Grip Lat Pulldown": "arrow.down.left.and.arrow.up.right.circle.fill",
            "Close-Grip Lat Pulldown": "arrow.down.square.fill",
            "Pull Up": "arrow.up.circle",
            "Chin Up": "chevron.up.circle.fill",
            "Barbell Row": "minus.circle.fill",
            "T-Bar Row": "t.circle.fill",
            "Seated Cable Row": "chair.fill",
            "One-Arm Dumbbell Row": "hand.raised.fill",
            "Face Pull": "arrow.backward.circle.fill",
            "Reverse Fly": "arrow.left.and.right.square.fill",
            "Shrugs": "arrow.up.square.fill",
            "Bicep Curl": "figure.strengthtraining.traditional",
            "Hammer Curl": "hammer.fill",
            "Preacher Curl": "book.closed.fill",
            "Cable Curl": "cable.connector",

            "Squat": "arrow.down.and.line.horizontal.and.arrow.up",
            "Front Squat": "arrow.down.to.line",
            "Deadlift": "arrow.up.and.down",
            "Romanian Deadlift": "arrow.up.right.and.arrow.down.left",
            "Bulgarian Split Squat": "figure.step.training",
            "Walking Lunge": "figure.walk",
            "Leg Press": "arrow.left.and.right.square",
            "Hack Squat": "square.stack.fill",
            "Leg Extension": "arrow.up.right.circle",
            "Leg Curl": "arrow.down.left.circle",
            "Hip Thrust": "arrow.up.circle.fill",
            "Calf Raise": "arrow.up.to.line",
            "Seated Calf Raise": "chair"
        ]
        if let icon = map[name] { return icon }
        // Fallback for custom-added exercises not in the curated map above
        switch name {
        case _ where name.localizedCaseInsensitiveContains("push"): return "arrow.up.circle.fill"
        case _ where name.localizedCaseInsensitiveContains("pull"): return "arrow.down.circle.fill"
        default: return "dumbbell.fill"
        }
    }
}

