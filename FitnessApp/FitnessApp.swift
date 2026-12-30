import SwiftUI
import SwiftData

/// Uygulamanın giriş noktası.
/// SwiftData `ModelContainer` burada tek sefer oluşturulur ve `.modelContainer` ile
/// tüm görünüm hiyerarşisine (`@Query`, `@Environment(\.modelContext)`) enjekte edilir.
@main
struct FitnessApp: App {
    let modelContainer: ModelContainer

    init() {
        do {
            modelContainer = try ModelContainer(
                for: WorkoutDay.self, ExerciseEntry.self, SetEntry.self, ExerciseDefinition.self, ProgressPhoto.self, MuscleGroup.self,
                MeasurementType.self, MeasurementEntry.self
            )
            DemoSeed.run(modelContainer)
        } catch {
            fatalError("SwiftData ModelContainer oluşturulamadı: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
        .modelContainer(modelContainer)
    }
}
