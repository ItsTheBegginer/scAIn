// ContentView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Main Navigation Shell hosting Library, Ask, and Settings

import SwiftUI

@available(iOS 26.0, *)
public struct ContentView: View {
    public init() {}
    
    public var body: some View {
        TabView {
            Tab("Library", systemImage: "books.vertical.fill") {
                LibraryView()
            }
            
            Tab("Ask", systemImage: "sparkles") {
                NavigationStack {
                    AskView(notebookTitle: "Physics 101: Mechanics")
                }
            }
            
            Tab("Settings", systemImage: "gearshape.fill") {
                SettingsView()
            }
        }
        .tint(Theme.Colors.primary)
    }
}

#Preview {
    if #available(iOS 26.0, *) {
        ContentView()
    }
}
