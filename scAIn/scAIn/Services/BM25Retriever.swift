// BM25Retriever.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Pure Swift implementation of BM25 Keyword Search for on-device chunk ranking

import Foundation

public struct ScoredChunk: Identifiable, Sendable {
    public var id: UUID
    public let title: String
    public let content: String
    public let pageNumber: Int
    public let score: Double
    
    public init(id: UUID = UUID(), title: String, content: String, pageNumber: Int, score: Double) {
        self.id = id
        self.title = title
        self.content = content
        self.pageNumber = pageNumber
        self.score = score
    }
}

public struct ChunkSearchItem: Sendable {
    public let id: UUID
    public let title: String
    public let content: String
    public let pageNumber: Int
    public let keywords: [String]
    
    public init(id: UUID, title: String, content: String, pageNumber: Int, keywords: [String]) {
        self.id = id
        self.title = title
        self.content = content
        self.pageNumber = pageNumber
        self.keywords = keywords
    }
}

public final class BM25Retriever: Sendable {
    private let k1: Double = 1.2
    private let b: Double = 0.75
    
    public init() {}
    
    private func tokenize(_ text: String) -> [String] {
        text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 2 }
    }
    
    public func retrieve(query: String, from items: [ChunkSearchItem], topK: Int = 3) -> [ScoredChunk] {
        guard !items.isEmpty else { return [] }
        let queryTokens = tokenize(query)
        guard !queryTokens.isEmpty else { return [] }
        
        let tokenizedDocs = items.map { item -> [String] in
            let combined = item.title + " " + item.content + " " + item.keywords.joined(separator: " ")
            return tokenize(combined)
        }
        
        let totalDocs = Double(items.count)
        let totalDocLen = Double(tokenizedDocs.map(\.count).reduce(0, +))
        let avgDocLen = max(1.0, totalDocLen / totalDocs)
        
        // Compute Document Frequencies (DF)
        var df: [String: Double] = [:]
        for q in queryTokens {
            var count = 0
            for doc in tokenizedDocs {
                if doc.contains(q) { count += 1 }
            }
            df[q] = Double(count)
        }
        
        // Calculate BM25 scores
        var scored: [ScoredChunk] = []
        for (i, doc) in tokenizedDocs.enumerated() {
            let docLen = Double(doc.count)
            var score: Double = 0.0
            
            // Term frequencies in doc
            var tf: [String: Double] = [:]
            for token in doc {
                tf[token, default: 0] += 1
            }
            
            for q in queryTokens {
                guard let qdf = df[q], qdf > 0 else { continue }
                let idf = log((totalDocs - qdf + 0.5) / (qdf + 0.5) + 1.0)
                let termFreq = tf[q, default: 0]
                let numerator = termFreq * (k1 + 1.0)
                let denominator = termFreq + k1 * (1.0 - b + b * (docLen / avgDocLen))
                score += idf * (numerator / denominator)
            }
            
            if score > 0 {
                let item = items[i]
                scored.append(ScoredChunk(id: item.id, title: item.title, content: item.content, pageNumber: item.pageNumber, score: score))
            }
        }
        
        return scored.sorted { $0.score > $1.score }.prefix(topK).map { $0 }
    }
}
