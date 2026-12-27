import SwiftUI
import SwiftData

@main
struct GymApp: App {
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
        let storeURL = appSupport.appendingPathComponent("GymData.sqlite")
        
        // Create directory if it doesn't exist
        if !FileManager.default.fileExists(atPath: appSupport.path) {
            try? FileManager.default.createDirectory(at: appSupport, withIntermediateDirectories: true)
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

