// Components.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Reusable UI components: Cards, Badges, Chips, and Content Blocks

import SwiftUI

// MARK: - Model Badge Component
public struct ModelBadge: View {
    public let source: ModelSource
    public var showIcon: Bool = true
    
    public init(source: ModelSource, showIcon: Bool = true) {
        self.source = source
        self.showIcon = showIcon
    }
    
    public var body: some View {
        HStack(spacing: 4) {
            if showIcon {
                Image(systemName: source == .onDevice ? "iphone" : (source == .cloud ? "cloud.fill" : "circle.dashed"))
                    .font(.caption2)
            }
            Text(source.rawValue)
                .font(.caption2.weight(.bold))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.15))
        .foregroundStyle(color)
        .clipShape(Capsule())
    }
    
    private var color: Color {
        switch source {
        case .onDevice: return Theme.Colors.onDeviceBadge
        case .cloud: return Theme.Colors.cloudBadge
        case .none: return Theme.Colors.neutralBadge
        }
    }
}

// MARK: - Source Chip
public struct SourceChip: View {
    public let title: String
    public let page: Int
    public var onSelect: (() -> Void)? = nil
    
    public init(title: String, page: Int, onSelect: (() -> Void)? = nil) {
        self.title = title
        self.page = page
        self.onSelect = onSelect
    }
    
    public var body: some View {
        Button {
            onSelect?()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "doc.text.fill")
                    .font(.caption2)
                    .foregroundStyle(.blue)
                Text(title)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                Text("p.\(page)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color(uiColor: .tertiarySystemFill))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Content Block Card
public struct ContentCard<Content: View>: View {
    public let content: Content
    
    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            content
        }
        .padding(Theme.Spacing.md)
        .background(Color(uiColor: .secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: Theme.CornerRadius.md))
    }
}
