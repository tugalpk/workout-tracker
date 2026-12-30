import SwiftUI
import SwiftData

enum AppTab: Hashable {
    case photos
    case workouts
    case journal
}

/// Alt navigasyon: Photo Library · My Workouts (varsayılan) · Journal
///
/// Seçili gün burada tutulur ve üç sekmeye paylaştırılır: bir günü seçip sekme
/// değiştirdiğinde aynı günün antrenmanını, notunu ve fotoğraflarını görürsün.
struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab: AppTab = .workouts
    @State private var selectedDate: Date = DateHelpers.startOfDay(.now)

    var body: some View {
        TabView(selection: $selectedTab) {
            PhotoLibraryView(selectedDate: $selectedDate)
                .darkTabBar()
                .tabItem { Label(L("Fotoğraflar", "Photo Library"), systemImage: "camera") }
                .tag(AppTab.photos)

            MyWorkoutsView(selectedDate: $selectedDate)
                .darkTabBar()
                .tabItem { Label(L("Antrenmanlarım", "My Workouts"), systemImage: "dumbbell") }
                .tag(AppTab.workouts)

            JournalView(selectedDate: $selectedDate)
                .darkTabBar()
                .tabItem { Label(L("Günlük", "Journal"), systemImage: "book") }
                .tag(AppTab.journal)
        }
        .tint(Theme.accent)
        .recordBanner()
        .environment(\.locale, ThemeSettings.shared.language.locale)
        .onAppear {
            ThemeSettings.shared.applyAppearance()
        }
        .task {
            // Önceki sürümde girilen hareketleri kütüphaneye bağlar (tek seferlik geçiş).
            LibraryOperations.linkOrphanEntries(in: modelContext)
            MuscleOperations.seedBuiltInsIfNeeded(in: modelContext)
            MeasurementOperations.seedBuiltInsIfNeeded(in: modelContext)
        }
        .onChange(of: scenePhase) { _, phase in
            // Uygulamadan çıkarken bölge hatırlatmasını güncel verilere göre yeniden planla.
            if phase == .background {
                RegionReminders.reschedule(in: modelContext)
            }
        }
    }
}

#Preview {
    MainTabView()
        .modelContainer(PreviewData.container)
}
