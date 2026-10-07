import Foundation
import SwiftUI
import SwiftData

@MainActor
final class WorkoutStore: ObservableObject {
    @Published var exerciseCatalog: [ExerciseDefinition] = []
    @Published var entries: [WorkoutLogEntry] = []
    @Published var personalRecords: [String: PersonalRecord] = [:]
    @Published var rpeEnabled: Bool = true {
        didSet { UserDefaults.standard.set(rpeEnabled, forKey: "rpeEnabled") }
    }

    private var modelContext: ModelContext

    init(context: ModelContext) {
        self.modelContext = context
        self.rpeEnabled = UserDefaults.standard.bool(forKey: "rpeEnabled")
        migrateJSONIfNeeded()
        refresh()
    }
    
    // Fallback initializer for previews
    init() {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: SDFoodEntry.self, SDWaterEntry.self, SDFavoriteFood.self, SDNutritionGoal.self, SDExerciseDefinition.self, SDWorkoutLogEntry.self, SDPersonalRecord.self, configurations: config)
        self.modelContext = container.mainContext
        refresh()
    }

    private func migrateJSONIfNeeded() {
        let fileURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("workout_data.json")
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        
        struct LegacyPersistedData: Codable {
            var exerciseCatalog: [ExerciseDefinition]
            var entries: [WorkoutLogEntry]
            var personalRecords: [String: PersonalRecord]
            var rpeEnabled: Bool
        }
        
        if let data = try? Data(contentsOf: fileURL),
           let loaded = try? JSONDecoder().decode(LegacyPersistedData.self, from: data) {
            
            self.rpeEnabled = loaded.rpeEnabled
            
            for def in loaded.exerciseCatalog {
                modelContext.insert(SDExerciseDefinition(def: def))
            }
            
            for entry in loaded.entries {
                modelContext.insert(SDWorkoutLogEntry(entry: entry))
            }
            
            for (_, pr) in loaded.personalRecords {
                modelContext.insert(SDPersonalRecord(pr: pr))
            }
            
            try? modelContext.save()
            try? FileManager.default.removeItem(at: fileURL)
        }
    }
    
    func refresh() {
        // Load PRs
        let prDescriptor = FetchDescriptor<SDPersonalRecord>()
        let sdPRs = (try? modelContext.fetch(prDescriptor)) ?? []
        self.personalRecords = sdPRs.reduce(into: [String: PersonalRecord]()) { result, sdPR in
            result[sdPR.exerciseName] = sdPR.asStruct
        }
        
        // Load Catalog
        let catalogDescriptor = FetchDescriptor<SDExerciseDefinition>()
        let sdCatalog = (try? modelContext.fetch(catalogDescriptor)) ?? []
        if sdCatalog.isEmpty {
            self.exerciseCatalog = WorkoutStore.seedExercises()
            for def in self.exerciseCatalog {
                modelContext.insert(SDExerciseDefinition(def: def))
            }
            try? modelContext.save()
        } else {
            self.exerciseCatalog = sdCatalog.map { $0.asStruct }
            
            // Migration: update existing exercises to the new strict body parts
            let seeded = WorkoutStore.seedExercises()
            var changed = false
            for (index, ex) in self.exerciseCatalog.enumerated() {
                if let seed = seeded.first(where: { $0.name == ex.name }), seed.bodyPart != ex.bodyPart {
                    self.exerciseCatalog[index].bodyPart = seed.bodyPart
                    if let sdEx = sdCatalog.first(where: { $0.name == ex.name }) {
                        sdEx.bodyPart = seed.bodyPart
                        changed = true
                    }
                }
            }
            if changed { try? modelContext.save() }
        }
        
        // Load Entries
        let entriesDescriptor = FetchDescriptor<SDWorkoutLogEntry>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        let sdEntries = (try? modelContext.fetch(entriesDescriptor)) ?? []
        self.entries = sdEntries.map { $0.asStruct }
    }

    func deleteEntry(_ entry: WorkoutLogEntry) {
        let id = entry.id
        let descriptor = FetchDescriptor<SDWorkoutLogEntry>(predicate: #Predicate { $0.id == id })
        if let sdEntry = try? modelContext.fetch(descriptor).first {
            modelContext.delete(sdEntry)
            try? modelContext.save()
            refresh()
        }
    }

    var loggedExercises: [ExerciseDefinition] {
        var seen = Set<String>()
        var result: [ExerciseDefinition] = []
        for entry in entries { // already sorted by date in refresh()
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
        modelContext.insert(SDExerciseDefinition(def: exercise))
        try? modelContext.save()
        refresh()
        return exercise
    }

    func deleteExercise(named name: String) {
        let descriptor = FetchDescriptor<SDExerciseDefinition>(predicate: #Predicate { $0.name == name })
        if let sdExercise = try? modelContext.fetch(descriptor).first {
            modelContext.delete(sdExercise)
            try? modelContext.save()
            refresh()
        }
    }

    func allSessions(for exerciseName: String) -> [WorkoutLogEntry] {
        entries.filter { $0.exerciseName == exerciseName }
    }

    func previousTopSet(for exerciseName: String) -> SetEntry? {
        entries.filter { $0.exerciseName == exerciseName }.first?.topSet
    }

    func logEntry(_ entry: WorkoutLogEntry) {
        let sdEntry = SDWorkoutLogEntry(entry: entry)
        modelContext.insert(sdEntry)
        updatePersonalRecord(for: entry)
        try? modelContext.save()
        refresh()
    }
    
    func updateEntry(_ entry: WorkoutLogEntry) {
        let id = entry.id
        let descriptor = FetchDescriptor<SDWorkoutLogEntry>(predicate: #Predicate { $0.id == id })
        if let sdEntry = try? modelContext.fetch(descriptor).first {
            // Delete old sets to prevent orphan records
            for oldSet in sdEntry.sets {
                modelContext.delete(oldSet)
            }
            // Update fields
            sdEntry.exerciseName = entry.exerciseName
            sdEntry.bodyPart = entry.bodyPart
            sdEntry.date = entry.date
            sdEntry.rpe = entry.rpe
            sdEntry.notes = entry.notes
            sdEntry.sets = entry.sets.map { SDSetEntry(set: $0) }
            
            updatePersonalRecord(for: entry)
            try? modelContext.save()
            refresh()
        }
    }

    private func updatePersonalRecord(for entry: WorkoutLogEntry) {
        guard let top = entry.topSet else { return }
        
        let exName = entry.exerciseName
        let descriptor = FetchDescriptor<SDPersonalRecord>(predicate: #Predicate { $0.exerciseName == exName })
        if let sdPR = try? modelContext.fetch(descriptor).first {
            if top.weight > sdPR.bestWeight {
                sdPR.bestWeight = top.weight
                sdPR.reps = top.reps
                sdPR.date = entry.date
            }
        } else {
            let pr = PersonalRecord(id: UUID(), exerciseName: entry.exerciseName, bestWeight: top.weight, reps: top.reps, date: entry.date)
            modelContext.insert(SDPersonalRecord(pr: pr))
        }
    }

    static func icon(forExercise name: String) -> String {
        let n = name.lowercased()
        if n.contains("squat") || n.contains("leg") || n.contains("calf") || n.contains("lunge") { return "figure.step.training" }
        if n.contains("bench") || n.contains("press") { return "figure.strengthtraining.traditional" }
        if n.contains("row") || n.contains("pull") || n.contains("chin") { return "figure.climbing" }
        if n.contains("curl") || n.contains("bicep") { return "dumbbell.fill" } // Replaced invalid figure.flex with dumbbell.fill
        return "dumbbell.fill"
    }

    static func seedExercises() -> [ExerciseDefinition] {
        [
            // MARK: Chest
            ExerciseDefinition(name: "Bench Press", bodyPart: "Chest"),
            ExerciseDefinition(name: "Incline Bench Press", bodyPart: "Chest"),
            ExerciseDefinition(name: "Incline Dumbbell Press", bodyPart: "Chest"),
            ExerciseDefinition(name: "Flat Dumbbell Press", bodyPart: "Chest"),
            ExerciseDefinition(name: "Chest Fly", bodyPart: "Chest"),
            ExerciseDefinition(name: "Incline Chest Fly", bodyPart: "Chest"),
            ExerciseDefinition(name: "Pec Deck", bodyPart: "Chest"),

            // MARK: Shoulders
            ExerciseDefinition(name: "Overhead Press", bodyPart: "Shoulders"),
            ExerciseDefinition(name: "Arnold Press", bodyPart: "Shoulders"),
            ExerciseDefinition(name: "Dumbbell Shoulder Press", bodyPart: "Shoulders"),
            ExerciseDefinition(name: "Lateral Raise", bodyPart: "Shoulders"),
            ExerciseDefinition(name: "Front Raise", bodyPart: "Shoulders"),
            ExerciseDefinition(name: "Cable Lateral Raise", bodyPart: "Shoulders"),
            ExerciseDefinition(name: "Reverse Pec Deck (Rear Delt)", bodyPart: "Shoulders"),

            // MARK: Triceps
            ExerciseDefinition(name: "Tricep Pushdown", bodyPart: "Triceps"),
            ExerciseDefinition(name: "Rope Tricep Pushdown", bodyPart: "Triceps"),
            ExerciseDefinition(name: "Overhead Tricep Extension", bodyPart: "Triceps"),
            ExerciseDefinition(name: "Skull Crushers", bodyPart: "Triceps"),

            // MARK: Back
            ExerciseDefinition(name: "Lat Pulldown", bodyPart: "Back"),
            ExerciseDefinition(name: "Wide-Grip Lat Pulldown", bodyPart: "Back"),
            ExerciseDefinition(name: "Close-Grip Lat Pulldown", bodyPart: "Back"),
            ExerciseDefinition(name: "Barbell Row", bodyPart: "Back"),
            ExerciseDefinition(name: "Dumbbell Row", bodyPart: "Back"),
            ExerciseDefinition(name: "Seated Cable Row", bodyPart: "Back"),
            ExerciseDefinition(name: "T-Bar Row", bodyPart: "Back"),
            ExerciseDefinition(name: "Pull-Up", bodyPart: "Back"),
            ExerciseDefinition(name: "Chin-Up", bodyPart: "Back"),
            ExerciseDefinition(name: "Straight Arm Pulldown", bodyPart: "Back"),
            ExerciseDefinition(name: "Face Pull", bodyPart: "Back"),
            ExerciseDefinition(name: "Barbell Shrug", bodyPart: "Back"),
            ExerciseDefinition(name: "Dumbbell Shrug", bodyPart: "Back"),
            ExerciseDefinition(name: "Back Extension", bodyPart: "Back"),
            ExerciseDefinition(name: "Good Morning", bodyPart: "Back"),
            ExerciseDefinition(name: "Hyperextension", bodyPart: "Back"),

            // MARK: Biceps / Forearms
            ExerciseDefinition(name: "Bicep Curl", bodyPart: "Biceps"),
            ExerciseDefinition(name: "Hammer Curl", bodyPart: "Biceps"),
            ExerciseDefinition(name: "Preacher Curl", bodyPart: "Biceps"),
            ExerciseDefinition(name: "Cable Curl", bodyPart: "Biceps"),
            ExerciseDefinition(name: "Concentration Curl", bodyPart: "Biceps"),
            ExerciseDefinition(name: "EZ-Bar Curl", bodyPart: "Biceps"),
            ExerciseDefinition(name: "Incline Dumbbell Curl", bodyPart: "Biceps"),
            ExerciseDefinition(name: "Wrist Curl", bodyPart: "Forearms"),
            ExerciseDefinition(name: "Reverse Wrist Curl", bodyPart: "Forearms"),

            // MARK: Legs
            ExerciseDefinition(name: "Squat", bodyPart: "Legs"),
            ExerciseDefinition(name: "Leg Press", bodyPart: "Legs"),
            ExerciseDefinition(name: "Hack Squat", bodyPart: "Legs"),
            ExerciseDefinition(name: "Bulgarian Split Squat", bodyPart: "Legs"),
            ExerciseDefinition(name: "Lunges", bodyPart: "Legs"),
            ExerciseDefinition(name: "Walking Lunges", bodyPart: "Legs"),
            ExerciseDefinition(name: "Romanian Deadlift (RDL)", bodyPart: "Legs"),
            ExerciseDefinition(name: "Deadlift", bodyPart: "Legs"),
            ExerciseDefinition(name: "Sumo Deadlift", bodyPart: "Legs"),
            ExerciseDefinition(name: "Leg Extension", bodyPart: "Legs"),
            ExerciseDefinition(name: "Leg Curl", bodyPart: "Legs"),
            ExerciseDefinition(name: "Seated Leg Curl", bodyPart: "Legs"),
            ExerciseDefinition(name: "Hip Thrust", bodyPart: "Legs"),
            ExerciseDefinition(name: "Glute Kickback", bodyPart: "Legs"),
            ExerciseDefinition(name: "Glute Bridge", bodyPart: "Legs"),
            ExerciseDefinition(name: "Cable Hip Abduction", bodyPart: "Legs"),
            ExerciseDefinition(name: "Calf Raise", bodyPart: "Legs"),
            ExerciseDefinition(name: "Seated Calf Raise", bodyPart: "Legs"),

            // MARK: Core / Abs
            ExerciseDefinition(name: "Crunches", bodyPart: "Abs"),
            ExerciseDefinition(name: "Cable Crunch", bodyPart: "Abs"),
            ExerciseDefinition(name: "Hanging Leg Raise", bodyPart: "Abs"),
            ExerciseDefinition(name: "Ab Wheel Rollout", bodyPart: "Abs"),
            ExerciseDefinition(name: "Plank", bodyPart: "Abs"),
            ExerciseDefinition(name: "Russian Twist", bodyPart: "Abs"),
            ExerciseDefinition(name: "Sit-Up", bodyPart: "Abs"),
            ExerciseDefinition(name: "Mountain Climbers", bodyPart: "Abs")
        ]
    }

    // MARK: - Trend / Highlight Helpers

    /// Monthly total workout sessions for a given year.
    func monthlySessions(year: Int) -> [MonthDataPoint] {
        let calendar = Calendar.current
        let now = Date()
        let currentYear = calendar.component(.year, from: now)
        let currentMonth = calendar.component(.month, from: now)

        return (1...12).map { month in
            if year == currentYear && month > currentMonth {
                return MonthDataPoint(month: month, value: 0)
            }
            let sessionCount = entries.filter { entry in
                let comps = calendar.dateComponents([.year, .month], from: entry.date)
                return comps.year == year && comps.month == month
            }
            // Count unique days as sessions
            let uniqueDays = Set(sessionCount.map { calendar.startOfDay(for: $0.date) })
            return MonthDataPoint(month: month, value: Double(uniqueDays.count))
        }
    }

    /// Monthly total volume (kg) for a given year.
    func monthlyVolume(year: Int) -> [MonthDataPoint] {
        let calendar = Calendar.current
        let now = Date()
        let currentYear = calendar.component(.year, from: now)
        let currentMonth = calendar.component(.month, from: now)

        return (1...12).map { month in
            if year == currentYear && month > currentMonth {
                return MonthDataPoint(month: month, value: 0)
            }
            let monthEntries = entries.filter { entry in
                let comps = calendar.dateComponents([.year, .month], from: entry.date)
                return comps.year == year && comps.month == month
            }
            let vol = monthEntries.reduce(0.0) { acc, entry in
                acc + entry.sets.reduce(0.0) { $0 + ($1.weight * Double($1.reps)) }
            }
            return MonthDataPoint(month: month, value: vol)
        }
    }

    /// Average sessions per week over the last N days.
    func averageWeeklySessions(days: Int) -> Double {
        let calendar = Calendar.current
        guard let startDate = calendar.date(byAdding: .day, value: -days, to: Date()) else { return 0 }
        let recentEntries = entries.filter { $0.date >= startDate }
        let uniqueDays = Set(recentEntries.map { calendar.startOfDay(for: $0.date) })
        let weeks = max(Double(days) / 7.0, 1)
        return Double(uniqueDays.count) / weeks
    }

    /// Last 7 days sessions data points (chronological order)
    func last7DaysSessions() -> [DayDataPoint] {
        let calendar = Calendar.current
        let today = Date()
        var points: [DayDataPoint] = []
        for i in (0..<7).reversed() {
            guard let d = calendar.date(byAdding: .day, value: -i, to: today),
                  let startOfDay = calendar.date(bySettingHour: 0, minute: 0, second: 0, of: d) else { continue }
            let dayEntries = entries.filter { calendar.isDate($0.date, inSameDayAs: startOfDay) }
            let sessions = dayEntries.isEmpty ? 0 : 1 // 1 session per day max for simple tracking
            points.append(DayDataPoint(date: startOfDay, value: Double(sessions)))
        }
        return points
    }

    /// Last 7 days volume data points (chronological order)
    func last7DaysVolume() -> [DayDataPoint] {
        let calendar = Calendar.current
        let today = Date()
        var points: [DayDataPoint] = []
        for i in (0..<7).reversed() {
            guard let d = calendar.date(byAdding: .day, value: -i, to: today),
                  let startOfDay = calendar.date(bySettingHour: 0, minute: 0, second: 0, of: d) else { continue }
            let dayEntries = entries.filter { calendar.isDate($0.date, inSameDayAs: startOfDay) }
            let vol = dayEntries.reduce(0.0) { acc, entry in
                acc + entry.sets.reduce(0.0) { $0 + ($1.weight * Double($1.reps)) }
            }
            points.append(DayDataPoint(date: startOfDay, value: vol))
        }
        return points
    }

    /// Yearly average sessions per month.
    func yearlyAverageMonthlySessions(year: Int) -> Double {
        let months = monthlySessions(year: year)
        let active = months.filter { $0.value > 0 }
        guard !active.isEmpty else { return 0 }
        return active.reduce(0) { $0 + $1.value } / Double(active.count)
    }
}

