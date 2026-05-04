// StatsView.swift
// Statistics dashboard showing today's taps, all-time total, current session count, and streak data.
// Renders a Swift Charts bar chart of the last seven days and persists all records to UserDefaults.
// (c) Malcolm Harrow 2026

import SwiftUI
import Charts
import Observation

// MARK: - Models

struct DailyRecord: Identifiable {
    let dateString: String
    var taps: Int
    var id: String { dateString }

    var shortLabel: String {
        guard let date = DateFormatter.statsDay.date(from: dateString) else { return "" }
        return DateFormatter.statsShortDay.string(from: date)
    }
}

// MARK: - StatsStore

@Observable @MainActor
final class StatsStore {
    private(set) var allTimeTaps = 0
    private(set) var todayTaps = 0
    private(set) var sessionTaps = 0
    private(set) var longestStreak = 0
    private(set) var currentStreak = 0
    private(set) var weekRecords: [DailyRecord] = []

    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private var allRecords: [String: Int] = [:]

    private enum Key {
        static let records = "stats_daily_records"
        static let allTime = "stats_all_time"
        static let longest = "stats_longest_streak"
    }

    init() { load() }

    private func load() {
        allTimeTaps = defaults.integer(forKey: Key.allTime)
        longestStreak = defaults.integer(forKey: Key.longest)
        if let data = defaults.data(forKey: Key.records),
           let decoded = try? JSONDecoder().decode([String: Int].self, from: data) {
            allRecords = decoded
        }
        todayTaps = allRecords[todayKey()] ?? 0
        weekRecords = buildWeekRecords()
        currentStreak = computeStreak()
    }

    func recordTaps(_ count: Int = 1) {
        let key = todayKey()
        allRecords[key, default: 0] += count
        allTimeTaps += count
        todayTaps = allRecords[key]!
        sessionTaps += count
        currentStreak = computeStreak()
        if currentStreak > longestStreak {
            longestStreak = currentStreak
            defaults.set(longestStreak, forKey: Key.longest)
        }
        weekRecords = buildWeekRecords()
        defaults.set(allTimeTaps, forKey: Key.allTime)
        if let data = try? JSONEncoder().encode(allRecords) {
            defaults.set(data, forKey: Key.records)
        }
    }

    func resetStats() {
        allRecords = [:]
        allTimeTaps = 0; todayTaps = 0; sessionTaps = 0
        longestStreak = 0; currentStreak = 0
        weekRecords = buildWeekRecords()
        defaults.removeObject(forKey: Key.records)
        defaults.removeObject(forKey: Key.allTime)
        defaults.removeObject(forKey: Key.longest)
    }

    private func todayKey() -> String { DateFormatter.statsDay.string(from: Date()) }

    private func buildWeekRecords() -> [DailyRecord] {
        let cal = Calendar.current
        return (0..<7).reversed().map { offset in
            let date = cal.date(byAdding: .day, value: -offset, to: Date())!
            let key = DateFormatter.statsDay.string(from: date)
            return DailyRecord(dateString: key, taps: allRecords[key] ?? 0)
        }
    }

    private func computeStreak() -> Int {
        let cal = Calendar.current
        var date = Date()
        if (allRecords[DateFormatter.statsDay.string(from: date)] ?? 0) == 0 {
            date = cal.date(byAdding: .day, value: -1, to: date)!
        }
        var streak = 0
        while (allRecords[DateFormatter.statsDay.string(from: date)] ?? 0) > 0 {
            streak += 1
            date = cal.date(byAdding: .day, value: -1, to: date)!
        }
        return streak
    }
}

private extension DateFormatter {
    static let statsDay: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()
    static let statsShortDay: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEE"
        return f
    }()
}

// MARK: - StatsView

struct StatsView: View {
    @Environment(StatsStore.self) private var store
    @State private var showResetAlert = false

    var body: some View {
        NavigationStack {
            Group {
                if store.allTimeTaps == 0 {
                    emptyState
                } else {
                    statsList
                }
            }
            .navigationTitle("Stats")
            .toolbar {
                if store.allTimeTaps > 0 {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Reset") { showResetAlert = true }
                            .foregroundStyle(.red)
                    }
                }
            }
            .alert("Reset Stats", isPresented: $showResetAlert) {
                Button("Reset All Stats", role: .destructive) { store.resetStats() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently erase all your stats and history.")
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView(
            "No Stats Yet",
            systemImage: "chart.bar.fill",
            description: Text("Start tapping to see your stats")
        )
    }

    private var statsList: some View {
        List {
            Section("Overview") {
                StatRow(title: "Today", value: store.todayTaps, symbol: "sun.max.fill", color: .orange)
                StatRow(title: "All Time", value: store.allTimeTaps, symbol: "infinity.circle.fill", color: .blue)
                StatRow(title: "This Session", value: store.sessionTaps, symbol: "bolt.fill", color: .yellow)
            }

            Section("Streaks") {
                StatRow(title: "Current Streak", value: store.currentStreak,
                        symbol: "flame.fill", color: .orange,
                        unit: store.currentStreak == 1 ? "day" : "days")
                StatRow(title: "Longest Streak", value: store.longestStreak,
                        symbol: "trophy.fill", color: .yellow,
                        unit: store.longestStreak == 1 ? "day" : "days")
                if store.longestStreak > 0 {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Progress to record")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        ProgressView(value: min(Double(store.currentStreak) / Double(store.longestStreak), 1.0))
                            .tint(.orange)
                    }
                    .padding(.vertical, 4)
                }
            }

            Section("Last 7 Days") {
                Chart(store.weekRecords) { record in
                    BarMark(
                        x: .value("Day", record.shortLabel),
                        y: .value("Taps", record.taps)
                    )
                    .foregroundStyle(.blue.gradient)
                    .cornerRadius(4)
                }
                .frame(height: 150)
                .chartYScale(domain: .automatic(includesZero: true))
                .chartXAxis { AxisMarks { _ in AxisValueLabel() } }
                .chartYAxis {
                    AxisMarks(position: .leading) { _ in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .listStyle(.insetGrouped)
        .ignoresSafeArea(.container, edges: .bottom)
        .contentMargins(.bottom, 100, for: .scrollContent)
    }
}

// MARK: - StatRow

private struct StatRow: View {
    let title: String
    let value: Int
    let symbol: String
    let color: Color
    var unit: String = ""

    var body: some View {
        HStack {
            Image(systemName: symbol)
                .foregroundStyle(color)
                .frame(width: 28)
            Text(title)
            Spacer()
            Text(unit.isEmpty ? "\(value)" : "\(value) \(unit)")
                .font(.body.monospacedDigit().weight(.semibold))
                .foregroundStyle(.secondary)
        }
    }
}
