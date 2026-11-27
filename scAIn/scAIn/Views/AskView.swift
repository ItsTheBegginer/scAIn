// AskView.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Ask Screen: Student question & answer view showing offline/online stream and source chips

import SwiftUI
import SwiftData
import FirebaseAILogic

public struct AskView: View {
    public var notebook: Notebook?
    @State private var messages: [MockMessage] = MockData.conversation
    @State private var inputPrompt: String = ""
    @State private var isOfflineMode: Bool = true
    @State private var selectedSourceChunk: String? = nil
    @State private var isThinking = false
    
    public init(notebook: Notebook? = nil) {
        self.notebook = notebook
    }
    
    public init(notebookTitle: String) {
        self.notebook = nil
    }
    
    public var body: some View {
        VStack(spacing: 0) {
            // Mode Header Banner
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(isOfflineMode ? Color.green : Color.purple)
                        .frame(width: 8, height: 8)
                    Text(isOfflineMode ? "Offline (Apple Foundation Model)" : "Cloud Fallback (Gemini Flash)")
                        .font(.caption.weight(.medium))
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { !isOfflineMode },
                    set: { isOfflineMode = !$0; Haptics.selection() }
                ))
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: .purple))
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .background(Color(uiColor: .tertiarySystemBackground))
            
            Divider()
            
            // Conversation Scroll
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: Theme.Spacing.md) {
                        ForEach(messages) { msg in
                            chatBubble(msg)
                        }
                        if isThinking {
                            HStack {
                                ProgressView()
                                    .padding(.horizontal, 8)
                                Text("Grounding in local notes…")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .padding(Theme.Spacing.md)
                }
            }
            
            Divider()
            
            // Input Area
            HStack(spacing: Theme.Spacing.sm) {
                TextField("Ask a doubt grounded in your notes…", text: $inputPrompt, axis: .vertical)
                    .textFieldStyle(.plain)
                    .padding(10)
                    .background(Color(uiColor: .secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .lineLimit(1...4)
                
                Button {
                    submitQuestion()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(inputPrompt.isEmpty ? Color.secondary : Theme.Colors.primary)
                }
                .disabled(inputPrompt.isEmpty || isThinking)
            }
            .padding(Theme.Spacing.md)
        }
        .navigationTitle(notebook?.title ?? "Ask scAIn")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedSourceChunk) { chunkTitle in
            ChunkInspectSheet(title: chunkTitle)
        }
    }
    
    private func chatBubble(_ msg: MockMessage) -> some View {
        HStack {
            if msg.isUser { Spacer() }
            
            VStack(alignment: msg.isUser ? .trailing : .leading, spacing: 6) {
                if !msg.isUser {
                    HStack {
                        ModelBadge(source: msg.sourceModel)
                        Spacer()
                    }
                }
                
                Text(msg.text)
                    .font(.body)
                    .padding(12)
                    .background(msg.isUser ? Theme.Colors.primary : Color(uiColor: .secondarySystemBackground))
                    .foregroundStyle(msg.isUser ? Color.white : Color.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                
                if !msg.isUser && !msg.sourceTitles.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(msg.sourceTitles, id: \.self) { title in
                            SourceChip(title: title, page: msg.pageNumber) {
                                selectedSourceChunk = title
                            }
                        }
                    }
                    .padding(.top, 2)
                }
            }
            .frame(maxWidth: 320, alignment: msg.isUser ? .trailing : .leading)
            
            if !msg.isUser { Spacer() }
        }
    }
    
    private func submitQuestion() {
        guard !inputPrompt.isEmpty else { return }
        Haptics.impact(.light)
        let userQuestion = inputPrompt
        messages.append(MockMessage(isUser: true, text: userQuestion, sourceModel: .none, sourceTitles: [], pageNumber: 0))
        inputPrompt = ""
        isThinking = true
        
        let allChunks = notebook?.documents.flatMap(\.chunks) ?? []
        let searchItems = allChunks.map { ChunkSearchItem(id: $0.id, title: $0.title, content: $0.content, pageNumber: $0.pageNumber, keywords: $0.keywords) }
        
        Task {
            do {
                let answer: HybridAnswer
                if searchItems.isEmpty {
                    // Fall back to sample chunks if notebook is empty
                    let fallbackItems = MockData.chunks.map { ChunkSearchItem(id: $0.id, title: $0.title, content: $0.content, pageNumber: $0.pageNumber, keywords: $0.keywords) }
                    answer = try await HybridRouter.shared.answer(query: userQuestion, chunks: fallbackItems, forceCloud: !isOfflineMode)
                } else {
                    answer = try await HybridRouter.shared.answer(query: userQuestion, chunks: searchItems, forceCloud: !isOfflineMode)
                }
                
                await MainActor.run {
                    self.isThinking = false
                    self.messages.append(MockMessage(
                        isUser: false,
                        text: answer.text,
                        sourceModel: answer.sourceModel,
                        sourceTitles: answer.sourceTitles,
                        pageNumber: answer.pageNumber
                    ))
                    Haptics.success()
                }
            } catch {
                await MainActor.run {
                    self.isThinking = false
                    
                    var detailedError = error.localizedDescription
                    if let genError = error as? GenerateContentError {
                        switch genError {
                        case .internalError(let underlying):
                            detailedError = "\(underlying.localizedDescription)"
                            let ns = underlying as NSError
                            if let reason = ns.localizedFailureReason {
                                detailedError += " (\(reason))"
                            }
                        case .promptBlocked(let resp):
                            detailedError = "Prompt blocked by safety filter: \(resp.promptFeedback?.blockReason?.rawValue ?? "Unknown")"
                        case .promptImageContentError(let underlying):
                            detailedError = "Image format error: \(underlying.localizedDescription)"
                        case .responseStoppedEarly(let reason, _):
                            detailedError = "Generation stopped early: \(reason.rawValue)"
                        }
                    }
                    
                    self.messages.append(MockMessage(
                        isUser: false,
                        text: "Error: \(detailedError)",
                        sourceModel: .none,
                        sourceTitles: [],
                        pageNumber: 0
                    ))
                    Haptics.warning()
                }
            }
        }
    }
}

// Helper sheet for inspecting source chunk
extension String: @retroactive Identifiable {
    public var id: String { self }
}

struct ChunkInspectSheet: View {
    let title: String
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                HStack {
                    Label("Grounded Source", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                        .font(.headline)
                    Spacer()
                    Text("p. 3")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Text(title)
                    .font(.title3.weight(.bold))
                
                Text("Newton's second law states that the acceleration of an object is directly proportional to net force and inversely proportional to its mass: F = ma. Measurements: force in Newtons (N), mass in kg, acceleration in m/s².")
                    .font(.body)
                    .foregroundStyle(.secondary)
                
                Spacer()
            }
            .padding(Theme.Spacing.lg)
            .navigationTitle("Source Chunk")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
