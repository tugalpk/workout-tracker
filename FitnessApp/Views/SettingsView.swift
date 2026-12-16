import SwiftUI

/// Tema ayarları: açık / koyu / sistem ve vurgu rengi.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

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
                        "Görünüm",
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
                    Text("Görünüm").textCase(nil)
                } footer: {
                    Text("Sistem seçilirse iPhone'unun açık/koyu ayarını takip eder.")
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
                    Text("Vurgu Rengi").textCase(nil)
                }
                .listRowBackground(Theme.card)

                Section {
                    preview
                } header: {
                    Text("Önizleme").textCase(nil)
                }
                .listRowBackground(Theme.card)

                Section {
                    HStack {
                        Text("Sürüm")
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
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bitti") { dismiss() }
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
                Text("80 kg x 8 tekrar")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
            }
            Label("Set Ekle", systemImage: "plus.circle.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
            Text("+ Antrenman Ekle")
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
        .accessibilityLabel("Ayarlar")
        .sheet(isPresented: $isPresented) {
            SettingsView()
                .presentationBackground(Theme.background)
        }
    }
}
