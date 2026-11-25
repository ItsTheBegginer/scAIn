// SettingsView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Settings Screen: Routing configuration, model thresholds, privacy & debug status

import SwiftUI
import FoundationModels

public struct SettingsView: View {
    @AppStorage("cloudThreshold") private var cloudThreshold: Double = 0.65
    @AppStorage("maxChunkCount") private var maxChunkCount: Int = 4
    @AppStorage("enableCloudFallback") private var enableCloudFallback: Bool = true
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            Form {
                Section("Hybrid Inference Engine") {
                    HStack {
                        Text("On-Device Foundation Model")
                        Spacer()
                        Text(SystemLanguageModel.default.isAvailable ? "Available" : "Unsupported")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(SystemLanguageModel.default.isAvailable ? .green : .red)
                    }
                    
                    HStack {
                        Text("Cloud Fallback Model")
                        Spacer()
                        Text(RemoteConfigManager.shared.cloudModelName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Toggle("Enable Cloud Fallback", isOn: $enableCloudFallback)
                }
                
                Section(header: Text("Routing & Grounding"), footer: Text("Questions with retrieval confidence below the threshold or exceeding on-device token context route to Gemini Flash.")) {
                    Stepper("Max Context Chunks: \(maxChunkCount)", value: $maxChunkCount, in: 1...8)
                    
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Cloud Routing Confidence")
                            Spacer()
                            Text(String(format: "%.0f%%", cloudThreshold * 100))
                                .font(.caption.monospacedDigit())
                        }
                        Slider(value: $cloudThreshold, in: 0.2...0.9, step: 0.05)
                    }
                }
                
                Section("Privacy & Storage") {
                    HStack {
                        Text("Local Indexed Storage")
                        Spacer()
                        Text("4.2 MB")
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Text("Data Residency")
                        Spacer()
                        Text("Zero Cloud Storage by Default")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }
                
                Section("Dev & Debug Spikes") {
                    NavigationLink("Spike A: 10 On-Device Q&A", destination: SpikeAView())
                    NavigationLink("Spike B: PDF Chunk Extraction", destination: SpikeBView())
                    NavigationLink("Hello Hybrid Playground", destination: HelloHybridView())
                }
                
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0 (Build 1)")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("License")
                        Spacer()
                        Text("Apache-2.0")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}
