// ProjectsView.swift
// Projects tab listing all saved knitting patterns with status badges and row progress. Supports
// tap-to-select, swipe-to-edit, and swipe-to-delete (with confirmation), plus a sheet for new projects.
// Also houses the Color+Hex extension used by pattern colour pickers throughout the app.
// (c) Malcolm Harrow 2026

import SwiftUI
import Observation

// MARK: - Color+Hex

extension Color {
    init?(hex: String) {
        var h = hex.trimmingCharacters(in: .whitespaces)
        if h.hasPrefix("#") { h.removeFirst() }
        guard h.count == 6, let v = UInt64(h, radix: 16) else { return nil }
        self.init(
            red:   Double((v >> 16) & 0xFF) / 255,
            green: Double((v >>  8) & 0xFF) / 255,
            blue:  Double( v        & 0xFF) / 255
        )
    }

    var hexString: String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: nil)
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }
}

// MARK: - ProjectsView

struct ProjectsView: View {
    @Environment(PatternManager.self) private var patternManager
    @State private var editingPattern: KnittingPattern?
    @State private var newPattern = KnittingPattern(name: "", totalRows: 20)
    @State private var showNewPattern = false
    @State private var pendingDeleteID: UUID?
    @State private var showDeleteAlert = false

    private var pendingDeleteName: String {
        patternManager.patterns.first(where: { $0.id == pendingDeleteID })?.name ?? ""
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(patternManager.patterns) { pattern in
                    ProjectRow(pattern: pattern)
                        .contentShape(Rectangle())
                        .onTapGesture { patternManager.setActivePattern(id: pattern.id) }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            Button {
                                editingPattern = pattern
                            } label: {
                                Label("Edit", systemImage: "pencil")
                            }
                            .tint(.blue)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                pendingDeleteID = pattern.id
                                showDeleteAlert = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            .disabled(patternManager.patterns.count <= 1)
                        }
                }
            }
            .navigationTitle("Projects")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        newPattern = KnittingPattern(name: "", totalRows: 20)
                        showNewPattern = true
                    } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Add project")
                }
            }
            .sheet(isPresented: $showNewPattern) {
                PatternSetupView(pattern: $newPattern, isNew: true)
            }
            .sheet(item: $editingPattern) { pattern in
                PatternSetupView(pattern: .constant(pattern))
            }
            .alert("Delete \"\(pendingDeleteName)\"?", isPresented: $showDeleteAlert) {
                Button("Delete", role: .destructive) {
                    if let id = pendingDeleteID { patternManager.deletePattern(id: id) }
                    pendingDeleteID = nil
                }
                Button("Cancel", role: .cancel) { pendingDeleteID = nil }
            }
            .overlay {
                if patternManager.patterns.isEmpty {
                    ContentUnavailableView(
                        "No Projects",
                        systemImage: "crown.fill",
                        description: Text("Tap + to start a new knitting project")
                    )
                }
            }
        }
    }
}

// MARK: - ProjectRow

private struct ProjectRow: View {
    let pattern: KnittingPattern
    @Environment(PatternManager.self) private var patternManager

    private var patternColor: Color { Color(hex: pattern.colorHex) ?? .purple }

    private var statusBadge: (label: String, color: Color) {
        if pattern.count == 0 {
            return ("Not Started", .secondary)
        } else if pattern.count >= pattern.totalRows {
            return ("Complete", .green)
        } else {
            let pct = Int(Double(pattern.count) / Double(pattern.totalRows) * 100)
            return ("\(pct)%", patternColor)
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(patternColor)
                .frame(width: 12, height: 12)

            VStack(alignment: .leading, spacing: 3) {
                Text(pattern.name)
                    .font(.body.weight(.medium))
                HStack(spacing: 4) {
                    Text("Row \(pattern.count) of \(pattern.totalRows)")
                    if pattern.repeatLength > 0 {
                        Text("· \(pattern.repeatLength)-row repeat")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 8) {
                Text(statusBadge.label)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(statusBadge.color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(statusBadge.color.opacity(0.12), in: Capsule())

                if pattern.id == patternManager.activePatternID {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(patternColor)
                        .accessibilityLabel("Active project")
                }
            }
        }
        .padding(.vertical, 4)
    }
}
