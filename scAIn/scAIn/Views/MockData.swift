// MockData.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Mock dataset for Phase 1 shell screens

import Foundation

public struct MockNotebook: Identifiable, Sendable {
    public let id: UUID = UUID()
    public let name: String
    public let emoji: String
    public let documentCount: Int
    public let lastModified: String
}

public struct MockDocument: Identifiable, Sendable {
    public let id: UUID = UUID()
    public let title: String
    public let pageCount: Int
    public let chunkCount: Int
    public let dateAdded: String
}

public struct MockChunkItem: Identifiable, Sendable {
    public let id: UUID = UUID()
    public let title: String
    public let content: String
    public let pageNumber: Int
    public let keywords: [String]
}

public struct MockMessage: Identifiable, Sendable {
    public let id: UUID = UUID()
    public let isUser: Bool
    public let text: String
    public let sourceModel: ModelSource
    public let sourceTitles: [String]
    public let pageNumber: Int
}

public enum MockData {
    @MainActor public static let notebooks: [MockNotebook] = [
        MockNotebook(name: "Physics 101: Mechanics", emoji: "⚡️", documentCount: 4, lastModified: "Today"),
        MockNotebook(name: "Organic Chemistry", emoji: "🧪", documentCount: 2, lastModified: "Yesterday"),
        MockNotebook(name: "Discrete Mathematics", emoji: "📐", documentCount: 6, lastModified: "Nov 21"),
        MockNotebook(name: "Computer Architecture", emoji: "💻", documentCount: 3, lastModified: "Nov 19")
    ]
    
    @MainActor public static let documents: [MockDocument] = [
        MockDocument(title: "Chapter 3 - Newton's Laws & Dynamics.pdf", pageCount: 12, chunkCount: 38, dateAdded: "2h ago"),
        MockDocument(title: "Lecture Notes - Energy & Momentum.pdf", pageCount: 5, chunkCount: 16, dateAdded: "Nov 22"),
        MockDocument(title: "Lab Handout - Friction Coefficient.pdf", pageCount: 3, chunkCount: 8, dateAdded: "Nov 20")
    ]
    
    @MainActor public static let chunks: [MockChunkItem] = [
        MockChunkItem(
            title: "Newton's Second Law Formula",
            content: "The acceleration of an object as produced by a net force is directly proportional to the magnitude of the net force (F=ma). Force is in Newtons, mass in kg, and acceleration in m/s².",
            pageNumber: 3,
            keywords: ["Newton", "Force", "Mass", "Acceleration"]
        ),
        MockChunkItem(
            title: "Static vs Kinetic Friction",
            content: "Static friction resists the initiation of motion and has a maximum value equal to μ_s * N. Kinetic friction opposes active motion and is generally lower than static friction: f_k = μ_k * N.",
            pageNumber: 7,
            keywords: ["Friction", "Normal Force", "Static", "Kinetic"]
        ),
        MockChunkItem(
            title: "Conservation of Mechanical Energy",
            content: "In an isolated system subject only to conservative forces, total mechanical energy (E = KE + PE) remains constant across all points in time.",
            pageNumber: 11,
            keywords: ["Energy", "Conservation", "Kinetic", "Potential"]
        )
    ]
    
    @MainActor public static let conversation: [MockMessage] = [
        MockMessage(
            isUser: true,
            text: "What's the relationship between static and kinetic friction according to my notes?",
            sourceModel: .none,
            sourceTitles: [],
            pageNumber: 0
        ),
        MockMessage(
            isUser: false,
            text: "According to your notes on page 7, static friction prevents motion from starting and has a threshold of μ_s·N. Once an object is in motion, kinetic friction (f_k = μ_k·N) opposes it, which is typically smaller than the static friction coefficient.",
            sourceModel: .onDevice,
            sourceTitles: ["Static vs Kinetic Friction"],
            pageNumber: 7
        ),
        MockMessage(
            isUser: true,
            text: "Can you derive the work-energy theorem for variable forces in 3D?",
            sourceModel: .none,
            sourceTitles: [],
            pageNumber: 0
        ),
        MockMessage(
            isUser: false,
            text: "For a variable force F(r), work along path C is W = ∫ F · dr. Offloading this detailed multi-variable line integral derivation: by Newton's 2nd Law, F = m(dv/dt). Thus W = m ∫ (dv/dt · v dt) = m ∫ v · dv = 1/2 m(v_f² - v_i²) = ΔKE. This holds in 3D using vector components.",
            sourceModel: .cloud,
            sourceTitles: ["Conservation of Mechanical Energy"],
            pageNumber: 11
        )
    ]
}
