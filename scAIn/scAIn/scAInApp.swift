// scAInApp.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0

import SwiftUI
import SwiftData
import FirebaseCore
import FirebaseAppCheck

@main
struct scAInApp: App {
    
    init() {
        // Set up App Check debug provider for development
        #if DEBUG
        AppCheck.setAppCheckProviderFactory(AppCheckDebugProviderFactory())
        #endif
        
        FirebaseApp.configure()
        
        // Fetch bundled or remote overrides
        Task {
            await RemoteConfigManager.shared.fetchLatestConfig()
        }
    }
    
    var body: some Scene {
        WindowGroup {
            if #available(iOS 26.0, *) {
                ContentView()
                    .modelContainer(for: [Notebook.self, Document.self, Chunk.self, Conversation.self, Message.self])
            } else {
                Text("scAIn requires iOS 26.0 or later")
            }
        }
    }
}
