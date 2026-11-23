// DocumentDetailView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Document Screen: Inspect document chunks and keywords backed by SwiftData

import SwiftUI
import SwiftData

public struct DocumentDetailView: View {
    public let document: Document
    
    public init(document: Document) {
        self.document = document
    }
    
    public var body: some View {
        List {
            Section("Document Summary") {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text(document.title)
                        .font(.headline)
                    HStack {
                        Text("\(document.pageCount) Pages")
                        Text("•")
                        Text("\(document.chunks.count) Ingested Chunks")
                        Text("•")
                        Text("BM25 Indexed")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            
            Section("Indexed Chunks (\(document.chunks.count))") {
                ForEach(document.chunks) { chunk in
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        HStack {
                            Text(chunk.title)
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("Page \(chunk.pageNumber)")
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.blue.opacity(0.12))
                                .foregroundStyle(.blue)
                                .clipShape(Capsule())
                        }
                        
                        Text(chunk.content)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(3)
                        
                        HStack(spacing: 4) {
                            ForEach(chunk.keywords, id: \.self) { kw in
                                Text("#\(kw)")
                                    .font(.caption2)
                                    .foregroundStyle(.purple)
                            }
                        }
                        .padding(.top, 2)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Document Inspector")
        .navigationBarTitleDisplayMode(.inline)
    }
}
