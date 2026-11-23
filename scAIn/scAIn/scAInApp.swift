// scAInApp.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0

import SwiftUI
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
    }
    
    var body: some Scene {
        WindowGroup {
            if #available(iOS 26.0, *) {
                ContentView()
            } else {
                Text("scAIn requires iOS 26.0 or later")
            }
        }
    }
}
