// LibraryView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Library Screen: Lists student notebooks and provides scan/import triggers with SwiftData

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

public struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Notebook.updatedAt, order: .reverse) private var notebooks: [Notebook]
    
    @State private var showingNewNotebook = false
    @State private var newNotebookTitle = ""
    @State private var selectedNotebookForScan: Notebook?
    @State private var showingScanner = false
    @State private var showingFilePicker = false
    @State private var isExtracting = false
    @State private var extractedResultToReview: (docTitle: String, chunks: [ExtractedChunkPayload], rawData: Data?)?
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ScrollView {
                if notebooks.isEmpty {
                    emptyStateView
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 160, maximum: 200), spacing: Theme.Spacing.md)], spacing: Theme.Spacing.md) {
                        ForEach(notebooks) { notebook in
                            NavigationLink(destination: NotebookDetailView(notebook: notebook)) {
                                notebookCard(notebook)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) {
                                    modelContext.delete(notebook)
                                } label: {
                                    Label("Delete Notebook", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .padding(Theme.Spacing.md)
                }
            }
            .overlay {
                if isExtracting {
                    ZStack {
                        Color.black.opacity(0.3).ignoresSafeArea()
                        VStack(spacing: 12) {
                            ProgressView()
                                .tint(.white)
                            Text("Offloading Extraction to Cloud Gemini…")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.white)
                        }
                        .padding(20)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
            .navigationTitle("Library")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.selection()
                        showingNewNotebook = true
                    } label: {
                        Image(systemName: "folder.badge.plus")
                    }
                }
            }
            .alert("New Notebook", isPresented: $showingNewNotebook) {
                TextField("e.g. Physics 101, Biology", text: $newNotebookTitle)
                Button("Create") {
                    if !newNotebookTitle.isEmpty {
                        let notebook = Notebook(title: newNotebookTitle, emoji: ["⚡️", "🧪", "📐", "💻", "📚", "🧬"].randomElement() ?? "📚")
                        modelContext.insert(notebook)
                        newNotebookTitle = ""
                        Haptics.success()
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
            .sheet(item: $selectedNotebookForScan) { notebook in
                DocumentScannerView { result in
                    handleScanResult(result, for: notebook)
                }
            }
            .sheet(isPresented: Binding(
                get: { extractedResultToReview != nil },
                set: { if !$0 { extractedResultToReview = nil } }
            )) {
                if let payload = extractedResultToReview, let targetNotebook = notebooks.first {
                    ChunkReviewView(
                        notebook: targetNotebook,
                        documentTitle: payload.docTitle,
                        extractedChunks: payload.chunks,
                        rawData: payload.rawData
                    )
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "books.vertical")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            Text("No Notebooks Yet")
                .font(.title2.weight(.bold))
            Text("Create your first notebook to organize class notes, scanned textbook pages, and lecture slides.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            
            Button {
                showingNewNotebook = true
            } label: {
                Label("Create Notebook", systemImage: "plus")
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.Colors.primary)
            .padding(.top, 8)
        }
        .padding(.top, 80)
    }
    
    private func notebookCard(_ notebook: Notebook) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Text(notebook.emoji)
                    .font(.system(size: 36))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            
            Spacer(minLength: Theme.Spacing.xs)
            
            Text(notebook.title)
                .font(.headline)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            
            HStack {
                Text("\(notebook.documents.count) docs")
                Text("•")
                Text(notebook.updatedAt.formatted(date: .abbreviated, time: .omitted))
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .padding(Theme.Spacing.md)
        .frame(minHeight: 140)
        .background(Color(uiColor: .secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: Theme.CornerRadius.md))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.CornerRadius.md)
                .stroke(Color.primary.opacity(0.06), lineWidth: 1)
        )
    }
    
    private func handleScanResult(_ result: Result<[UIImage], Error>, for notebook: Notebook) {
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
}
