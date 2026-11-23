// ChunkReviewView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Review and edit extracted chunks before saving to SwiftData

import SwiftUI
import SwiftData

public struct ChunkReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    public let notebook: Notebook
    public let documentTitle: String
    @State public var extractedChunks: [ExtractedChunkPayload]
    public let rawData: Data?
    
    @State private var isSaving = false
    
    public init(notebook: Notebook, documentTitle: String, extractedChunks: [ExtractedChunkPayload], rawData: Data? = nil) {
        self.notebook = notebook
        self.documentTitle = documentTitle
        self._extractedChunks = State(initialValue: extractedChunks)
        self.rawData = rawData
    }
    
    public var body: some View {
        NavigationStack {
            List {
                Section("Summary") {
                    Text("\(extractedChunks.count) chunks extracted for '\(documentTitle)'")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Section("Extracted Chunks (Tap to Review)") {
                    ForEach($extractedChunks, id: \.title) { $chunk in
                        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                            TextField("Chunk Title", text: $chunk.title)
                                .font(.headline)
                            
                            TextEditor(text: $chunk.content)
                                .frame(minHeight: 80)
                                .font(.caption)
                                .padding(4)
                                .background(Color(uiColor: .tertiarySystemFill))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                            
                            HStack {
                                Text("Page \(chunk.pageNumber)")
                                    .font(.caption2)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.blue.opacity(0.1))
                                    .clipShape(Capsule())
                                
                                ForEach(chunk.keywords, id: \.self) { kw in
                                    Text("#\(kw)")
                                        .font(.caption2)
                                        .foregroundStyle(.purple)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Review Ingested Chunks")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save All") {
                        saveToSwiftData()
                    }
                    .font(.headline)
                    .disabled(isSaving || extractedChunks.isEmpty)
                }
            }
        }
    }
    
    private func saveToSwiftData() {
        isSaving = true
        let document = Document(
            title: documentTitle,
            pageCount: max(1, extractedChunks.map(\.pageNumber).max() ?? 1),
            fileType: "pdf",
            rawPDFData: rawData,
            notebook: notebook
        )
        modelContext.insert(document)
        
        for item in extractedChunks {
            let chunk = Chunk(
                title: item.title,
                content: item.content,
                pageNumber: item.pageNumber,
                chunkIndex: item.chunkIndex,
                keywords: item.keywords,
                document: document
            )
            modelContext.insert(chunk)
        }
        
        try? modelContext.save()
        isSaving = false
        dismiss()
    }
}
