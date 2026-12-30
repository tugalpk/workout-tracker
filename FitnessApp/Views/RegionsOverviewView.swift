import SwiftUI
import SwiftData

/// Bölgeler: her bölgeyi en son kaç gün önce çalıştığın, en uzun süredir çalışılmayan üstte.
struct RegionsOverviewView: View {
    @Query(sort: \MuscleGroup.sortOrder) private var groups: [MuscleGroup]
    @AppStorage(RegionReminders.thresholdKey) private var threshold: Int = RegionReminders.defaultThreshold

    var body: some View {
        let statuses = MuscleOperations.statuses(for: groups)
        let worked = statuses.filter { $0.lastDate != nil }
        let neverWorked = statuses.filter { $0.lastDate == nil }

        List {
            if worked.isEmpty {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L("Henüz bölge verisi yok", "No muscle data yet"))
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text(L("Hareket seçerken hedef bölgesini işaretledikçe burada her bölgeyi en son ne zaman çalıştığın görünecek.", "As you tag exercises with target muscles, you'll see here when you last trained each one."))
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(Theme.card)
            } else {
                Section {
                    ForEach(worked) { status in
                        NavigationLink {
                            RegionDetailView(group: status.group)
                        } label: {
                            RegionRow(status: status, threshold: threshold)
                        }
                    }
                } header: {
                    Text(L("En uzun süredir çalışılmayan üstte", "Longest since trained at top")).textCase(nil)
                } footer: {
                    Text(L("\(threshold) gün ve üzeri vurgulanır. Eşiği Ayarlar'dan değiştirebilirsin.", "\(threshold)+ days are highlighted. Change the threshold in Settings."))
                }
                .listRowBackground(Theme.card)
            }

            Section {
                NavigationLink {
                    ChartCompareView()
                } label: {
                    Label(L("Grafikleri karşılaştır", "Compare charts"), systemImage: "chart.xyaxis.line")
                }
            }
            .listRowBackground(Theme.card)

            if !neverWorked.isEmpty {
                Section {
                    ForEach(neverWorked) { status in
                        NavigationLink {
                            RegionDetailView(group: status.group)
                        } label: {
                            Text(status.group.displayName)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                } header: {
                    Text(L("Henüz kayıt yok", "No entries yet")).textCase(nil)
                }
                .listRowBackground(Theme.card)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(L("Bölgeler", "Muscles"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Bölge satırı: ad, son yapılan hareket(ler), kaç gün önce.
struct RegionRow: View {
    let status: RegionStatus
    let threshold: Int

    private var isOverdue: Bool { (status.daysSince ?? 0) >= threshold }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(status.group.displayName)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                if !status.lastExerciseNames.isEmpty {
                    Text(status.lastExerciseNames.joined(separator: ", "))
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if let lastDate = status.lastDate {
                VStack(alignment: .trailing, spacing: 3) {
                    HStack(spacing: 4) {
                        if isOverdue {
                            Image(systemName: "exclamationmark.circle.fill")
                        }
                        Text(DateHelpers.daysAgoText(lastDate))
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isOverdue ? Theme.accent : Theme.textPrimary)

                    Text(DateHelpers.shortDate(lastDate))
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

/// Bir bölgenin hareketleri: en uzun süredir yapılmayan üstte.
struct RegionDetailView: View {
    let group: MuscleGroup

    var body: some View {
        let exercises = group.exercisesByStaleness

        List {
            if exercises.isEmpty {
                Section {
                    Text(L("Bu bölgeye bağlı hareket yok. Bir hareketin geçmiş ekranından ya da hareket seçerken hedef bölge ekleyebilirsin.", "No exercises are linked to this muscle. Add target muscles from an exercise's history or when picking an exercise."))
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                .listRowBackground(Theme.card)
            } else {
                Section {
                    ForEach(exercises) { definition in
                        NavigationLink {
                            ExerciseHistoryView(definition: definition)
                        } label: {
                            exerciseRow(definition)
                        }
                    }
                } header: {
                    Text(L("En uzun süredir yapılmayan üstte", "Longest since done at top")).textCase(nil)
                }
                .listRowBackground(Theme.card)

                Section {
                    ProgressChart(source: .muscle(group))
                } header: {
                    Text(L("Grafik (kg)", "Chart (kg)")).textCase(nil)
                }
                .listRowBackground(Theme.card)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(group.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func exerciseRow(_ definition: ExerciseDefinition) -> some View {
        let lastDate = definition.lastPerformedDate(onOrBefore: .now)
        let lastSession = definition.latestSession(before: DateHelpers.addingDays(1, to: DateHelpers.startOfDay(.now)))

        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(definition.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                if let lastSession {
                    Text(LibraryOperations.summary(of: lastSession))
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Text(lastDate.map { DateHelpers.daysAgoText($0) } ?? L("Hiç yapılmadı", "Never done"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(lastDate == nil ? Theme.textSecondary : Theme.textPrimary)
        }
        .padding(.vertical, 2)
    }
}

/// My Workouts ekranının üstündeki tek satırlık bölge özeti.
/// En uzun süredir çalışılmayan bölgeyi gösterir; dokununca tüm bölgeler açılır.
struct RegionStrip: View {
    let statuses: [RegionStatus]
    let threshold: Int
    let onTap: () -> Void

    var body: some View {
        if let stalest = statuses.first(where: { $0.lastDate != nil }), let days = stalest.daysSince {
            let overdueCount = MuscleOperations.overdue(statuses, threshold: threshold).count
            let isOverdue = days >= threshold

            Button(action: onTap) {
                HStack(spacing: 10) {
                    Image(systemName: isOverdue ? "exclamationmark.circle.fill" : "figure.strengthtraining.traditional")
                        .foregroundStyle(isOverdue ? Theme.accent : Theme.textSecondary)
                    Group {
                        if days == 0 {
                            Text(L("Tüm bölgeleri bugün çalıştın", "You trained every muscle today"))
                        } else {
                            Text(L("En uzun süredir: ", "Longest since: "))
                                + Text(stalest.group.displayName).bold()
                                + Text(" · " + DateHelpers.daysAgoText(stalest.lastDate ?? .now))
                        }
                    }
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)

                    Spacer(minLength: 4)

                    if overdueCount > 1 {
                        Text("+\(overdueCount - 1)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.onAccent)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Theme.accent))
                    }
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Theme.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(isOverdue ? Theme.accent.opacity(0.6) : Theme.border, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L(
                "Bölgeler. En uzun süredir çalışılmayan: \(stalest.group.displayName)",
                "Muscles. Longest since trained: \(stalest.group.displayName)"
            ))
        }
    }
}
