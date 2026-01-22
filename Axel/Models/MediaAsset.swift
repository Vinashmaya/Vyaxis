//
//  MediaAsset.swift
//  Vyaxis
//
//  Data model for media gallery assets
//

import Foundation

struct MediaAsset: Identifiable, Codable {
    let id: String
    let type: String  // image, video, audio, document
    let filename: String
    let url: String
    let model: String?
    let prompt: String?
    let createdAt: Date
    let size: Int?
    let mimeType: String?
    let source: String?  // "generated" or "uploaded"
    let tags: [String]?
    let collectionIds: [String]?  // Collections this asset belongs to
    let thumbnails: [String: String]? // { "small": "url", "medium": "url" }
    
    /// Computed property for asset type enum
    var assetType: AssetType {
        switch type.lowercased() {
        case "image": return .image
        case "video": return .video
        case "audio": return .audio
        case "document": return .document
        default: return .document
        }
    }
    
    /// SF Symbol for the asset type
    var typeIcon: String {
        switch assetType {
        case .image: return "photo"
        case .video: return "video"
        case .audio: return "waveform"
        case .document: return "doc"
        }
    }
    
    enum AssetType: String, CaseIterable {
        case image = "image"
        case video = "video"
        case audio = "audio"
        case document = "document"
        
        var displayName: String {
            switch self {
            case .image: return "Images"
            case .video: return "Videos"
            case .audio: return "Audio"
            case .document: return "Documents"
            }
        }
        
        var icon: String {
            switch self {
            case .image: return "photo"
            case .video: return "video"
            case .audio: return "waveform"
            case .document: return "doc"
            }
        }
    }
}
