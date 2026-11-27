// HelloHybridView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Phase 0: Hello Hybrid — demonstrates on-device vs cloud model routing
// Uses Apple FoundationModels + Firebase AI Logic unified LanguageModel protocol

import SwiftUI
import FoundationModels
import FirebaseAILogic

/// Which model produced the answer
public enum ModelSource: String, Sendable {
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
    private var onDeviceAvailable: Bool {
        SystemLanguageModel.default.isAvailable
    }
    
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
    
    private func askOnDevice() async {
        isLoading = true
        errorMessage = nil
        response = ""
        modelSource = .onDevice
        
        do {
            // Uses Firebase AI Logic's HybridModel with SystemLanguageModel as primary and Gemini as secondary
            let ai = FirebaseAI.firebaseAI(backend: .googleAI())
            let systemModel = FirebaseAI.SystemLanguageModel.default
            let cloudModel = ai.geminiModel(name: RemoteConfigManager.shared.cloudModelName)
            
            let hybridModel = HybridModel(primary: systemModel, secondary: cloudModel)
            let session = ai.generativeModelSession(model: hybridModel)
            
            let result = try await session.respond(to: prompt)
            response = result.content
            
            // Check modelVersion from rawResponse to verify which model answered
            if result.rawResponse.modelVersion == systemModel._modelName {
                modelSource = .onDevice
            } else {
                modelSource = .cloud
            }
        } catch {
            var msg = error.localizedDescription
            if let genError = error as? GenerateContentError, case .internalError(let underlying) = genError {
                msg = underlying.localizedDescription
            }
            errorMessage = "On-device inference error: \(msg)"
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
            // Explicit cloud generation using Firebase AI Logic
            let ai = FirebaseAI.firebaseAI(backend: .googleAI())
            let cloudModel = ai.geminiModel(name: RemoteConfigManager.shared.cloudModelName)
            let session = ai.generativeModelSession(model: cloudModel)
            
            let result = try await session.respond(to: prompt)
            response = result.content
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
