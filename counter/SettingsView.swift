// SettingsView.swift
// Settings screen with preferences (haptics, sound, accent theme), data management (reset counters,
// clear stats, CSV export), and an about section with version info and links.
// (c) Malcolm Harrow 2026

import SwiftUI

struct SettingsView: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(PatternManager.self) private var patternManager
    @Environment(StatsStore.self) private var statsStore

    @AppStorage("pref_haptics") private var hapticsEnabled = true
    @AppStorage("pref_sound") private var soundEnabled = false

    @State private var showResetCountersAlert = false
    @State private var showClearStatsAlert = false

    var body: some View {
        NavigationStack {
            Form {
                preferencesSection
                dataSection
                aboutSection
            }
            .navigationTitle("Settings")
        }
        .alert("Reset All Counters", isPresented: $showResetCountersAlert) {
            Button("Reset", role: .destructive) { resetAllCounters() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All counter values will be set to zero. This cannot be undone.")
        }
        .alert("Clear Statistics", isPresented: $showClearStatsAlert) {
            Button("Clear", role: .destructive) { clearStats() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All statistics and history will be permanently erased.")
        }
    }

    // MARK: - Sections

    private var preferencesSection: some View {
        Section("Preferences") {
            Toggle(isOn: $hapticsEnabled) {
                Label("Haptic Feedback", systemImage: "waveform")
            }
            .accessibilityLabel("Toggle haptic feedback on button taps")

            Toggle(isOn: $soundEnabled) {
                Label("Tap Sound", systemImage: "speaker.wave.2.fill")
            }
            .accessibilityLabel("Toggle tap sound on button presses")

            Picker(selection: Binding(
                get: { themeManager.theme },
                set: { themeManager.theme = $0 }
            )) {
                ForEach(AppTheme.allCases) { t in
                    Label {
                        Text(t.rawValue)
                    } icon: {
                        Image(systemName: "circle.fill")
                            .foregroundStyle(t.color ?? Color.primary)
                    }
                    .tag(t)
                }
            } label: {
                Label("Accent Theme", systemImage: "paintpalette.fill")
            }
            .accessibilityLabel("Select accent theme color")
        }
    }

    private var dataSection: some View {
        Section("Data") {
            Button(role: .destructive) {
                showResetCountersAlert = true
            } label: {
                Label("Reset All Counters", systemImage: "arrow.counterclockwise")
            }
            .accessibilityLabel("Reset all counters to zero")

            Button(role: .destructive) {
                showClearStatsAlert = true
            } label: {
                Label("Clear Statistics", systemImage: "trash.fill")
            }
            .accessibilityLabel("Clear all statistics and history")

            ShareLink(item: csvExport) {
                Label("Export Data (CSV)", systemImage: "square.and.arrow.up")
                    .foregroundStyle(.primary)
            }
            .accessibilityLabel("Export all counter data as a CSV file")
        }
    }

    private var aboutSection: some View {
        Section("About") {
            LabeledContent("Version", value: appVersion)

            Link(destination: URL(string: "https://apps.apple.com")!) {
                Label("Rate this App", systemImage: "star.fill")
                    .foregroundStyle(.primary)
            }
            .accessibilityLabel("Rate this app on the App Store")

            Link(destination: URL(string: "https://www.apple.com/privacy")!) {
                Label("Privacy Policy", systemImage: "hand.raised.fill")
                    .foregroundStyle(.primary)
            }
            .accessibilityLabel("View Apple privacy policy")

            LabeledContent("Developer", value: "Malcolm Harrow")
        }
    }

    // MARK: - Helpers

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var csvExport: String {
        var lines = ["Date,Taps"]
        if let data = UserDefaults.standard.data(forKey: "stats_daily_records"),
           let records = try? JSONDecoder().decode([String: Int].self, from: data) {
            lines += records.sorted { $0.key < $1.key }.map { "\($0.key),\($0.value)" }
        }
        return lines.joined(separator: "\n")
    }

    private func resetAllCounters() {
        patternManager.resetAllCounts()
    }

    private func clearStats() {
        statsStore.resetStats()
    }
}
