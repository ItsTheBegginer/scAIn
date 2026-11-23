// SpikeAView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Phase 0 — Spike A: On-device model with hand-chunked text
// Goal: Ask 10 questions against hand-chunked textbook content on-device

import SwiftUI
import FirebaseAI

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
    
    @State private var results: [(question: String, answer: String, success: Bool)] = []
    @State private var isRunning = false
    @State private var currentIndex = 0
    
    var body: some View {
        NavigationStack {
            List {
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
                    ForEach(Array(results.enumerated()), id: \.offset) { index, result in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundStyle(result.success ? .green : .red)
                                Text("Q\(index + 1)")
                                    .font(.caption.weight(.bold))
                            }
                            Text(result.question).font(.subheadline.weight(.medium))
                            Text(result.answer).font(.caption).foregroundStyle(.secondary).lineLimit(3)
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
        
        let ai = FirebaseAI.firebaseAI()
        let model = ai.generativeModel(
            modelName: "gemini-2.5-flash",
            location: .onDevice
        )
        
        for (index, question) in Self.spikeQuestions.enumerated() {
            currentIndex = index
            let prompt = buildPrompt(question: question)
            
            do {
                let result = try await model.generateContent(prompt)
                let answer = result.text ?? "No response"
                results.append((question: question, answer: answer, success: true))
            } catch {
                results.append((question: question, answer: "Error: \(error.localizedDescription)", success: false))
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
