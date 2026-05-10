// BasketballAIApp.swift
// BasketballAI — App entry point

import SwiftUI

@main
struct BasketballAIApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
                .preferredColorScheme(.dark)  // basketball apps look best dark
        }
    }
}
