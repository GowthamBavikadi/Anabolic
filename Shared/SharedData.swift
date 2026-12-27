import Foundation

enum SharedData {
    static let appGroupID = "group.com.gowtham.anabolic"

    struct Snapshot: Codable {
        let caloriesConsumed: Double
        let calorieGoal: Double
    }

    static func write(caloriesConsumed: Double, calorieGoal: Double) {
        guard let defaults = UserDefaults(suiteName: appGroupID) else { return }
        let snapshot = Snapshot(caloriesConsumed: caloriesConsumed, calorieGoal: calorieGoal)
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: "todaySnapshot")
        }
    }

    static func read() -> Snapshot? {
        guard let defaults = UserDefaults(suiteName: appGroupID),
              let data = defaults.data(forKey: "todaySnapshot"),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data)
        else { return nil }
        return snapshot
    }
}

