import SwiftUI
import SwiftData

/// Tema ayarları: açık / koyu / sistem ve vurgu rengi.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @AppStorage(RegionReminders.enabledKey) private var remindersEnabled = false
    @AppStorage(RegionReminders.thresholdKey) private var reminderThreshold: Int = RegionReminders.defaultThreshold
    @State private var permissionDenied = false

    private var settings: ThemeSettings { ThemeSettings.shared }
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker(
                        L("Dil", "Language"),
                        selection: Binding(
                            get: { settings.language },
                            set: { newValue in
                                settings.setLanguage(newValue)
                                RegionReminders.reschedule(in: modelContext)
                            }
                        )
                    ) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(language.title).tag(language)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.vertical, 4)
                } header: {
                    Text(L("Dil", "Language")).textCase(nil)
                }
                .listRowBackground(Theme.card)

                Section {
                    Picker(
                        L("Görünüm", "Appearance"),
                        selection: Binding(
                            get: { settings.appearance },
                            set: { settings.setAppearance($0) }
                        )
                    ) {
                        ForEach(AppAppearance.allCases) { appearance in
                            Text(appearance.title).tag(appearance)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.vertical, 4)
                } header: {
                    Text(L("Görünüm", "Appearance")).textCase(nil)
                } footer: {
                    Text(L("Sistem seçilirse iPhone'unun açık/koyu ayarını takip eder.", "System follows your iPhone's light/dark setting."))
                }
                .listRowBackground(Theme.card)

                Section {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(AccentPreset.all) { preset in
                            Button {
                                withAnimation(.snappy(duration: 0.2)) {
                                    settings.setAccent(preset)
                                }
                            } label: {
                                swatch(for: preset)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(preset.name)
                            .accessibilityAddTraits(preset.id == settings.accentID ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text(L("Vurgu Rengi", "Accent Color")).textCase(nil)
                }
                .listRowBackground(Theme.card)

                Section {
                    preview
                } header: {
                    Text(L("Önizleme", "Preview")).textCase(nil)
                }
                .listRowBackground(Theme.card)

                Section {
                    Toggle(L("Bölge hatırlatmaları", "Muscle reminders"), isOn: $remindersEnabled)
                        .tint(Theme.accent)
                    Stepper(value: $reminderThreshold, in: 2...30) {
                        HStack {
                            Text(L("Hatırlatma eşiği", "Reminder threshold"))
                            Spacer()
                            Text(L("\(reminderThreshold) gün", "\(reminderThreshold) days"))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                } header: {
                    Text(L("Hatırlatmalar", "Reminders")).textCase(nil)
                } footer: {
                    if permissionDenied {
                        Text(L("Bildirim izni verilmedi. iPhone Ayarlar → Logger Room → Bildirimler'den açabilirsin.", "Notifications are off. Turn them on in iPhone Settings → Logger Room → Notifications."))
                            .foregroundStyle(.red)
                    } else {
                        Text(L("Bir bölgeyi eşik kadar gündür çalışmadığında akşam 18:00'de bildirim gelir. Eşik, Bölgeler ekranındaki vurgulamayı da belirler.", "If you haven't trained a muscle for the threshold number of days, you get a notification at 6 PM. The threshold also sets the highlight in Muscles."))
                    }
                }
                .listRowBackground(Theme.card)

                Section {
                    HStack {
                        Text(L("Sürüm", "Version"))
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Text(appVersion)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .listRowBackground(Theme.card)
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .onChange(of: remindersEnabled) { _, enabled in
                if enabled {
                    Task {
                        let granted = await RegionReminders.requestAuthorization()
                        permissionDenied = !granted
                        if granted {
                            RegionReminders.reschedule(in: modelContext)
                        } else {
                            remindersEnabled = false
                        }
                    }
                } else {
                    RegionReminders.cancel()
                }
            }
            .onChange(of: reminderThreshold) { _, _ in
                RegionReminders.reschedule(in: modelContext)
            }
            .navigationTitle(L("Ayarlar", "Settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Bitti", "Done")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func swatch(for preset: AccentPreset) -> some View {
        let isSelected = preset.id == settings.accentID
        return VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(preset.color)
                    .frame(width: 44, height: 44)
                Circle()
                    .strokeBorder(isSelected ? Theme.textPrimary : Theme.border, lineWidth: isSelected ? 2.5 : 1)
                    .frame(width: 52, height: 52)
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(preset.onColor)
                }
            }
            .frame(width: 52, height: 52)

            Text(preset.name)
                .font(.caption2)
                .foregroundStyle(isSelected ? Theme.textPrimary : Theme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.accent)
                Text("Set 1:")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
                Text(L("80 kg x 8 tekrar", "80 kg x 8 reps"))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
            }
            Label(L("Set Ekle", "Add Set"), systemImage: "plus.circle.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
            Text(L("+ Antrenman Ekle", "+ Add Workout"))
                .font(.headline)
                .foregroundStyle(Theme.onAccent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Capsule().fill(Theme.accent))
        }
        .padding(.vertical, 6)
    }
}

/// Araç çubuğunda ayarlar ekranını açan dişli butonu.
struct SettingsButton: View {
    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented = true
        } label: {
            Image(systemName: "gearshape")
        }
        .accessibilityLabel(L("Ayarlar", "Settings"))
        .sheet(isPresented: $isPresented) {
            SettingsView()
                .presentationBackground(Theme.background)
        }
    }
}
