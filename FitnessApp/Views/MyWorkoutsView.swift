import SwiftUI
import SwiftData

/// "Antrenmanlarım" sekmesi: takvim şeridi + seçili günün içeriği.
/// Seçili gün `MainTabView`'da tutulur ve üç sekme arasında paylaşılır.
struct MyWorkoutsView: View {
    @Binding var selectedDate: Date

    var body: some View {
        NavigationStack {
            WeekWorkoutsScreen(selectedDate: $selectedDate)
        }
    }
}

/// Ekranda açılabilecek tüm sheet'ler.
enum WorkoutSheet: Identifiable {
    case newWorkout(Date)
    case newExercise(WorkoutDay)
    case editExercise(ExerciseEntry)
    case newSet(ExerciseEntry)
    case editSet(SetEntry)
    case history(ExerciseDefinition)
    case regions

    var id: String {
        switch self {
        case .newWorkout(let date): return "newWorkout-\(date.timeIntervalSince1970)"
        case .newExercise(let day): return "newExercise-\(day.id.uuidString)"
        case .editExercise(let exercise): return "editExercise-\(exercise.id.uuidString)"
        case .newSet(let exercise): return "newSet-\(exercise.id.uuidString)"
        case .editSet(let setEntry): return "editSet-\(setEntry.id.uuidString)"
        case .history(let definition): return "history-\(definition.id.uuidString)"
        case .regions: return "regions"
        }
    }
}

/// Seçili haftanın kayıtlarını tek bir `@Query` ile çeker.
/// Aynı sonuç hem takvimdeki işaretleri hem de seçili günün içeriğini besler.
/// Hafta değiştiğinde `init` yeniden çalışır ve sorgu yeni tarih aralığıyla kurulur.
private struct WeekWorkoutsScreen: View {
    @Binding var selectedDate: Date
    @Query private var weekWorkouts: [WorkoutDay]
    @Query private var muscleGroups: [MuscleGroup]
    @AppStorage(RegionReminders.thresholdKey) private var reminderThreshold: Int = RegionReminders.defaultThreshold
    @State private var activeSheet: WorkoutSheet?
    private let weekStart: Date

    init(selectedDate: Binding<Date>) {
        _selectedDate = selectedDate
        let start = DateHelpers.startOfWeek(for: selectedDate.wrappedValue)
        let end = DateHelpers.addingDays(7, to: start)
        weekStart = start
        _weekWorkouts = Query(
            filter: #Predicate<WorkoutDay> { day in
                day.date >= start && day.date < end
            },
            sort: \WorkoutDay.date
        )
    }

    /// Gün kaydı yalnızca not/kilo/fotoğraf içeriyorsa antrenman sayılmaz.
    private var selectedWorkout: WorkoutDay? {
        DateHelpers.workout(on: selectedDate, in: weekWorkouts.filter(\.hasWorkout))
    }

    var body: some View {
        VStack(spacing: 0) {
            WeekCalendarView(
                weekStart: weekStart,
                selectedDate: $selectedDate,
                markedDays: DateHelpers.markedDays(in: weekWorkouts.filter(\.hasWorkout))
            )
            .padding(.horizontal, 12)
            .padding(.bottom, 12)

            RegionStrip(
                statuses: MuscleOperations.statuses(for: muscleGroups),
                threshold: reminderThreshold
            ) {
                activeSheet = .regions
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 10)

            Rectangle()
                .fill(Theme.border)
                .frame(height: 1)

            ZStack {
                Theme.background.ignoresSafeArea()

                if let workout = selectedWorkout {
                    WorkoutDetailView(workout: workout, activeSheet: $activeSheet)
                        .id(workout.id)
                } else {
                    EmptyDayView(date: selectedDate) {
                        activeSheet = .newWorkout(selectedDate)
                    }
                }
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(L("Antrenmanlarım", "My Workouts"))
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
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if let workout = selectedWorkout {
                        activeSheet = .newExercise(workout)
                    } else {
                        activeSheet = .newWorkout(selectedDate)
                    }
                } label: {
                    Image(systemName: "plus")
                        .fontWeight(.semibold)
                }
                .accessibilityLabel(selectedWorkout == nil ? L("Antrenman ekle", "Add workout") : L("Hareket ekle", "Add exercise"))
            }
        }
        .sheet(item: $activeSheet) { sheet in
            sheetContent(for: sheet)
                .presentationBackground(Theme.background)
        }
    }

    @ViewBuilder
    private func sheetContent(for sheet: WorkoutSheet) -> some View {
        switch sheet {
        case .newWorkout(let date):
            AddWorkoutSheet(date: date)
        case .newExercise(let workout):
            ExerciseFormSheet(mode: .add(workout))
        case .editExercise(let exercise):
            ExerciseFormSheet(mode: .edit(exercise))
                .presentationDetents([.medium, .large])
        case .newSet(let exercise):
            SetFormSheet(mode: .add(exercise))
                .presentationDetents([.medium, .large])
        case .editSet(let setEntry):
            SetFormSheet(mode: .edit(setEntry))
                .presentationDetents([.medium, .large])
        case .history(let definition):
            HistorySheet(definition: definition)
        case .regions:
            RegionsSheet()
        }
    }
}

/// Hareket geçmişini kendi gezinme yığınında, "Kapat" butonuyla gösterir.
private struct HistorySheet: View {
    @Environment(\.dismiss) private var dismiss
    let definition: ExerciseDefinition

    var body: some View {
        NavigationStack {
            ExerciseHistoryView(definition: definition)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L("Kapat", "Close")) { dismiss() }
                    }
                }
        }
    }
}

/// Bölgeler ekranını kendi gezinme yığınında, "Kapat" butonuyla gösterir.
private struct RegionsSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            RegionsOverviewView()
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L("Kapat", "Close")) { dismiss() }
                    }
                }
        }
    }
}

#Preview {
    MyWorkoutsView(selectedDate: .constant(DateHelpers.startOfDay(.now)))
        .modelContainer(PreviewData.container)
}
