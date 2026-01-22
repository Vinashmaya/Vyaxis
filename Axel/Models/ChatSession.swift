//
//  ChatSession.swift
//  Vyaxis
//
//  Data model for chat history sessions
//

import Foundation

struct ChatSession: Identifiable, Codable {
    let id: String
    let title: String
    let preview: String
    let model: String
    let createdAt: Date
    let updatedAt: Date
    let messageCount: Int
    let lastMessageMetadata: MessageMetadata?
    
    /// Generate a title from the first message
    static func generateTitle(from message: String) -> String {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count <= 40 {
            return trimmed
        }
        return String(trimmed.prefix(37)) + "..."
    }
    
    /// Formatted time display
    var timeAgo: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: updatedAt, relativeTo: Date())
    }
}
