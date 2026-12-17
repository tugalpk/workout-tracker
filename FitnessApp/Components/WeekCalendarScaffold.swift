import SwiftUI
import SwiftData

/// Journal ve Photo Library sekmelerinin ortak iskeleti:
/// üstte paylaşılan haftalık takvim, altta seçili haftanın gün kayıtlarıyla çizilen içerik.
///
/// Seçili gün `MainTabView`'da tutulur; sekme değiştirince aynı gün seçili kalır.
struct WeekCalendarScaffold<Content: View>: View {
    @Binding var selectedDate: Date
    let title: String
    /// Takvimde hangi günlerin nokta ile işaretleneceği.
    let isMarked: (WorkoutDay) -> Bool
    let content: ([WorkoutDay]) -> Content

    @Query private var weekDays: [WorkoutDay]
    private let weekStart: Date

    init(
        selectedDate: Binding<Date>,
        title: String,
        isMarked: @escaping (WorkoutDay) -> Bool,
        @ViewBuilder content: @escaping ([WorkoutDay]) -> Content
    ) {
        _selectedDate = selectedDate
        self.title = title
        self.isMarked = isMarked
        self.content = content
        let start = DateHelpers.startOfWeek(for: selectedDate.wrappedValue)
        let end = DateHelpers.addingDays(7, to: start)
        weekStart = start
        _weekDays = Query(
            filter: #Predicate<WorkoutDay> { day in
                day.date >= start && day.date < end
            },
            sort: \WorkoutDay.date
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            WeekCalendarView(
                weekStart: weekStart,
                selectedDate: $selectedDate,
                markedDays: Set(weekDays.filter(isMarked).map { DateHelpers.startOfDay($0.date) })
            )
            .padding(.horizontal, 12)
            .padding(.bottom, 12)

            Rectangle()
                .fill(Theme.border)
                .frame(height: 1)

            ZStack {
                Theme.background.ignoresSafeArea()
                content(weekDays)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .darkNavigationBar()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(L("Bugün", "Today")) {
                    withAnimation(.snappy) {
                        selectedDate = DateHelpers.startOfDay(.now)
                    }
                }
                .disabled(DateHelpers.isToday(selectedDate))
            }
            ToolbarItem(placement: .topBarTrailing) {
                SettingsButton()
            }
        }
    }
}
