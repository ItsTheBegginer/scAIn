// HelloHybridView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Phase 0: Hello Hybrid — demonstrates on-device vs cloud model routing

import SwiftUI
import FirebaseAI

/// Which model produced the answer
enum ModelSource: String {
    case onDevice = "On-Device"
    case cloud = "Cloud"
    case none = "—"
}

@available(iOS 26.0, *)
struct HelloHybridView: View {
    @State private var prompt: String = ""
    @State private var response: String = ""
    @State private var modelSource: ModelSource = .none
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    
    // On-device availability
    @State private var onDeviceAvailable: Bool = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Status card
                    statusCard
                    
                    // Input
                    promptInput
                    
                    // Actions
                    actionButtons
                    
                    // Response
                    if !response.isEmpty {
                        responseCard
                    }
                    
                    // Error
                    if let error = errorMessage {
                        errorCard(error)
                    }
                }
                .padding()
            }
            .navigationTitle("scAIn")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    modelBadge
                }
            }
        }
        .task {
            checkOnDeviceAvailability()
        }
    }
    
    // MARK: - Subviews
    
    private var statusCard: some View {
        HStack {
            Image(systemName: onDeviceAvailable ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(onDeviceAvailable ? .green : .orange)
            Text(onDeviceAvailable ? "Apple Intelligence available" : "Apple Intelligence unavailable — cloud only")
                .font(.subheadline)
            Spacer()
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var promptInput: some View {
        TextField("Ask a question…", text: $prompt, axis: .vertical)
            .textFieldStyle(.plain)
            .padding()
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .lineLimit(3...6)
    }
    
    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button {
                Task { await askOnDevice() }
            } label: {
                Label("On-Device", systemImage: "iphone")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
            .disabled(isLoading || !onDeviceAvailable || prompt.isEmpty)
            
            Button {
                Task { await askCloud() }
            } label: {
                Label("Cloud", systemImage: "cloud")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.purple)
            .disabled(isLoading || prompt.isEmpty)
        }
    }
    
    private var responseCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Response")
                    .font(.headline)
                Spacer()
                modelBadgeInline
            }
            
            Text(response)
                .font(.body)
                .textSelection(.enabled)
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func errorCard(_ message: String) -> some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding()
        .background(Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var modelBadge: some View {
        Text(modelSource.rawValue)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(badgeColor.opacity(0.2))
            .foregroundStyle(badgeColor)
            .clipShape(Capsule())
    }
    
    private var modelBadgeInline: some View {
        HStack(spacing: 4) {
            Image(systemName: modelSource == .onDevice ? "iphone" : "cloud")
                .font(.caption2)
            Text(modelSource.rawValue)
                .font(.caption2.weight(.semibold))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(badgeColor.opacity(0.2))
        .foregroundStyle(badgeColor)
        .clipShape(Capsule())
    }
    
    private var badgeColor: Color {
        switch modelSource {
        case .onDevice: return .blue
        case .cloud: return .purple
        case .none: return .gray
        }
    }
    
    // MARK: - Logic
    
    private func checkOnDeviceAvailability() {
        // Check if Apple Intelligence / Foundation Models are available
        if #available(iOS 26.0, *) {
            // The on-device model availability check via Firebase AI Logic
            let model = FirebaseAI.firebaseAI().generativeModel(
                modelName: "gemini-2.5-flash",
                location: .onDevice
            )
            // For now, check a simpler heuristic — we'll refine in Spike A
            onDeviceAvailable = true // Will be validated on physical device
        } else {
            onDeviceAvailable = false
        }
    }
    
    private func askOnDevice() async {
        isLoading = true
        errorMessage = nil
        response = ""
        modelSource = .onDevice
        
        do {
            let ai = FirebaseAI.firebaseAI()
            let model = ai.generativeModel(
                modelName: "gemini-2.5-flash",
                location: .onDevice
            )
            
            let result = try await model.generateContent(prompt)
            response = result.text ?? "No response generated."
            modelSource = .onDevice
        } catch {
            errorMessage = "On-device error: \(error.localizedDescription)"
            modelSource = .none
        }
        
        isLoading = false
    }
    
    private func askCloud() async {
        isLoading = true
        errorMessage = nil
        response = ""
        modelSource = .cloud
        
        do {
            let ai = FirebaseAI.firebaseAI()
            let model = ai.generativeModel(modelName: "gemini-2.5-flash")
            
            let result = try await model.generateContent(prompt)
            response = result.text ?? "No response generated."
            modelSource = .cloud
        } catch {
            errorMessage = "Cloud error: \(error.localizedDescription)"
            modelSource = .none
        }
        
        isLoading = false
    }
}

#Preview {
    if #available(iOS 26.0, *) {
        HelloHybridView()
    }
}
