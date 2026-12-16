import SwiftUI
import SwiftData

enum AppTab: Hashable {
    case photos
    case workouts
    case journal
}

/// Alt navigasyon: Photo Library · My Workouts (varsayılan) · Journal
struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedTab: AppTab = .workouts

    var body: some View {
        TabView(selection: $selectedTab) {
            PlaceholderView(
                title: "Photo Library",
                systemImage: "camera",
                message: "Fiziksel gelişim fotoğrafların burada, ilgili antrenman günüyle birlikte yer alacak."
            )
            .darkTabBar()
            .tabItem { Label("Photo Library", systemImage: "camera") }
            .tag(AppTab.photos)

            MyWorkoutsView()
                .darkTabBar()
                .tabItem { Label("My Workouts", systemImage: "dumbbell") }
                .tag(AppTab.workouts)

            PlaceholderView(
                title: "Journal",
                systemImage: "book",
                message: "Her güne ait günlük notların burada olacak. Veri modeli (WorkoutDay.journalNote) hazır."
            )
            .darkTabBar()
            .tabItem { Label("Journal", systemImage: "book") }
            .tag(AppTab.journal)
        }
        .tint(Theme.accent)
        .task {
            // Önceki sürümde girilen hareketleri kütüphaneye bağlar (tek seferlik geçiş).
            LibraryOperations.linkOrphanEntries(in: modelContext)
        }
    }
}

#Preview {
    MainTabView()
        .modelContainer(PreviewData.container)
        .preferredColorScheme(.dark)
}
