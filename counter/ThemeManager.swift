// ThemeManager.swift
// Defines the AppTheme enum (system, blue, purple, orange, green, red) and the Observable
// ThemeManager that persists the user's chosen accent colour and resolves it across all views.
// (c) Malcolm Harrow 2026

import SwiftUI
import Observation

enum AppTheme: String, CaseIterable, Identifiable {
    case system = "System"
    case blue = "Blue"
    case purple = "Purple"
    case orange = "Orange"
    case green = "Green"
    case red = "Red"

    var id: String { rawValue }

    var color: Color? {
        switch self {
        case .system: return nil
        case .blue: return .blue
        case .purple: return .purple
        case .orange: return .orange
        case .green: return .green
        case .red: return .red
        }
    }
}

@Observable @MainActor
final class ThemeManager {
    var theme: AppTheme = .system {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: "pref_theme") }
    }

    init() {
        let raw = UserDefaults.standard.string(forKey: "pref_theme") ?? AppTheme.system.rawValue
        theme = AppTheme(rawValue: raw) ?? .system
    }

    func resolve(_ counterColor: Color) -> Color {
        theme.color ?? counterColor
    }
}
