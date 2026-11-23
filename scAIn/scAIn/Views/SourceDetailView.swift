// SourceDetailView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Source Screen: Inspect document chunks, keywords, and extraction metadata

import SwiftUI

public struct SourceDetailView: View {
    public let document: MockDocument
    @State private var chunks = MockData.chunks
    
    public init(document: MockDocument) {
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
                        Text("\(document.chunkCount) Ingested Chunks")
                        Text("•")
                        Text("BM25 Indexed")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            
            Section("Indexed Chunks (\(chunks.count))") {
                ForEach(chunks) { chunk in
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
        .navigationTitle("Source Inspector")
        .navigationBarTitleDisplayMode(.inline)
    }
}
