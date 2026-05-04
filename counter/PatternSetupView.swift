// PatternSetupView.swift
// Form sheet for creating and editing knitting patterns. Covers pattern name, total rows,
// repeat length, colour picker, stitch tracking toggles, and per-row colour change entries.
// (c) Malcolm Harrow 2026

import SwiftUI

struct PatternSetupView: View {
    @Binding var pattern: KnittingPattern
    var isNew: Bool = false
    @Environment(PatternManager.self) private var patternManager
    @Environment(\.dismiss) private var dismiss

    @State private var draft: KnittingPattern

    init(pattern: Binding<KnittingPattern>, isNew: Bool = false) {
        self._pattern = pattern
        self.isNew = isNew
        self._draft = State(initialValue: pattern.wrappedValue)
    }

    var body: some View {
        NavigationStack {
            Form {
                basicInfoSection
                colorSection
                trackingSection
                colorChangesSection
            }
            .navigationTitle(isNew ? "New Project" : "Edit Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isNew ? "Create" : "Save") { save() }
                        .disabled(draft.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    // MARK: - Sections

    private var basicInfoSection: some View {
        Section("Pattern Info") {
            TextField("Pattern name", text: $draft.name)
                .autocorrectionDisabled()
                .accessibilityLabel("Pattern name")

            Stepper("Total Rows: \(draft.totalRows)", value: $draft.totalRows, in: 1...500)
                .accessibilityValue("\(draft.totalRows) rows")

            Stepper(
                draft.repeatLength == 0
                    ? "Repeat Length: Off"
                    : "Repeat Length: \(draft.repeatLength)",
                value: $draft.repeatLength,
                in: 0...20
            )
            .accessibilityValue(draft.repeatLength == 0 ? "off" : "\(draft.repeatLength)")
        }
    }

    private var colorSection: some View {
        Section("Color") {
            ColorPicker("Project Color", selection: Binding(
                get: { Color(hex: draft.colorHex) ?? .purple },
                set: { draft.colorHex = $0.hexString }
            ), supportsOpacity: false)
        }
    }

    private var trackingSection: some View {
        Section("Tracking") {
            Toggle("Track Stitch Count", isOn: $draft.isTrackingStitches)
                .accessibilityLabel("Track stitch count")

            if draft.isTrackingStitches {
                Stepper(
                    draft.targetStitchCount.map { "Target Stitches: \($0)" } ?? "Target Stitches: None",
                    value: Binding(
                        get: { draft.targetStitchCount ?? 0 },
                        set: { draft.targetStitchCount = $0 > 0 ? $0 : nil }
                    ),
                    in: 0...500
                )
                .accessibilityLabel("Target stitch count")
            }

            Toggle("Track Pattern Repeats", isOn: $draft.isTrackingRepeats)
                .accessibilityLabel("Track pattern repeats")
        }
    }

    private var colorChangesSection: some View {
        Section {
            ForEach($draft.colorChanges) { $change in
                HStack(spacing: 12) {
                    TextField("Row", value: $change.row, format: .number)
                        .keyboardType(.numberPad)
                        .frame(width: 56)
                        .accessibilityLabel("Row number")

                    Divider()

                    TextField("Color name", text: $change.colorName)
                        .accessibilityLabel("Color name")
                }
            }
            .onDelete { draft.colorChanges.remove(atOffsets: $0) }

            Button {
                let nextRow = (draft.colorChanges.map(\.row).max() ?? 0) + 10
                draft.colorChanges.append(ColorChange(row: min(nextRow, draft.totalRows), colorName: ""))
            } label: {
                Label("Add Color Change", systemImage: "plus.circle.fill")
            }
            .accessibilityLabel("Add color change")
        } header: {
            Text("Color Changes")
        } footer: {
            if draft.colorChanges.isEmpty {
                Text("No color changes defined")
            }
        }
    }

    // MARK: - Actions

    private func save() {
        draft.name = draft.name.trimmingCharacters(in: .whitespaces)
        if isNew {
            patternManager.addPattern(draft)
            patternManager.setActivePattern(id: draft.id)
        } else {
            patternManager.updatePattern(draft)
        }
        dismiss()
    }
}
