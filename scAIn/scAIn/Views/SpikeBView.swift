// SpikeBView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Phase 0 — Spike B: Send one PDF page to cloud Gemini and get structured chunk JSON
// Uses Firebase AI Logic (cloud Gemini) for extraction

import SwiftUI
import FirebaseAILogic
import UniformTypeIdentifiers

/// A chunk extracted from a PDF page
struct ExtractedChunk: Codable, Identifiable {
    var id: String { "\(pageNumber)-\(chunkIndex)" }
    let title: String
    let content: String
    let pageNumber: Int
    let chunkIndex: Int
    let keywords: [String]
}

struct ExtractionResult: Codable {
    let chunks: [ExtractedChunk]
    let pageTitle: String
    let summary: String
}

@available(iOS 26.0, *)
struct SpikeBView: View {
    @State private var selectedPDFData: Data?
    @State private var selectedFileName: String = ""
    @State private var extractedChunks: [ExtractedChunk] = []
    @State private var rawJSON: String = ""
    @State private var isExtracting = false
    @State private var errorMessage: String?
    @State private var showFilePicker = false
    
    var body: some View {
        NavigationStack {
            List {
                Section("PDF Source") {
                    if let pdfData = selectedPDFData {
                        HStack {
                            Image(systemName: "doc.fill")
                                .foregroundStyle(.blue)
                            Text(selectedFileName)
                            Spacer()
                            Text("\(pdfData.count / 1024) KB")
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                        
                        Button("Change PDF", role: .destructive) {
                            selectedPDFData = nil
                            selectedFileName = ""
                            extractedChunks = []
                            rawJSON = ""
                        }
                    } else {
                        Button {
                            showFilePicker = true
                        } label: {
                            Label("Select PDF", systemImage: "doc.badge.plus")
                        }
                    }
                }
                
                if isExtracting {
                    Section {
                        HStack {
                            ProgressView()
                            Text("Extracting chunks via cloud Gemini…")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                
                if let error = errorMessage {
                    Section("Error") {
                        Text(error)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }
                
                if !extractedChunks.isEmpty {
                    Section("Extracted Chunks (\(extractedChunks.count))") {
                        ForEach(extractedChunks) { chunk in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(chunk.title)
                                    .font(.headline)
                                Text(chunk.content)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(3)
                                HStack {
                                    Text("Page \(chunk.pageNumber)")
                                        .font(.caption2)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(.blue.opacity(0.1))
                                        .clipShape(Capsule())
                                    ForEach(chunk.keywords.prefix(3), id: \.self) { kw in
                                        Text(kw)
                                            .font(.caption2)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(.purple.opacity(0.1))
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                    
                    Section("Raw JSON") {
                        Text(rawJSON)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }
            }
            .navigationTitle("Spike B: Cloud Extract")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(isExtracting ? "Extracting…" : "Extract") {
                        Task { await extractChunks() }
                    }
                    .disabled(isExtracting || selectedPDFData == nil)
                }
            }
            .fileImporter(
                isPresented: $showFilePicker,
                allowedContentTypes: [UTType.pdf],
                allowsMultipleSelection: false
            ) { result in
                handleFileImport(result)
            }
        }
    }
    
    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            guard url.startAccessingSecurityScopedResource() else {
                errorMessage = "Cannot access file"
                return
            }
            defer { url.stopAccessingSecurityScopedResource() }
            
            do {
                selectedPDFData = try Data(contentsOf: url)
                selectedFileName = url.lastPathComponent
                errorMessage = nil
            } catch {
                errorMessage = "Failed to read file: \(error.localizedDescription)"
            }
            
        case .failure(let error):
            errorMessage = "File picker error: \(error.localizedDescription)"
        }
    }
    
    private func extractChunks() async {
        guard let pdfData = selectedPDFData else { return }
        
        isExtracting = true
        errorMessage = nil
        extractedChunks = []
        rawJSON = ""
        
        do {
            // Use Firebase AI Logic cloud model for extraction
            let ai = FirebaseAI.firebaseAI(backend: .googleAI())
            let model = ai.generativeModel(modelName: "gemini-3.8-flash")
            
            let extractionPrompt = """
            You are a study material processor. Analyze this PDF page and extract structured chunks for a student's study app.
            
            For each distinct concept, definition, formula, or key point on this page, create a chunk with:
            - title: A short descriptive title for the chunk
            - content: The full text content of that chunk
            - pageNumber: 1 (this is page 1)
            - chunkIndex: Sequential index starting from 0
            - keywords: 3-5 searchable keywords for this chunk
            
            Return your response as valid JSON matching this exact structure:
            {
              "pageTitle": "Title of the page/section",
              "summary": "Brief 1-sentence summary of the page content",
              "chunks": [
                {
                  "title": "...",
                  "content": "...",
                  "pageNumber": 1,
                  "chunkIndex": 0,
                  "keywords": ["...", "..."]
                }
              ]
            }
            
            Return ONLY the JSON, no markdown code fences or other text.
            """
            
            // Send PDF as inline data
            let result = try await model.generateContent(
                InlineDataPart(data: pdfData, mimeType: "application/pdf"),
                TextPart(extractionPrompt)
            )
            
            if let text = result.text {
                rawJSON = text
                
                // Parse the JSON — strip code fences if present
                let cleaned = text
                    .replacingOccurrences(of: "```json", with: "")
                    .replacingOccurrences(of: "```", with: "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                
                if let data = cleaned.data(using: .utf8) {
                    let decoded = try JSONDecoder().decode(ExtractionResult.self, from: data)
                    extractedChunks = decoded.chunks
                }
            }
        } catch {
            errorMessage = "Extraction error: \(error.localizedDescription)"
        }
        
        isExtracting = false
    }
}

#Preview {
    if #available(iOS 26.0, *) {
        SpikeBView()
    }
}
