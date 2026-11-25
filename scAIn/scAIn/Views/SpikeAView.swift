// SpikeAView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Phase 0 — Spike A: On-device model with hand-chunked text
// Uses Firebase AI Logic's HybridModel with SystemLanguageModel.default primary

import SwiftUI
import FirebaseAILogic

/// Hand-chunked sample text simulating scanned notes
struct SampleChunk: Identifiable {
    let id = UUID()
    let title: String
    let content: String
}

@available(iOS 26.0, *)
struct SpikeAView: View {
    // Sample chunks — simulating physics textbook notes
    static let sampleChunks: [SampleChunk] = [
        SampleChunk(
            title: "Newton's First Law",
            content: "An object at rest stays at rest and an object in motion stays in motion with the same speed and in the same direction unless acted upon by an unbalanced force. This is also known as the law of inertia."
        ),
        SampleChunk(
            title: "Newton's Second Law",
            content: "The acceleration of an object is directly proportional to the net force acting on it and inversely proportional to its mass. F = ma. Force is measured in Newtons (N), mass in kilograms (kg), and acceleration in m/s²."
        ),
        SampleChunk(
            title: "Newton's Third Law",
            content: "For every action, there is an equal and opposite reaction. When object A exerts a force on object B, object B simultaneously exerts a force equal in magnitude and opposite in direction on object A."
        ),
        SampleChunk(
            title: "Friction",
            content: "Friction is a force that opposes the relative motion of two surfaces in contact. Static friction prevents motion from starting. Kinetic friction acts on moving objects. The coefficient of friction μ relates the friction force to the normal force: f = μN."
        ),
        SampleChunk(
            title: "Work and Energy",
            content: "Work is done when a force causes displacement. W = F·d·cos(θ). The SI unit of work is the joule (J). Kinetic energy is the energy of motion: KE = ½mv². Potential energy due to gravity: PE = mgh."
        ),
    ]
    
    static let spikeQuestions: [String] = [
        "What is Newton's First Law?",
        "What is the formula for force?",
        "What happens when object A pushes object B?",
        "What is the difference between static and kinetic friction?",
        "How do you calculate work?",
        "What is kinetic energy?",
        "What units is force measured in?",
        "What is inertia?",
        "What is the formula for potential energy?",
        "What does the coefficient of friction relate?"
    ]
    
    struct SpikeResult: Identifiable {
        let id = UUID()
        let question: String
        let answer: String
        let success: Bool
        let modelUsed: String
    }
    
    @State private var results: [SpikeResult] = []
    @State private var isRunning = false
    @State private var currentIndex = 0
    @State private var onDeviceAvailable: Bool = false
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Image(systemName: onDeviceAvailable ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(onDeviceAvailable ? .green : .red)
                        Text(onDeviceAvailable ? "Firebase AI Logic (On-device ready)" : "On-device unavailable (Hybrid fallback active)")
                            .font(.subheadline)
                    }
                }
                
                Section("Source Chunks (\(Self.sampleChunks.count))") {
                    ForEach(Self.sampleChunks) { chunk in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(chunk.title).font(.headline)
                            Text(chunk.content).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                        }
                    }
                }
                
                Section("Spike Results (\(results.count)/\(Self.spikeQuestions.count))") {
                    if results.isEmpty && !isRunning {
                        Text("Tap Run to start the spike").foregroundStyle(.secondary)
                    }
                    if isRunning {
                        HStack {
                            ProgressView()
                            Text("Running Q\(currentIndex + 1) of \(Self.spikeQuestions.count)…")
                                .foregroundStyle(.secondary)
                        }
                    }
                    ForEach(results) { result in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundStyle(result.success ? .green : .red)
                                Text(result.question)
                                    .font(.subheadline.weight(.medium))
                                Spacer()
                                Text(result.modelUsed)
                                    .font(.caption2.weight(.bold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.blue.opacity(0.15))
                                    .foregroundStyle(.blue)
                                    .clipShape(Capsule())
                            }
                            Text(result.answer)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(4)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .navigationTitle("Spike A: On-Device")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(isRunning ? "Running…" : "Run Spike") {
                        Task { await runSpike() }
                    }
                    .disabled(isRunning)
                }
            }
            .task {
                onDeviceAvailable = FirebaseAI.SystemLanguageModel.default.isAvailable
            }
        }
    }
    
    private func buildPrompt(question: String) -> String {
        let context = Self.sampleChunks
            .map { "[\($0.title)]: \($0.content)" }
            .joined(separator: "\n\n")
        
        return """
        You are a study assistant. Answer the student's question using ONLY the provided notes. \
        If the notes don't contain the answer, say "Not found in notes."
        
        --- NOTES ---
        \(context)
        --- END NOTES ---
        
        Question: \(question)
        
        Answer concisely (1-3 sentences). Cite which note section you used.
        """
    }
    
    private func runSpike() async {
        isRunning = true
        results = []
        currentIndex = 0
        
        // Execute through Firebase AI Logic's HybridModel and GenerativeModelSession
        let ai = FirebaseAI.firebaseAI(backend: .googleAI())
        let systemModel = FirebaseAI.SystemLanguageModel.default
        let cloudModel = ai.geminiModel(name: RemoteConfigManager.shared.cloudModelName)
        let hybridModel = HybridModel(primary: systemModel, secondary: cloudModel)
        let session = ai.generativeModelSession(model: hybridModel)
        
        for (index, question) in Self.spikeQuestions.enumerated() {
            currentIndex = index
            let prompt = buildPrompt(question: question)
            
            do {
                let result = try await session.respond(to: prompt)
                let answer = result.content
                let modelTag = (result.rawResponse.modelVersion == systemModel._modelName) ? "On-Device" : "Cloud Fallback"
                results.append(SpikeResult(question: question, answer: answer, success: true, modelUsed: modelTag))
            } catch {
                results.append(SpikeResult(question: question, answer: "Error: \(error.localizedDescription)", success: false, modelUsed: "Failed"))
            }
        }
        
        isRunning = false
    }
}

#Preview {
    if #available(iOS 26.0, *) {
        SpikeAView()
    }
}
