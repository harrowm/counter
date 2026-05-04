// KnittingPattern.swift
// Core data models for the app. Defines KnittingPattern (name, row count, repeat settings, colour)
// and ColorChange (row-specific yarn colour instructions), both Codable for UserDefaults persistence.
// (c) Malcolm Harrow 2026

import Foundation

struct ColorChange: Codable, Identifiable, Equatable, Hashable {
    var id: UUID = UUID()
    var row: Int
    var colorName: String
}

struct KnittingPattern: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    var totalRows: Int
    var repeatLength: Int
    var targetStitchCount: Int?
    var colorChanges: [ColorChange]
    var isTrackingStitches: Bool
    var isTrackingRepeats: Bool
    var count: Int
    var colorHex: String

    init(
        id: UUID = UUID(),
        name: String,
        totalRows: Int,
        repeatLength: Int = 0,
        targetStitchCount: Int? = nil,
        colorChanges: [ColorChange] = [],
        isTrackingStitches: Bool = false,
        isTrackingRepeats: Bool = false,
        count: Int = 0,
        colorHex: String = "#AF52DE"
    ) {
        self.id = id
        self.name = name
        self.totalRows = totalRows
        self.repeatLength = repeatLength
        self.targetStitchCount = targetStitchCount
        self.colorChanges = colorChanges
        self.isTrackingStitches = isTrackingStitches
        self.isTrackingRepeats = isTrackingRepeats
        self.count = count
        self.colorHex = colorHex
    }
}
