// KnittingAlertManager.swift
// Observable manager that fires contextual alerts as the row counter advances. Detects upcoming
// colour changes, completed repeats, and stitch-count reminders, with duplicate suppression per row.
// (c) Malcolm Harrow 2026

import SwiftUI

// MARK: - Alert model

enum KnittingAlertType {
    case colorChange(colorName: String)
    case repeatComplete(number: Int)
    case stitchCheck(target: Int?)

    var title: String {
        switch self {
        case .colorChange:    return "Colour Change Coming"
        case .repeatComplete: return "Repeat Complete"
        case .stitchCheck:    return "Check Stitches"
        }
    }
}

struct KnittingAlertInfo: Identifiable {
    let id = UUID()
    let type: KnittingAlertType
    let message: String
}

// MARK: - Manager

@Observable @MainActor
final class KnittingAlertManager {
    var alertInfo: KnittingAlertInfo?

    private var lastAlertedRow = -1
    private var lastPatternID: UUID?

    func checkForAlerts(currentRow: Int, pattern: KnittingPattern) {
        // Reset suppression state when pattern switches
        if pattern.id != lastPatternID {
            lastPatternID = pattern.id
            lastAlertedRow = -1
        }

        // Don't interrupt an unread alert; don't re-fire for the same row
        guard alertInfo == nil, currentRow > 0, currentRow != lastAlertedRow else { return }

        // 1. Colour change — alert 1 row before the change
        for change in pattern.colorChanges where change.row > 0 {
            if currentRow == change.row - 1 {
                fire(.colorChange(colorName: change.colorName),
                     message: "Switch to \(change.colorName) on the next row.",
                     row: currentRow)
                return
            }
        }

        // 2. Repeat completion (and optional stitch check at the same boundary)
        let rLen = pattern.repeatLength
        if rLen > 0, currentRow % rLen == 0 {
            let n = currentRow / rLen
            if pattern.isTrackingStitches {
                fire(.stitchCheck(target: pattern.targetStitchCount),
                     message: stitchMessage(repeatNum: n, target: pattern.targetStitchCount),
                     row: currentRow)
            } else {
                fire(.repeatComplete(number: n),
                     message: "Repeat \(n) complete — starting repeat \(n + 1).",
                     row: currentRow)
            }
            return
        }

        // 3. Standalone stitch check every 10 rows when no repeat length is set
        if pattern.isTrackingStitches, rLen == 0, currentRow % 10 == 0 {
            fire(.stitchCheck(target: pattern.targetStitchCount),
                 message: stitchMessage(repeatNum: nil, target: pattern.targetStitchCount),
                 row: currentRow)
        }
    }

    func triggerHaptic() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }

    // MARK: - Private

    private func fire(_ type: KnittingAlertType, message: String, row: Int) {
        lastAlertedRow = row
        alertInfo = KnittingAlertInfo(type: type, message: message)
        triggerHaptic()
    }

    private func stitchMessage(repeatNum: Int?, target: Int?) -> String {
        var msg = "Check your stitch count"
        if let n = repeatNum { msg += " — end of repeat \(n)" }
        if let t = target { msg += " (target: \(t) stitches)" }
        return msg + "."
    }
}
