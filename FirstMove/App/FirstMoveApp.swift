//
//  GambytApp.swift
//  Gambyt
//
//  A beginner-friendly chess openings trainer
//

import SwiftUI

/// Main entry point for the Gambyt app.
/// This app teaches chess openings through guided, interactive practice.
@main
struct GambytApp: App {
    /// Progress store for tracking user's learning progress
    @StateObject private var progressStore = ProgressStore()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(progressStore)
        }
    }
}

/// Root content view that manages the app's navigation
struct ContentView: View {
    var body: some View {
        NavigationStack {
            HomeView()
                .navigationBarTitleDisplayMode(.inline)
        }
    }
}
