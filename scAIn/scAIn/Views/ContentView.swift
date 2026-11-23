// ContentView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Phase 0: Tab-based navigation to access all spike views

import SwiftUI

@available(iOS 26.0, *)
struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Hello", systemImage: "hand.wave") {
                HelloHybridView()
            }
            
            Tab("Spike A", systemImage: "brain") {
                SpikeAView()
            }
            
            Tab("Spike B", systemImage: "doc.text.magnifyingglass") {
                SpikeBView()
            }
        }
    }
}

#Preview {
    if #available(iOS 26.0, *) {
        ContentView()
    }
}
