// PatternManager.swift
// Observable store that owns all KnittingPattern instances and the active selection. Provides
// counter operations (increment, decrement, reset) and persists all pattern data to UserDefaults.
// (c) Malcolm Harrow 2026

import Foundation
import Observation

@Observable @MainActor
final class PatternManager {
    private(set) var patterns: [KnittingPattern] = []
    private(set) var activePatternID: UUID?

    var activePattern: KnittingPattern? {
        patterns.first { $0.id == activePatternID }
    }

    var currentCount: Int { activePattern?.count ?? 0 }

    @ObservationIgnored private let ud = UserDefaults.standard

    private enum Key {
        static let patterns = "saved_knitting_patterns"
        static let activeID = "active_knitting_pattern_id"
    }

    init() { load() }

    // MARK: - Counter operations

    func increment(by amount: Int = 1) {
        guard let i = patterns.firstIndex(where: { $0.id == activePatternID }) else { return }
        // Copy-mutate-replace: assigning back to patterns[i] ensures @Observable's registrar
        // records a write to `patterns`, guaranteeing SwiftUI re-renders the counter display.
        var updated = patterns[i]
        updated.count += amount
        patterns[i] = updated
        persist()
    }

    func decrement() {
        guard let i = patterns.firstIndex(where: { $0.id == activePatternID }) else { return }
        // Copy-mutate-replace: see increment(by:) for why this pattern is required.
        var updated = patterns[i]
        updated.count = max(0, updated.count - 1)
        patterns[i] = updated
        persist()
    }

    func resetCurrent() {
        guard let i = patterns.firstIndex(where: { $0.id == activePatternID }) else { return }
        // Copy-mutate-replace: see increment(by:) for why this pattern is required.
        var updated = patterns[i]
        updated.count = 0
        patterns[i] = updated
        persist()
    }

    func resetAllCounts() {
        for i in patterns.indices { patterns[i].count = 0 }
        persist()
    }

    // MARK: - Pattern CRUD

    func addPattern(_ pattern: KnittingPattern) {
        patterns.append(pattern)
        persist()
    }

    func updatePattern(_ pattern: KnittingPattern) {
        guard let i = patterns.firstIndex(where: { $0.id == pattern.id }) else { return }
        patterns[i] = pattern
        persist()
    }

    func deletePattern(id: UUID) {
        patterns.removeAll { $0.id == id }
        if activePatternID == id {
            activePatternID = patterns.first?.id
            ud.set(activePatternID?.uuidString, forKey: Key.activeID)
        }
        persist()
    }

    func setActivePattern(id: UUID) {
        guard patterns.contains(where: { $0.id == id }) else { return }
        activePatternID = id
        ud.set(id.uuidString, forKey: Key.activeID)
    }

    // MARK: - Persistence

    private func load() {
        if let data = ud.data(forKey: Key.patterns),
           let decoded = try? JSONDecoder().decode([KnittingPattern].self, from: data),
           !decoded.isEmpty {
            patterns = decoded
        } else {
            patterns = Self.defaultPatterns
            persist()
        }

        if let raw = ud.string(forKey: Key.activeID),
           let id = UUID(uuidString: raw),
           patterns.contains(where: { $0.id == id }) {
            activePatternID = id
        } else {
            activePatternID = patterns.first?.id
        }
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(patterns) else { return }
        ud.set(data, forKey: Key.patterns)
    }

    // MARK: - Defaults

    private static let defaultPatterns: [KnittingPattern] = [
        KnittingPattern(
            id: UUID(uuidString: "A0000000-0000-0000-0000-000000000001")!,
            name: "Basic Scarf",
            totalRows: 60,
            colorHex: "#007AFF"
        ),
        KnittingPattern(
            id: UUID(uuidString: "A0000000-0000-0000-0000-000000000002")!,
            name: "Cable Beanie",
            totalRows: 45,
            repeatLength: 6,
            isTrackingRepeats: true,
            colorHex: "#AF52DE"
        ),
        KnittingPattern(
            id: UUID(uuidString: "A0000000-0000-0000-0000-000000000003")!,
            name: "Colorwork Socks",
            totalRows: 120,
            colorChanges: [
                ColorChange(row: 20, colorName: "Contrast A"),
                ColorChange(row: 60, colorName: "Contrast B"),
            ],
            colorHex: "#FF9500"
        ),
    ]
}
