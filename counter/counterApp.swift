// counterApp.swift
// Entry point for the Knitting Row Counter app. Initialises the Google Mobile Ads SDK and
// injects shared environment objects (ThemeManager, PatternManager, StatsStore) into the view hierarchy.
// (c) Malcolm Harrow 2026

import SwiftUI
import GoogleMobileAds

@main
struct CounterApp: App {
    @State private var rootViewController: UIViewController?
    @State private var themeManager = ThemeManager()
    @State private var patternManager = PatternManager()
    @State private var statsStore = StatsStore()

    init() {
        MobileAds.shared.start { _ in }
    }

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(themeManager)
                .environment(patternManager)
                .environment(statsStore)
                .environment(\.rootViewController, rootViewController)
                .background(
                    RootViewControllerResolver { vc in
                        rootViewController = vc
                    }
                )
        }
    }
}

// Captures the hosting UIViewController by reading up from the first
// UIView that lands in a window — reliable after the first layout pass.
private struct RootViewControllerResolver: UIViewRepresentable {
    let onResolve: (UIViewController) -> Void

    func makeUIView(context: Context) -> UIView {
        let view = ResolverView()
        view.onResolve = onResolve
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    private final class ResolverView: UIView {
        var onResolve: ((UIViewController) -> Void)?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let root = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first?.windows.first?.rootViewController else { return }
            DispatchQueue.main.async { self.onResolve?(root) }
        }
    }
}
