// MainTabView.swift
// Root tab container with four tabs: Counter, Stats, Projects, and Settings. The Counter tab
// also hosts the banner ad view at the bottom of the screen.
// (c) Malcolm Harrow 2026

import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            CounterTab()
                .tabItem { Label("Counter", systemImage: "number.circle.fill") }

            StatsView()
                .tabItem { Label("Stats", systemImage: "chart.bar.fill") }

            ProjectsView()
                .tabItem { Label("Projects", systemImage: "list.clipboard.fill") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
    }
}

private struct CounterTab: View {
    var body: some View {
        VStack(spacing: 0) {
            ContentView()
            BannerAdView()
                .frame(height: 50)
                .frame(maxWidth: .infinity)
        }
    }
}
