// Theme.swift
// scAIn
//
// SPDX-License-Identifier: Apache-2.0
// Design tokens: Color palette, typography, spacing, and styling

import SwiftUI

public enum Theme {
    public enum Colors {
        public static let primary = Color("AccentColor")
        public static let background = Color(uiColor: .systemBackground)
        public static let secondaryBackground = Color(uiColor: .secondarySystemBackground)
        public static let tertiaryBackground = Color(uiColor: .tertiarySystemBackground)
        
        // Semantic model badges
        public static let onDeviceBadge = Color.blue
        public static let cloudBadge = Color.purple
        public static let neutralBadge = Color.secondary
        
        // Accents
        public static let success = Color.green
        public static let warning = Color.orange
        public static let error = Color.red
    }
    
    public enum Spacing {
        public static let xs: CGFloat = 4
        public static let sm: CGFloat = 8
        public static let md: CGFloat = 16
        public static let lg: CGFloat = 24
        public static let xl: CGFloat = 32
    }
    
    public enum CornerRadius {
        public static let sm: CGFloat = 8
        public static let md: CGFloat = 12
        public static let lg: CGFloat = 16
        public static let pill: CGFloat = 999
    }
}
