// Schema.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Phase 2: SwiftData persistent models

import Foundation
import SwiftData

@Model
public final class Notebook {
    public var id: UUID = UUID()
    public var title: String = ""
    public var emoji: String = "📚"
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()
    
    @Relationship(deleteRule: .cascade, inverse: \Document.notebook)
    public var documents: [Document] = []
    
    @Relationship(deleteRule: .cascade, inverse: \Conversation.notebook)
    public var conversations: [Conversation] = []
    
    public init(title: String, emoji: String = "📚") {
        self.id = UUID()
        self.title = title
        self.emoji = emoji
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

@Model
public final class Document {
    public var id: UUID = UUID()
    public var title: String = ""
    public var pageCount: Int = 1
    public var fileType: String = "pdf" // "pdf" or "scan"
    public var rawPDFData: Data?
    public var createdAt: Date = Date()
    
    public var notebook: Notebook?
    
    @Relationship(deleteRule: .cascade, inverse: \Chunk.document)
    public var chunks: [Chunk] = []
    
    public init(title: String, pageCount: Int = 1, fileType: String = "pdf", rawPDFData: Data? = nil, notebook: Notebook? = nil) {
        self.id = UUID()
        self.title = title
        self.pageCount = pageCount
        self.fileType = fileType
        self.rawPDFData = rawPDFData
        self.createdAt = Date()
        self.notebook = notebook
    }
}

@Model
public final class Chunk {
    public var id: UUID = UUID()
    public var title: String = ""
    public var content: String = ""
    public var pageNumber: Int = 1
    public var chunkIndex: Int = 0
    public var keywords: [String] = []
    public var createdAt: Date = Date()
    
    public var document: Document?
    
    public init(title: String, content: String, pageNumber: Int = 1, chunkIndex: Int = 0, keywords: [String] = [], document: Document? = nil) {
        self.id = UUID()
        self.title = title
        self.content = content
        self.pageNumber = pageNumber
        self.chunkIndex = chunkIndex
        self.keywords = keywords
        self.createdAt = Date()
        self.document = document
    }
}

@Model
public final class Conversation {
    public var id: UUID = UUID()
    public var title: String = "Study Session"
    public var createdAt: Date = Date()
    
    public var notebook: Notebook?
    
    @Relationship(deleteRule: .cascade, inverse: \Message.conversation)
    public var messages: [Message] = []
    
    public init(title: String = "Study Session", notebook: Notebook? = nil) {
        self.id = UUID()
        self.title = title
        self.createdAt = Date()
        self.notebook = notebook
    }
}

@Model
public final class Message {
    public var id: UUID = UUID()
    public var isUser: Bool = false
    public var text: String = ""
    public var sourceModelRaw: String = "On-Device"
    public var sourceTitles: [String] = []
    public var pageNumber: Int = 0
    public var createdAt: Date = Date()
    
    public var conversation: Conversation?
    
    public init(isUser: Bool, text: String, sourceModelRaw: String = "On-Device", sourceTitles: [String] = [], pageNumber: Int = 0, conversation: Conversation? = nil) {
        self.id = UUID()
        self.isUser = isUser
        self.text = text
        self.sourceModelRaw = sourceModelRaw
        self.sourceTitles = sourceTitles
        self.pageNumber = pageNumber
        self.createdAt = Date()
        self.conversation = conversation
    }
}
