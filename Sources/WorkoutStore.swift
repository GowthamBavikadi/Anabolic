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

    // MARK: - Active Training Split & Recovery Timeline Offset
    @Published var activeSplit: WorkoutSplitType = .upperLower {
        didSet { UserDefaults.standard.set(activeSplit.rawValue, forKey: "activeWorkoutSplit") }
    }
    /// Day offset for previewing how logged muscles recover over the next 1–3 days (0 = Live Today, 1 = +1d, 2 = +2d, 3 = +3d Rested)
    @Published var previewDayOffset: Int = 0

    // MARK: - Saved & Recent Gym Locations
    @Published var savedGyms: [String] = [] {
        didSet {
            if let data = try? JSONEncoder().encode(savedGyms) {
                UserDefaults.standard.set(data, forKey: "savedGymLocations")
            }
        }
    }
    @Published var activeGymName: String = "" {
        didSet { UserDefaults.standard.set(activeGymName, forKey: "activeGymLocation") }
    }

    // MARK: - Workout Session Timing & Recording
    @Published var isSessionActive: Bool = false
    @Published var sessionStartTime: Date? = nil
    @Published var recordedSessions: [RecordedWorkoutSession] = []
    @Published var lastCompletedSession: RecordedWorkoutSession? = nil

    private let activeSessionStartKey = "activeWorkoutSessionStartTime"
    private let recordedSessionsKey = "recordedWorkoutSessionsData"

    private var modelContext: ModelContext

    init(context: ModelContext) {
        self.modelContext = context
        if UserDefaults.standard.object(forKey: "rpeEnabled") == nil {
            self.rpeEnabled = true
        } else {
            self.rpeEnabled = UserDefaults.standard.bool(forKey: "rpeEnabled")
        }
        if let rawSplit = UserDefaults.standard.string(forKey: "activeWorkoutSplit"),
           let parsed = WorkoutSplitType(rawValue: rawSplit) {
            self.activeSplit = parsed
        }
        if let data = UserDefaults.standard.data(forKey: "savedGymLocations"),
           let decoded = try? JSONDecoder().decode([String].self, from: data) {
            self.savedGyms = decoded
        }
        if let savedActiveGym = UserDefaults.standard.string(forKey: "activeGymLocation") {
            self.activeGymName = savedActiveGym
        }
        migrateJSONIfNeeded()
        refresh()
        loadSessionState()
        GymLocationManager.shared.onAutoEndSession = { [weak self] in
            self?.stopSession()
        }
    }

    // Fallback initializer for previews
    init() {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: SDFoodEntry.self, SDWaterEntry.self, SDFavoriteFood.self, SDNutritionGoal.self, SDExerciseDefinition.self, SDWorkoutLogEntry.self, SDPersonalRecord.self, configurations: config)
        self.modelContext = container.mainContext
        refresh()
        loadSessionState()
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

        // Load Catalog & purge exercises removed by user
        let catalogDescriptor = FetchDescriptor<SDExerciseDefinition>()
        var sdCatalog = (try? modelContext.fetch(catalogDescriptor)) ?? []
        if sdCatalog.isEmpty {
            self.exerciseCatalog = WorkoutStore.seedExercises()
            for def in self.exerciseCatalog {
                modelContext.insert(SDExerciseDefinition(def: def))
            }
            try? modelContext.save()
        } else {
            var changed = false
            // Purge removed exercise names from persistent SwiftData catalog
            let removedSet = WorkoutStore.removedExerciseNames
            for sdEx in sdCatalog where removedSet.contains(sdEx.name) {
                modelContext.delete(sdEx)
                changed = true
            }
            sdCatalog.removeAll { removedSet.contains($0.name) }

            self.exerciseCatalog = sdCatalog.map { $0.asStruct }

            // Ensure all 13 granular MuscleGroup tags are synchronized with seed catalog and custom overrides
            let seeded = WorkoutStore.seedExercises()
            for (index, ex) in self.exerciseCatalog.enumerated() {
                let resolvedGroup = MuscleGroup.resolve(from: ex.bodyPart, exerciseName: ex.name)
                let targetBodyPart = seeded.first(where: { $0.name.caseInsensitiveCompare(ex.name) == .orderedSame })?.bodyPart ?? resolvedGroup.rawValue
                if targetBodyPart != ex.bodyPart {
                    self.exerciseCatalog[index].bodyPart = targetBodyPart
                    if let sdEx = sdCatalog.first(where: { $0.name == ex.name }) {
                        sdEx.bodyPart = targetBodyPart
                        changed = true
                    }
                }
            }
            if changed { try? modelContext.save() }
        }

        // Load Entries (and keep legacy entry bodyPart tags synchronized with resolved muscle group)
        let entriesDescriptor = FetchDescriptor<SDWorkoutLogEntry>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        let sdEntries = (try? modelContext.fetch(entriesDescriptor)) ?? []
        var entriesChanged = false
        for sdEntry in sdEntries {
            let resolved = MuscleGroup.resolve(from: sdEntry.bodyPart, exerciseName: sdEntry.exerciseName).rawValue
            if sdEntry.bodyPart != resolved {
                sdEntry.bodyPart = resolved
                entriesChanged = true
            }
        }
        if entriesChanged { try? modelContext.save() }
        self.entries = sdEntries.map { $0.asStruct }
    }

    /// Muscles trained today for quick reference
    var trainedMusclesToday: Set<MuscleGroup> {
        let cal = Calendar.current
        let todayEntries = entries.filter { cal.isDateInToday($0.date) }
        var set = Set<MuscleGroup>()
        for entry in todayEntries {
            set.insert(entry.primaryMuscle)
        }
        return set
    }

    // MARK: - Multi-Day Muscle Fatigue & 72h Recovery Engine (Monday -> Tuesday -> Wednesday -> Thursday)

    /// Computes the recovery snapshot for a specific muscle group.
    /// - Day 0 (Workout day, e.g. Monday): `.exhausted` (Deep Red)
    /// - Day 1 (Next day, e.g. Tuesday): `.recovering` (Warm Amber/Orange — bit recovered)
    /// - Day 2 (2 days later, e.g. Wednesday): `.almostRested` (Soft Mint/Green — nearly recovered)
    /// - Day 3+ (3+ days later, e.g. Thursday, or never logged): `.rested` (Rested form)
    func recoverySnapshot(for muscle: MuscleGroup, dayOffset: Int? = nil) -> MuscleRecoverySnapshot {
        let offset = dayOffset ?? previewDayOffset
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let simulatedToday = cal.date(byAdding: .day, value: offset, to: todayStart) ?? todayStart

        let muscleEntries = entries.filter { $0.primaryMuscle == muscle }
        guard let latestEntry = muscleEntries.first else {
            return MuscleRecoverySnapshot(
                muscle: muscle,
                stage: .rested,
                recoveryPercent: 100,
                daysSinceTrained: nil,
                setsInLastSession: 0
            )
        }

        let lastTrainedDay = cal.startOfDay(for: latestEntry.date)
        let rawDays = cal.dateComponents([.day], from: lastTrainedDay, to: simulatedToday).day ?? 0
        let daysElapsed = max(0, rawDays)

        // Total sets logged on that most recent workout day for this muscle
        let setsOnThatDay = muscleEntries
            .filter { cal.isDate($0.date, inSameDayAs: lastTrainedDay) }
            .reduce(0) { $0 + $1.sets.count }

        switch daysElapsed {
        case 0:
            let pct = max(12, 32 - min(setsOnThatDay, 5) * 4)
            return MuscleRecoverySnapshot(
                muscle: muscle,
                stage: .exhausted,
                recoveryPercent: pct,
                daysSinceTrained: 0,
                setsInLastSession: setsOnThatDay
            )
        case 1:
            let pct = max(48, 62 - min(setsOnThatDay, 6) * 2)
            return MuscleRecoverySnapshot(
                muscle: muscle,
                stage: .recovering,
                recoveryPercent: pct,
                daysSinceTrained: 1,
                setsInLastSession: setsOnThatDay
            )
        case 2:
            let pct = max(80, 90 - min(setsOnThatDay, 6))
            return MuscleRecoverySnapshot(
                muscle: muscle,
                stage: .almostRested,
                recoveryPercent: pct,
                daysSinceTrained: 2,
                setsInLastSession: setsOnThatDay
            )
        default:
            return MuscleRecoverySnapshot(
                muscle: muscle,
                stage: .rested,
                recoveryPercent: 100,
                daysSinceTrained: daysElapsed,
                setsInLastSession: setsOnThatDay
            )
        }
    }

    func allMuscleRecoverySnapshots(dayOffset: Int? = nil) -> [MuscleGroup: MuscleRecoverySnapshot] {
        var map: [MuscleGroup: MuscleRecoverySnapshot] = [:]
        for group in MuscleGroup.allCases {
            map[group] = recoverySnapshot(for: group, dayOffset: dayOffset)
        }
        return map
    }

    /// Average readiness percentage (0-100%) for a split bucket (e.g. "Upper" vs "Lower")
    func splitBucketReadiness(_ bucket: String, dayOffset: Int? = nil) -> Int {
        let groups = activeSplit.muscles(for: bucket)
        guard !groups.isEmpty else { return 100 }
        let total = groups.reduce(0) { $0 + recoverySnapshot(for: $1, dayOffset: dayOffset).recoveryPercent }
        return total / groups.count
    }

    /// Recommends which split bucket is freshest today (e.g. "Upper" or "Lower")
    func recommendedSplitBucket(dayOffset: Int? = nil) -> String {
        let nonAll = activeSplit.buckets.filter { $0 != "All" }
        return nonAll.max(by: { splitBucketReadiness($0, dayOffset: dayOffset) < splitBucketReadiness($1, dayOffset: dayOffset) }) ?? "Upper"
    }

    /// Number of sets logged today for a given muscle group
    func setsLoggedToday(for muscle: MuscleGroup) -> Int {
        let cal = Calendar.current
        return entries
            .filter { cal.isDateInToday($0.date) && $0.primaryMuscle == muscle }
            .reduce(0) { $0 + $1.sets.count }
    }

    /// Number of sets logged today for a specific exercise
    func setsLoggedToday(forExercise exerciseName: String) -> Int {
        let cal = Calendar.current
        return entries
            .filter { cal.isDateInToday($0.date) && $0.exerciseName == exerciseName }
            .reduce(0) { $0 + $1.sets.count }
    }

    /// Top set logged today for a specific exercise
    func todayTopSet(forExercise exerciseName: String) -> SetEntry? {
        let cal = Calendar.current
        return entries
            .filter { cal.isDateInToday($0.date) && $0.exerciseName == exerciseName }
            .compactMap { $0.topSet }
            .max(by: { $0.weight < $1.weight })
    }

    /// Exercises filtered specifically for a granular MuscleGroup (fast O(N) lookup without repeated array scans)
    func exercises(for muscle: MuscleGroup, query: String = "") -> [ExerciseDefinition] {
        var countsByExercise: [String: Int] = [:]
        for entry in entries {
            countsByExercise[entry.exerciseName, default: 0] += 1
        }
        var matching = exerciseCatalog.filter { $0.matches(muscle: muscle) }
        matching.sort { ex1, ex2 in
            let p1 = ex1.primaryMuscle == muscle ? 1 : 0
            let p2 = ex2.primaryMuscle == muscle ? 1 : 0
            if p1 != p2 { return p1 > p2 }
            let count1 = countsByExercise[ex1.name, default: 0]
            let count2 = countsByExercise[ex2.name, default: 0]
            if count1 == count2 { return ex1.name < ex2.name }
            return count1 > count2
        }
        if !query.isEmpty {
            return matching.filter { $0.name.localizedCaseInsensitiveContains(query) }
        }
        return matching
    }

    func deleteEntry(_ entry: WorkoutLogEntry) {
        let id = entry.id
        entries.removeAll { $0.id == id }
        let descriptor = FetchDescriptor<SDWorkoutLogEntry>(predicate: #Predicate { $0.id == id })
        if let sdEntry = try? modelContext.fetch(descriptor).first {
            modelContext.delete(sdEntry)
            try? modelContext.save()
        }
    }

    var loggedExercises: [ExerciseDefinition] {
        var seen = Set<String>()
        var result: [ExerciseDefinition] = []
        for entry in entries {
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
        modelContext.insert(SDExerciseDefinition(def: exercise))
        try? modelContext.save()
        return exercise
    }

    func deleteExercise(named name: String) {
        exerciseCatalog.removeAll { $0.name == name }
        let descriptor = FetchDescriptor<SDExerciseDefinition>(predicate: #Predicate { $0.name == name })
        if let sdExercises = try? modelContext.fetch(descriptor) {
            for sdEx in sdExercises {
                modelContext.delete(sdEx)
            }
            try? modelContext.save()
        }
    }

    /// Reassigns an exercise variation to a different MuscleGroup and updates all of its logged sessions without deleting any logs
    func reassignExercise(named name: String, to newMuscle: MuscleGroup) {
        for idx in exerciseCatalog.indices where exerciseCatalog[idx].name == name {
            exerciseCatalog[idx].bodyPart = newMuscle.rawValue
        }
        for idx in entries.indices where entries[idx].exerciseName == name {
            entries[idx].bodyPart = newMuscle.rawValue
        }

        let defDescriptor = FetchDescriptor<SDExerciseDefinition>(predicate: #Predicate { $0.name == name })
        if let sdDefs = try? modelContext.fetch(defDescriptor) {
            for sdDef in sdDefs {
                sdDef.bodyPart = newMuscle.rawValue
            }
        }

        let entryDescriptor = FetchDescriptor<SDWorkoutLogEntry>(predicate: #Predicate { $0.exerciseName == name })
        if let sdEntries = try? modelContext.fetch(entryDescriptor) {
            for sdEntry in sdEntries {
                sdEntry.bodyPart = newMuscle.rawValue
            }
        }
        try? modelContext.save()
    }

    func allSessions(for exerciseName: String) -> [WorkoutLogEntry] {
        entries.filter { $0.exerciseName == exerciseName }
    }

    func previousSession(for exerciseName: String) -> WorkoutLogEntry? {
        entries.first { $0.exerciseName == exerciseName }
    }

    func previousTopSet(for exerciseName: String) -> SetEntry? {
        entries.first { $0.exerciseName == exerciseName }?.topSet
    }

    // MARK: - Gym Location Helpers (Ordered by Most Recently Used)

    /// Returns all saved and previously logged gym names, ordered with most recently used first
    var recentGyms: [String] {
        var ordered: [String] = []
        var seen = Set<String>()

        // 1. Most recently logged entries first
        for entry in entries {
            if let g = entry.gymName?.trimmingCharacters(in: .whitespacesAndNewlines), !g.isEmpty {
                let key = g.lowercased()
                if !seen.contains(key) {
                    seen.insert(key)
                    ordered.append(g)
                }
            }
        }

        // 2. Any saved gyms not yet in ordered list
        for g in savedGyms {
            let trimmed = g.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let key = trimmed.lowercased()
            if !seen.contains(key) {
                seen.insert(key)
                ordered.append(trimmed)
            }
        }
        return ordered
    }

    func addGym(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        savedGyms.removeAll { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
        savedGyms.insert(trimmed, at: 0)
        activeGymName = trimmed
    }

    func removeGym(_ name: String) {
        savedGyms.removeAll { $0.caseInsensitiveCompare(name) == .orderedSame }
        GymLocationManager.shared.removeLocation(for: name)
        if activeGymName.caseInsensitiveCompare(name) == .orderedSame {
            activeGymName = savedGyms.first ?? ""
        }
    }

    func logEntry(_ entry: WorkoutLogEntry) {
        if let g = entry.gymName?.trimmingCharacters(in: .whitespacesAndNewlines), !g.isEmpty {
            addGym(g)
        }
        let sdEntry = SDWorkoutLogEntry(entry: entry)
        modelContext.insert(sdEntry)
        updatePersonalRecord(for: entry)
        try? modelContext.save()
        refresh()
    }

    func updateEntry(_ entry: WorkoutLogEntry) {
        if let g = entry.gymName?.trimmingCharacters(in: .whitespacesAndNewlines), !g.isEmpty {
            addGym(g)
        }
        let id = entry.id
        let descriptor = FetchDescriptor<SDWorkoutLogEntry>(predicate: #Predicate { $0.id == id })
        if let sdEntry = try? modelContext.fetch(descriptor).first {
            for oldSet in sdEntry.sets {
                modelContext.delete(oldSet)
            }
            sdEntry.exerciseName = entry.exerciseName
            sdEntry.bodyPart = entry.bodyPart
            sdEntry.date = entry.date
            sdEntry.rpe = entry.rpe
            sdEntry.notes = entry.notes
            sdEntry.gymName = entry.gymName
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
            if top.weight > sdPR.bestWeight || (top.weight == sdPR.bestWeight && top.reps > sdPR.reps) {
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
        let group = MuscleGroup.resolve(from: "", exerciseName: name)
        return group.icon
    }

    /// Exercises explicitly removed by the user (purged from both seed and existing SwiftData catalog)
    static let removedExerciseNames: Set<String> = [
        "Overhead Press",              // #8
        "Front Raise",                 // #12
        "Cable Lateral Raise",         // #13
        "Wide-Grip Lat Pulldown",      // #21
        "Close-Grip Lat Pulldown",     // #22
        "Barbell Row",                 // #23
        "Dumbbell Row",                // #24
        "Seated Cable Row",            // #25
        "T-Bar Row",                   // #26
        "Chin-Up",                     // #28
        "Straight Arm Pulldown",       // #29
        "Face Pull",                   // #30
        "Barbell Shrug",               // #31
        "Good Morning",                // #34
        "EZ-Bar Curl",                 // #42
        "Incline Dumbbell Curl",       // #43
        "Wrist Curl",                  // #44
        "Reverse Wrist Curl",          // #45
        "Hack Squat",                  // #48
        "Bulgarian Split Squat",       // #49
        "Lunges",                      // #50
        "Walking Lunges",              // #51
        "Sumo Deadlift",               // #54
        "Seated Leg Curl",             // #56
        "Glute Kickback",              // #58
        "Glute Bridge",                // #59
        "Cable Hip Abduction",         // #60
        "Calf Raise",                  // #61
        "Cable Crunch",                // #64
        "Ab Wheel Rollout",            // #66a
        "Plank",                       // #66b
        "Russian Twist",               // #66c
        "Sit-Up",                      // #66d
        "Mountain Climbers"            // #66e
    ]

    static func seedExercises() -> [ExerciseDefinition] {
        [
            // MARK: Chest (#1-#7 — #1 Bench Press & #2 Incline Bench Press strictly in Chest)
            ExerciseDefinition(name: "Bench Press", bodyPart: "Chest"),
            ExerciseDefinition(name: "Incline Bench Press", bodyPart: "Chest"),
            ExerciseDefinition(name: "Incline Dumbbell Press", bodyPart: "Chest"),
            ExerciseDefinition(name: "Flat Dumbbell Press", bodyPart: "Chest"),
            ExerciseDefinition(name: "Chest Fly", bodyPart: "Chest"),
            ExerciseDefinition(name: "Incline Chest Fly", bodyPart: "Chest"),
            ExerciseDefinition(name: "Pec Deck", bodyPart: "Chest"),

            // MARK: Shoulders (#9, #10, #11, #14)
            ExerciseDefinition(name: "Arnold Press", bodyPart: "Shoulders"),
            ExerciseDefinition(name: "Dumbbell Shoulder Press", bodyPart: "Shoulders"),
            ExerciseDefinition(name: "Lateral Raise", bodyPart: "Shoulders"),
            ExerciseDefinition(name: "Reverse Pec Deck (Rear Delt)", bodyPart: "Shoulders"),

            // MARK: Triceps (#15-#19 — #19 Single arm extension strictly in Triceps)
            ExerciseDefinition(name: "Tricep Pushdown", bodyPart: "Triceps"),
            ExerciseDefinition(name: "Rope Tricep Pushdown", bodyPart: "Triceps"),
            ExerciseDefinition(name: "Overhead Tricep Extension", bodyPart: "Triceps"),
            ExerciseDefinition(name: "Skull Crushers", bodyPart: "Triceps"),
            ExerciseDefinition(name: "Single arm extension", bodyPart: "Triceps"),

            // MARK: Lats (#20, #27)
            ExerciseDefinition(name: "Lat Pulldown", bodyPart: "Lats"),
            ExerciseDefinition(name: "Pull-Up", bodyPart: "Lats"),

            // MARK: Traps (#32)
            ExerciseDefinition(name: "Dumbbell Shrug", bodyPart: "Traps"),

            // MARK: Lower Back (#33, #35, #36)
            ExerciseDefinition(name: "Back Extension", bodyPart: "Lower Back"),
            ExerciseDefinition(name: "Hyperextension", bodyPart: "Lower Back"),
            ExerciseDefinition(name: "Deadlift", bodyPart: "Lower Back"),

            // MARK: Biceps (#37-#41)
            ExerciseDefinition(name: "Bicep Curl", bodyPart: "Biceps"),
            ExerciseDefinition(name: "Hammer Curl", bodyPart: "Biceps"),
            ExerciseDefinition(name: "Preacher Curl", bodyPart: "Biceps"),
            ExerciseDefinition(name: "Cable Curl", bodyPart: "Biceps"),
            ExerciseDefinition(name: "Concentration Curl", bodyPart: "Biceps"),

            // MARK: Quads (#46, #47, #52)
            ExerciseDefinition(name: "Squat", bodyPart: "Quads"),
            ExerciseDefinition(name: "Leg Press", bodyPart: "Quads"),
            ExerciseDefinition(name: "Leg Extension", bodyPart: "Quads"),

            // MARK: Hamstrings (#53, #55)
            ExerciseDefinition(name: "Romanian Deadlift (RDL)", bodyPart: "Hamstrings"),
            ExerciseDefinition(name: "Leg Curl", bodyPart: "Hamstrings"),

            // MARK: Glutes (#57)
            ExerciseDefinition(name: "Hip Thrust", bodyPart: "Glutes"),

            // MARK: Calves (#62)
            ExerciseDefinition(name: "Seated Calf Raise", bodyPart: "Calves"),

            // MARK: Core / Abs (#63, #65)
            ExerciseDefinition(name: "Crunches", bodyPart: "Abs"),
            ExerciseDefinition(name: "Hanging Leg Raise", bodyPart: "Abs")
        ]
    }

    // MARK: - Trend / Highlight Helpers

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
            let uniqueDays = Set(sessionCount.map { calendar.startOfDay(for: $0.date) })
            return MonthDataPoint(month: month, value: Double(uniqueDays.count))
        }
    }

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

    func averageWeeklySessions(days: Int) -> Double {
        let calendar = Calendar.current
        guard let startDate = calendar.date(byAdding: .day, value: -days, to: Date()) else { return 0 }
        let recentEntries = entries.filter { $0.date >= startDate }
        let uniqueDays = Set(recentEntries.map { calendar.startOfDay(for: $0.date) })
        let weeks = max(Double(days) / 7.0, 1)
        return Double(uniqueDays.count) / weeks
    }

    func last7DaysSessions() -> [DayDataPoint] {
        let calendar = Calendar.current
        let today = Date()
        var points: [DayDataPoint] = []
        for i in (0..<7).reversed() {
            guard let d = calendar.date(byAdding: .day, value: -i, to: today),
                  let startOfDay = calendar.date(bySettingHour: 0, minute: 0, second: 0, of: d) else { continue }
            let dayEntries = entries.filter { calendar.isDate($0.date, inSameDayAs: startOfDay) }
            let sessions = dayEntries.isEmpty ? 0 : 1
            points.append(DayDataPoint(date: startOfDay, value: Double(sessions)))
        }
        return points
    }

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

    func yearlyAverageMonthlySessions(year: Int) -> Double {
        let months = monthlySessions(year: year)
        let active = months.filter { $0.value > 0 }
        guard !active.isEmpty else { return 0 }
        return active.reduce(0) { $0 + $1.value } / Double(active.count)
    }

    // MARK: - Session Timer Methods

    func startSession() {
        let now = Date()
        sessionStartTime = now
        isSessionActive = true
        UserDefaults.standard.set(now.timeIntervalSince1970, forKey: activeSessionStartKey)
        GymLocationManager.shared.startExitMonitoringIfNeeded(for: activeGymName)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    @discardableResult
    func stopSession() -> RecordedWorkoutSession? {
        guard let start = sessionStartTime else { return nil }
        let end = Date()
        let session = RecordedWorkoutSession(startDate: start, endDate: end, duration: end.timeIntervalSince(start))
        recordedSessions.insert(session, at: 0)
        lastCompletedSession = session
        isSessionActive = false
        sessionStartTime = nil
        UserDefaults.standard.removeObject(forKey: activeSessionStartKey)
        GymLocationManager.shared.stopMonitoring()
        saveRecordedSessions()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        return session
    }

    func cancelSession() {
        isSessionActive = false
        sessionStartTime = nil
        UserDefaults.standard.removeObject(forKey: activeSessionStartKey)
        GymLocationManager.shared.stopMonitoring()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func formattedElapsedTime(at now: Date = Date()) -> String {
        guard let start = sessionStartTime else { return "0:00" }
        let elapsed = Int(max(0, now.timeIntervalSince(start)))
        let hours = elapsed / 3600
        let minutes = (elapsed % 3600) / 60
        let seconds = elapsed % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }

    func loadSessionState() {
        let raw = UserDefaults.standard.double(forKey: activeSessionStartKey)
        if raw > 0 {
            sessionStartTime = Date(timeIntervalSince1970: raw)
            isSessionActive = true
        }
        if let data = UserDefaults.standard.data(forKey: recordedSessionsKey),
           let decoded = try? JSONDecoder().decode([RecordedWorkoutSession].self, from: data) {
            recordedSessions = decoded
            lastCompletedSession = decoded.first
        }
    }

    private func saveRecordedSessions() {
        if let data = try? JSONEncoder().encode(recordedSessions) {
            UserDefaults.standard.set(data, forKey: recordedSessionsKey)
        }
    }
}
