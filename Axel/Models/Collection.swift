//
//  Collection.swift
//  Vyaxis
//
//  Collection model for organizing gallery assets into folders
//

import Foundation
import SwiftUI

struct Collection: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var color: String
    var createdAt: Date
    var assetCount: Int
    
    init(
        id: String = UUID().uuidString,
        name: String,
        color: String = "6366f1",
        createdAt: Date = Date(),
        assetCount: Int = 0
    ) {
        self.id = id
        self.name = name
        self.color = color
        self.createdAt = createdAt
        self.assetCount = assetCount
    }
    
    var swiftUIColor: Color {
        Color(hex: color)
    }
}

// MARK: - Default Colors

extension Collection {
    static let defaultColors: [String] = [
        "6366f1", // Indigo
        "8b5cf6", // Purple
        "ec4899", // Pink
        "ef4444", // Red
        "f97316", // Orange
        "eab308", // Yellow
        "22c55e", // Green
        "14b8a6", // Teal
        "3b82f6", // Blue
        "6b7280"  // Gray
    ]
}
