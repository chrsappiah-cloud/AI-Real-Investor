//
//  AI_Real_InvestorApp.swift
//  AI Real Investor
//
//  Created by Christopher Appiah-Thompson  on 11/6/2026.
//

import SwiftUI
import SwiftData

@main
struct AI_Real_InvestorApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            InvestorProfile.self,
            PortfolioHolding.self,
            DealOpportunity.self,
            StrategyDraft.self,
            SyncCheckpoint.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
