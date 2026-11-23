// NotebookDetailView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Notebook Screen: Lists documents within a notebook, chunk statistics, and scan actions with SwiftData

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

public struct NotebookDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable public var notebook: Notebook
    
    @State private var showingScanner = false
    @State private var showingFilePicker = false
    @State private var isExtracting = false
    @State private var extractedResultToReview: (docTitle: String, chunks: [ExtractedChunkPayload], rawData: Data?)?
    
    public init(notebook: Notebook) {
        self.notebook = notebook
    }
    
    public var body: some View {
        List {
            Section {
                HStack(spacing: Theme.Spacing.md) {
                    Text(notebook.emoji)
                        .font(.system(size: 44))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(notebook.title)
                            .font(.title3.weight(.bold))
                        Text("\(notebook.documents.count) scanned materials • Offline ready")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, Theme.Spacing.xs)
            }
            
            Section("Actions") {
                Button {
                    Haptics.selection()
                    showingScanner = true
                } label: {
                    Label("Scan Notes with Camera", systemImage: "camera.viewfinder")
                }
                
                Button {
                    Haptics.selection()
                    showingFilePicker = true
                } label: {
                    Label("Import PDF Document", systemImage: "doc.badge.plus")
                }
            }
            
            if !notebook.documents.isEmpty {
                Section("Documents") {
                    ForEach(notebook.documents) { doc in
                        NavigationLink(destination: DocumentDetailView(document: doc)) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(doc.title)
                                    .font(.body.weight(.medium))
                                HStack(spacing: Theme.Spacing.sm) {
                                    Label("\(doc.pageCount) pages", systemImage: "doc")
                                    Text("•")
                                    Label("\(doc.chunks.count) chunks", systemImage: "square.grid.2x2")
                                    Text("•")
                                    Text(doc.createdAt.formatted(date: .abbreviated, time: .omitted))
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            modelContext.delete(notebook.documents[index])
                        }
                    }
                }
            }
            
            Section {
                NavigationLink(destination: AskView(notebook: notebook)) {
                    Label("Ask Questions from this Notebook", systemImage: "sparkles")
                        .font(.headline)
                        .foregroundStyle(Theme.Colors.primary)
                }
            }
        }
        .navigationTitle(notebook.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingScanner) {
            DocumentScannerView { result in
                handleScanResult(result)
            }
        }
        .fileImporter(isPresented: $showingFilePicker, allowedContentTypes: [.pdf]) { result in
            handleFileImport(result)
        }
        .sheet(isPresented: Binding(
            get: { extractedResultToReview != nil },
            set: { if !$0 { extractedResultToReview = nil } }
        )) {
            if let payload = extractedResultToReview {
                ChunkReviewView(
                    notebook: notebook,
                    documentTitle: payload.docTitle,
                    extractedChunks: payload.chunks,
                    rawData: payload.rawData
                )
            }
        }
        .overlay {
            if isExtracting {
                ZStack {
                    Color.black.opacity(0.3).ignoresSafeArea()
                    VStack(spacing: 12) {
                        ProgressView().tint(.white)
                        Text("Extracting with Cloud Gemini…")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white)
                    }
                    .padding(20)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }
    
    private func handleScanResult(_ result: Result<[UIImage], Error>) {
        switch result {
        case .success(let images):
            guard let pdfData = IngestionService.shared.createPDF(from: images) else { return }
            isExtracting = true
            Task {
                do {
                    let extracted = try await IngestionService.shared.extractStructuredChunks(pagePDFData: pdfData, pageNumber: 1)
                    await MainActor.run {
                        self.isExtracting = false
                        self.extractedResultToReview = ("Scanned Notes - \(Date().formatted(date: .numeric, time: .shortened))", extracted.chunks, pdfData)
                        Haptics.success()
                    }
                } catch {
                    await MainActor.run {
                        self.isExtracting = false
                        Haptics.warning()
                    }
                }
            }
        case .failure:
            Haptics.warning()
        }
    }
    
    private func handleFileImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            guard url.startAccessingSecurityScopedResource() else { return }
            defer { url.stopAccessingSecurityScopedResource() }
            guard let data = try? Data(contentsOf: url) else { return }
            
            isExtracting = true
            let fileName = url.lastPathComponent
            Task {
                do {
                    let pages = IngestionService.shared.splitPDFPages(pdfData: data)
                    let firstPageData = pages.first ?? data
                    let extracted = try await IngestionService.shared.extractStructuredChunks(pagePDFData: firstPageData, pageNumber: 1)
                    await MainActor.run {
                        self.isExtracting = false
                        self.extractedResultToReview = (fileName, extracted.chunks, data)
                        Haptics.success()
                    }
                } catch {
                    await MainActor.run {
                        self.isExtracting = false
                        Haptics.warning()
                    }
                }
            }
        case .failure:
            Haptics.warning()
        }
    }
}
