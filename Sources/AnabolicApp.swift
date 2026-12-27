import SwiftUI
import SwiftData

@main
struct AnabolicApp: App {
    let container: ModelContainer
    
    init() {
        let schema = Schema([
            SDFoodEntry.self,
            SDWaterEntry.self,
            SDFavoriteFood.self,
            SDNutritionGoal.self,
            SDExerciseDefinition.self,
            SDWorkoutLogEntry.self,
            SDPersonalRecord.self
        ])
        
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let legacyStoreURL = appSupport.appendingPathComponent("GymData.sqlite")
        let storeURL = appSupport.appendingPathComponent("AnabolicData.sqlite")
        
        if !FileManager.default.fileExists(atPath: appSupport.path) {
            try? FileManager.default.createDirectory(at: appSupport, withIntermediateDirectories: true)
        }
        
        let fm = FileManager.default
        if fm.fileExists(atPath: legacyStoreURL.path) && !fm.fileExists(atPath: storeURL.path) {
            for suffix in ["", "-wal", "-shm"] {
                let src = appSupport.appendingPathComponent("GymData.sqlite\(suffix)")
                let dst = appSupport.appendingPathComponent("AnabolicData.sqlite\(suffix)")
                if fm.fileExists(atPath: src.path) {
                    try? fm.moveItem(at: src, to: dst)
                }
            }
        }
        
        let config = ModelConfiguration(url: storeURL)
        
        _ = GymLocationManager.shared
        
        do {
            container = try ModelContainer(for: schema, configurations: config)
        } catch {
            fatalError("Failed to initialize SwiftData container: \(error)")
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView(context: container.mainContext)
        }
        .modelContainer(container)
    }
}

