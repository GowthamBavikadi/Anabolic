import Foundation

struct ExerciseDefinition: Identifiable, Hashable, Codable {
    let id = UUID()
    var name: String
    var bodyPart: String
}

struct SetEntry: Identifiable, Hashable, Codable {
    let id = UUID()
    var weight: Double
    var reps: Int
}

struct WorkoutLogEntry: Identifiable, Hashable, Codable {
    let id = UUID()
    var exerciseName: String
    var bodyPart: String
    var date: Date
    var sets: [SetEntry]
    var rpe: Double?
    var notes: String

    var topSet: SetEntry? { sets.max(by: { $0.weight < $1.weight }) }
}

struct PersonalRecord: Identifiable, Hashable, Codable {
    let id = UUID()
    var exerciseName: String
    var bestWeight: Double
    var reps: Int
    var date: Date

    // Epley formula, same estimate style as the "Est.1RM" column in the trainer's sheet
    var estimated1RM: Double { bestWeight * (1 + Double(reps) / 30.0) }
}

