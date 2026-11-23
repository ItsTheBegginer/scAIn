// HybridRouter.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Routing engine: selects on-device Apple Foundation Model vs Firebase Gemini Flash

import Foundation
import FoundationModels
import FirebaseAILogic

public struct HybridAnswer: Sendable {
    public let text: String
    public let sourceModel: ModelSource
    public let sourceTitles: [String]
    public let pageNumber: Int
    public let confidence: Double
    
    public init(text: String, sourceModel: ModelSource, sourceTitles: [String], pageNumber: Int, confidence: Double) {
        self.text = text
        self.sourceModel = sourceModel
        self.sourceTitles = sourceTitles
        self.pageNumber = pageNumber
        self.confidence = confidence
    }
}

public final class HybridRouter: Sendable {
    public static let shared = HybridRouter()
    private let retriever = BM25Retriever()
    
    public init() {}
    
    /// Heuristic to detect questions requiring complex multi-step reasoning or mathematical proofs
    public func isComplexReasoningQuery(_ query: String) -> Bool {
        let complexTriggers = ["derive", "proof", "prove", "step by step integral", "differential", "multivariable", "solve equation for"]
        let lower = query.lowercased()
        return complexTriggers.contains { lower.contains($0) }
    }
    
    /// Executes hybrid retrieval-augmented generation (RAG)
    public func answer(query: String, chunks: [ChunkSearchItem], threshold: Double = 0.5, forceCloud: Bool = false) async throws -> HybridAnswer {
        let scored = retriever.retrieve(query: query, from: chunks, topK: 3)
        let topScore = scored.first?.score ?? 0.0
        let normalizedConfidence = min(1.0, topScore / 5.0)
        
        let titles = scored.map(\.title)
        let primaryPage = scored.first?.pageNumber ?? 1
        
        let notesContext = scored.map { "[\($0.title) - Page \($0.pageNumber)]\n\($0.content)" }.joined(separator: "\n\n")
        let prompt = """
        You are a personalized study assistant. Answer the student's question using ONLY the provided notes.
        If the notes do not have enough info, say "Not found in your notes."
        
        --- NOTES ---
        \(notesContext.isEmpty ? "No relevant notes found." : notesContext)
        --- END NOTES ---
        
        Question: \(query)
        Answer concisely and mention the page number.
        """
        
        let onDeviceAvailable = SystemLanguageModel.default.isAvailable
        let shouldOffloadToCloud = forceCloud || !onDeviceAvailable || isComplexReasoningQuery(query) || (normalizedConfidence < threshold)
        
        if !shouldOffloadToCloud {
            do {
                let session = LanguageModelSession()
                let result = try await session.respond(to: prompt)
                return HybridAnswer(
                    text: result.content,
                    sourceModel: .onDevice,
                    sourceTitles: titles,
                    pageNumber: primaryPage,
                    confidence: normalizedConfidence
                )
            } catch {
                // Fall back to cloud on error
            }
        }
        
        // Cloud route (Firebase AI Logic Gemini 2.5 Flash)
        let ai = FirebaseAI.firebaseAI(backend: .googleAI())
        let model = ai.generativeModel(modelName: "gemini-2.5-flash")
        let result = try await model.generateContent(prompt)
        
        return HybridAnswer(
            text: result.text ?? "No response generated.",
            sourceModel: .cloud,
            sourceTitles: titles,
            pageNumber: primaryPage,
            confidence: normalizedConfidence
        )
    }
}
