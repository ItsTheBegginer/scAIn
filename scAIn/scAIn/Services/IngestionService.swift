// IngestionService.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// PDF splitting and Gemini structured chunk extraction

import Foundation
import PDFKit
import UIKit
import FirebaseAILogic

public struct ExtractedChunkPayload: Codable, Sendable {
    public var title: String
    public var content: String
    public var pageNumber: Int
    public var chunkIndex: Int
    public var keywords: [String]
    
    public init(title: String, content: String, pageNumber: Int, chunkIndex: Int, keywords: [String]) {
        self.title = title
        self.content = content
        self.pageNumber = pageNumber
        self.chunkIndex = chunkIndex
        self.keywords = keywords
    }
}

public struct ExtractedPageResult: Codable, Sendable {
    public let pageTitle: String
    public let summary: String
    public let chunks: [ExtractedChunkPayload]
}

public final class IngestionService: Sendable {
    public static let shared = IngestionService()
    
    public init() {}
    
    /// Splits a multi-page PDF into separate single-page PDF Data items
    public func splitPDFPages(pdfData: Data) -> [Data] {
        guard let doc = PDFDocument(data: pdfData) else { return [] }
        var pages: [Data] = []
        for i in 0..<doc.pageCount {
            if let page = doc.page(at: i) {
                let singleDoc = PDFDocument()
                singleDoc.insert(page, at: 0)
                if let data = singleDoc.dataRepresentation() {
                    pages.append(data)
                }
            }
        }
        return pages
    }
    
    /// Converts an array of scanned UIImages to a combined PDF data
    public func createPDF(from images: [UIImage]) -> Data? {
        let pdfData = NSMutableData()
        UIGraphicsBeginPDFContextToData(pdfData, .zero, nil)
        for image in images {
            UIGraphicsBeginPDFPageWithInfo(CGRect(origin: .zero, size: image.size), nil)
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
        UIGraphicsEndPDFContext()
        return pdfData as Data
    }
    
    /// Calls Firebase AI Logic Cloud Gemini to extract structured chunks from a single page PDF
    public func extractStructuredChunks(pagePDFData: Data, pageNumber: Int) async throws -> ExtractedPageResult {
        let ai = FirebaseAI.firebaseAI(backend: .googleAI())
        let modelName = RemoteConfigManager.shared.cloudModelName
        let model = ai.generativeModel(modelName: modelName)
        
        let prompt = """
        You are a study material processor. Analyze this study page and extract discrete, structured chunks.
        For each distinct concept, definition, theorem, formula, or key section on this page, create a chunk:
        - title: Short descriptive title
        - content: Full grounded text of the concept
        - pageNumber: \(pageNumber)
        - chunkIndex: Sequential integer starting at 0
        - keywords: 3 to 5 searchable keywords
        
        Respond with pure JSON conforming exactly to this structure:
        {
          "pageTitle": "Section or Page Title",
          "summary": "1-sentence summary",
          "chunks": [
            {
              "title": "Title",
              "content": "Explanation and text",
              "pageNumber": \(pageNumber),
              "chunkIndex": 0,
              "keywords": ["tag1", "tag2"]
            }
          ]
        }
        """
        
        let result = try await model.generateContent(
            InlineDataPart(data: pagePDFData, mimeType: "application/pdf"),
            TextPart(prompt)
        )
        
        guard let text = result.text else {
            throw NSError(domain: "IngestionService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Empty AI response"])
        }
        
        let cleaned = text
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            
        guard let jsonData = cleaned.data(using: .utf8) else {
            throw NSError(domain: "IngestionService", code: -2, userInfo: [NSLocalizedDescriptionKey: "Invalid string encoding"])
        }
        
        return try JSONDecoder().decode(ExtractedPageResult.self, from: jsonData)
    }
}
