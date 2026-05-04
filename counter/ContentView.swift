// ContentView.swift
// Main counter screen. Displays the active knitting project's row count with increment and decrement
// buttons, a project picker, a rewarded-ad bonus button, and knitting-alert integration.
// (c) Malcolm Harrow 2026

import SwiftUI

struct ContentView: View {
    @Environment(PatternManager.self) private var patternManager
    @Environment(StatsStore.self) private var statsStore
    @State private var adManager = RewardedAdManager()
    @Environment(\.rootViewController) private var rootViewController
    @Environment(ThemeManager.self) private var themeManager
    @AppStorage("pref_haptics") private var hapticsEnabled = true

    @State private var alertManager = KnittingAlertManager()
    @State private var showResetAlert = false
    @State private var counterAnimation = false
    @State private var showAdErrorAlert = false
    @State private var bonusAnimation = false

    private var accentColor: Color {
        let patternColor = Color(hex: patternManager.activePattern?.colorHex ?? "#AF52DE") ?? .purple
        return themeManager.resolve(patternColor)
    }

    // MARK: - Actions

    private func increment(by amount: Int = 1) {
        withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) {
            counterAnimation.toggle()
            patternManager.increment(by: amount)
        }
        if hapticsEnabled { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
        statsStore.recordTaps(amount)
        if let pattern = patternManager.activePattern {
            alertManager.checkForAlerts(currentRow: patternManager.currentCount, pattern: pattern)
        }
    }

    private func decrement() {
        withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) {
            counterAnimation.toggle()
            patternManager.decrement()
        }
    }

    private func reset() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            patternManager.resetCurrent()
        }
    }

    private func watchRewardedAd() {
        guard let vc = rootViewController else { return }
        adManager.showAd(from: vc) { amount in
            withAnimation(.spring(response: 0.25, dampingFraction: 0.45)) { bonusAnimation = true }
            increment(by: amount)
            Task {
                try? await Task.sleep(for: .seconds(0.6))
                await MainActor.run { withAnimation { bonusAnimation = false } }
            }
        }
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    accentColor.opacity(0.12),
                    Color(UIColor.systemBackground),
                    accentColor.opacity(0.06)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                pickerSection.padding(.top, 20)
                Spacer()
                counterDisplay
                Spacer()
                controlButtons
                adRewardButton.padding(.bottom, 12)
                resetButton.padding(.bottom, 16)
            }
        }
        .alert("Reset Counter", isPresented: $showResetAlert) {
            Button("Reset", role: .destructive) { reset() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to reset \"\(patternManager.activePattern?.name ?? "counter")\" to zero?")
        }
        .alert("Ad Unavailable", isPresented: $showAdErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(adManager.errorMessage ?? "The rewarded ad could not be loaded. Please try again later.")
        }
        .onChange(of: adManager.errorMessage) { _, newValue in
            if newValue != nil { showAdErrorAlert = true }
        }
        .alert(
            alertManager.alertInfo?.type.title ?? "",
            isPresented: Binding(
                get: { alertManager.alertInfo != nil },
                set: { if !$0 { alertManager.alertInfo = nil } }
            ),
            presenting: alertManager.alertInfo
        ) { _ in
            Button("OK") {}
        } message: { info in
            Text(info.message)
        }
    }

    // MARK: - Subviews

    private var pickerSection: some View {
        Picker("Project", selection: Binding(
            get: { patternManager.activePatternID ?? patternManager.patterns.first?.id ?? UUID() },
            set: { patternManager.setActivePattern(id: $0) }
        )) {
            ForEach(patternManager.patterns) { pattern in
                Text(pattern.name).tag(pattern.id)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 20)
    }

    private var counterDisplay: some View {
        ZStack(alignment: .topTrailing) {
            Text("\(patternManager.currentCount)")
                .font(.system(size: 96, weight: .bold, design: .rounded))
                .foregroundStyle(accentColor)
                .contentTransition(.numericText())
                .scaleEffect(counterAnimation ? 1.06 : 1.0)
                .animation(.spring(response: 0.2, dampingFraction: 0.5), value: counterAnimation)
                .minimumScaleFactor(0.4)
                .lineLimit(1)
                .padding(.horizontal, 20)

            if bonusAnimation {
                Text("+10")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.green)
                    .transition(.asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal: .move(edge: .top).combined(with: .opacity)
                    ))
                    .offset(x: -8, y: -12)
            }
        }
    }

    private var controlButtons: some View {
        HStack(spacing: 32) {
            CounterButton(
                symbol: "minus",
                color: accentColor,
                size: 72,
                isDisabled: patternManager.currentCount == 0,
                action: decrement
            )
            CounterButton(
                symbol: "plus",
                color: accentColor,
                size: 112,
                isDisabled: false,
                action: { increment() }
            )
        }
        .padding(.bottom, 40)
    }

    private var adRewardButton: some View {
        Button { watchRewardedAd() } label: {
            HStack(spacing: 8) {
                if adManager.isLoading {
                    ProgressView().tint(.white).scaleEffect(0.85)
                } else {
                    Image(systemName: "play.rectangle.fill")
                }
                Text(adManager.isLoading ? "Loading Ad…" : "Watch Ad for +10")
                    .fontWeight(.semibold)
            }
            .font(.body)
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(
                Capsule().fill(adManager.isAdReady ? accentColor : Color(UIColor.systemGray3))
            )
        }
        .disabled(!adManager.isAdReady)
        .animation(.easeInOut(duration: 0.2), value: adManager.isAdReady)
        .animation(.easeInOut(duration: 0.2), value: adManager.isLoading)
        .accessibilityLabel("Watch a rewarded ad to add 10 to the counter")
    }

    private var resetButton: some View {
        Button { showResetAlert = true } label: {
            Label("Reset", systemImage: "arrow.counterclockwise")
                .font(.body.weight(.medium))
                .foregroundStyle(patternManager.currentCount == 0
                    ? Color(UIColor.tertiaryLabel)
                    : Color(UIColor.secondaryLabel))
        }
        .disabled(patternManager.currentCount == 0)
        .animation(.easeInOut(duration: 0.2), value: patternManager.currentCount == 0)
    }
}

// MARK: - CounterButton

struct CounterButton: View {
    let symbol: String
    let color: Color
    let size: CGFloat
    let isDisabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.35, weight: .semibold))
                .foregroundStyle(isDisabled ? Color(UIColor.tertiaryLabel) : color)
                .frame(width: size, height: size)
                .background(Circle().fill(isDisabled ? Color(UIColor.tertiarySystemFill) : color.opacity(0.15)))
                .overlay(Circle().strokeBorder(isDisabled ? Color.clear : color.opacity(0.3), lineWidth: 1.5))
        }
        .buttonStyle(CounterButtonStyle())
        .disabled(isDisabled)
        .accessibilityLabel(symbol == "plus" ? "Increment" : "Decrement")
        .accessibilityHint(symbol == "plus" ? "Adds one to the counter" : "Subtracts one from the counter")
    }
}

private struct CounterButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

#Preview {
    ContentView()
        .environment(\.rootViewController, nil)
        .environment(ThemeManager())
        .environment(PatternManager())
}
