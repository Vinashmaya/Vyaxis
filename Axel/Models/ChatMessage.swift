//
//  ChatMessage.swift
//  Axel
//
//  Chat message model for AI Playground
//

import Foundation
import FirebaseFirestore

/// Role of a chat message sender
enum MessageRole: String, Codable {
    case user
    case assistant
    case system
}

/// HMLR Memory tier configuration
struct MemoryTiers: Codable, Equatable {
    var st: Bool = true   // Short-term (current session)
    var lt: Bool = false  // Long-term (persistent)
    var rf: Bool = false  // Reflective (insights)
}

/// Metadata for media messages
struct MessageMetadata: Codable {
    var assetId: String?
    var type: String?  // "image", "video", "audio"
    var model: String?
    var imageBase64: String?  // Base64 encoded image data
    var videoUrl: String?     // URL for generated videos
    var audioBase64: String?  // Base64 encoded audio data
    var audioUrl: String?     // URL for generated audio
    var thumbnails: [String: String]? // Thumbnail URLs
}

/// A single chat message
struct ChatMessage: Identifiable, Codable {
    var id: String = UUID().uuidString
    let role: MessageRole
    let content: String
    let timestamp: Date
    var memoryTiers: MemoryTiers?
    var metadata: MessageMetadata?
    
    /// Create a user message
    static func user(_ content: String) -> ChatMessage {
        ChatMessage(
            role: .user,
            content: content,
            timestamp: Date()
        )
    }
    
    /// Create an assistant message
    static func assistant(_ content: String, tiers: MemoryTiers? = MemoryTiers()) -> ChatMessage {
        ChatMessage(
            role: .assistant,
            content: content,
            timestamp: Date(),
            memoryTiers: tiers
        )
    }
    
    /// Create a system message
    static func system(_ content: String) -> ChatMessage {
        ChatMessage(
            role: .system,
            content: content,
            timestamp: Date()
        )
    }
}

/// Configuration for AI generation
struct ChatConfig: Codable {
    var model: String = "gemini-2.5-flash"
    var temperature: Double = 0.7
    var maxOutputTokens: Int = 2048
    var systemInstruction: String?
    
    // Image-specific
    var aspectRatio: String?
    var numResults: Int?
    
    // Video-specific
    var resolution: String?
    var negativePrompt: String?
    var referenceImages: [String]? // Base64 strings for Walkaround
    
    // Audio-specific
    var voice: String?
    var audioInstructions: String?
}

/// Available AI models - Latest versions as of January 2026
enum AIModel: String, CaseIterable, Identifiable {
    // Text Models
    case gemini3Flash = "gemini-3-flash-preview"
    case gemini3Pro = "gemini-3-pro-preview"
    case gemini25Flash = "gemini-2.5-flash"
    
    // Media Models
    case imagen4 = "imagen-4.0-generate-001"
    case veo31 = "veo-3.1-generate-preview"
    case walkaround = "walkaround"
    case axelvision = "axelvision"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .gemini3Flash: return "Gemini 3 Flash"
        case .gemini3Pro: return "Gemini 3 Pro"
        case .gemini25Flash: return "Gemini 2.5 Flash"
        case .imagen4: return "Imagen 4"
        case .veo31: return "Veo 3.1"
        case .walkaround: return "Walkaround Video"
        case .axelvision: return "AxelVision"
        }
    }
    
    var icon: String {
        switch self {
        case .gemini3Flash, .gemini3Pro, .gemini25Flash: return "bubble.left.and.text.bubble.right"
        case .imagen4, .axelvision: return "photo"
        case .veo31, .walkaround: return "video"
        }
    }
    
    var isMediaModel: Bool {
        switch self {
        case .gemini3Flash, .gemini3Pro, .gemini25Flash: return false
        case .imagen4, .veo31, .walkaround, .axelvision: return true
        }
    }
    
    var description: String {
        switch self {
        case .gemini3Flash: return "Latest fast model"
        case .gemini3Pro: return "Latest advanced model"
        case .gemini25Flash: return "Stable fast responses"
        case .imagen4: return "Generate images"
        case .veo31: return "Generate videos"
        case .walkaround: return "Vehicle walkaround videos"
        case .axelvision: return "AI-powered infographics"
        }
    }
}
