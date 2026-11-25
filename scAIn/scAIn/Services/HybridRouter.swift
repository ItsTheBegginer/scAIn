// HybridRouter.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Routing engine: executes through Firebase AI Logic's HybridModel & GenerativeModelSession
// with SystemLanguageModel.default as primary and Gemini as secondary fallback

import Foundation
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
    
    /// Executes hybrid retrieval-augmented generation (RAG) using Firebase AI Logic
    public func answer(query: String, chunks: [ChunkSearchItem], threshold: Double = 0.5, forceCloud: Bool = false) async throws -> HybridAnswer {
        let scored = retriever.retrieve(query: query, from: chunks, topK: RemoteConfigManager.shared.maxChunkCount)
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
        
        let ai = FirebaseAI.firebaseAI(backend: .googleAI())
        let cloudModelName = RemoteConfigManager.shared.cloudModelName
        let cloudModel = ai.geminiModel(name: cloudModelName)
        let systemModel = FirebaseAI.SystemLanguageModel.default
        
        // App-level routing rules on top of HybridModel
        let onDeviceAvailable = systemModel.isAvailable
        let requiresCloud = forceCloud || !onDeviceAvailable || isComplexReasoningQuery(query) || (normalizedConfidence < threshold)
        
        if requiresCloud {
            // Direct Cloud routing via Firebase AI Logic GenerativeModelSession
            let cloudSession = ai.generativeModelSession(model: cloudModel)
            let response = try await cloudSession.respond(to: prompt)
            return HybridAnswer(
                text: response.content,
                sourceModel: .cloud,
                sourceTitles: titles,
                pageNumber: primaryPage,
                confidence: normalizedConfidence
            )
        } else {
            // On-device primary with automatic cloud fallback using Firebase AI Logic HybridModel
            let hybridModel = HybridModel(primary: systemModel, secondary: cloudModel)
            let session = ai.generativeModelSession(model: hybridModel)
            
            let response = try await session.respond(to: prompt)
            let isSystemResponse = (response.rawResponse.modelVersion == systemModel._modelName)
            
            return HybridAnswer(
                text: response.content,
                sourceModel: isSystemResponse ? .onDevice : .cloud,
                sourceTitles: titles,
                pageNumber: primaryPage,
                confidence: normalizedConfidence
            )
        }
    }
}
