//
//  GalleryAssetCard.swift
//  Vyaxis
//
//  Thumbnail card for gallery grid display
//

import SwiftUI

struct GalleryAssetCard: View {
    let asset: MediaAsset
    @State private var thumbnail: UIImage?
    
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Thumbnail background
            Group {
                if let image = thumbnail {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    placeholderView
                }
            }
            .frame(minWidth: 100, minHeight: 100, maxHeight: .infinity)
            .clipped()
            
            // Type indicator overlay
            HStack {
                Image(systemName: asset.typeIcon)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(.white)
                    .padding(4)
                    .background(
                        typeColor.opacity(0.9)
                    )
                    .cornerRadius(4)
                
                Spacer()
            }
            .padding(6)
        }
        .frame(minWidth: 100, minHeight: 100)
        .background(Color(.systemGray6))
        .cornerRadius(8)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
        .task {
            await loadThumbnail()
        }
    }
    
    private func loadThumbnail() async {
        var urlString: String?
        
        if let thumbs = asset.thumbnails {
            if asset.assetType == .video {
                 urlString = thumbs["poster_small"] ?? thumbs["poster_large"]
            } else {
                 urlString = thumbs["medium"] ?? thumbs["small"]
            }
        }
        
        if urlString == nil { urlString = asset.url }
        
        guard let validUrlStr = urlString, let url = URL(string: validUrlStr) else { return }
        
        // If we have a thumbnail URL (ending in .png or .jpg), treat it as an image even if asset is video
        // Because the backend generates images for video posters.
        let actualType: ThumbnailCacheService.MediaType = (urlString?.hasSuffix(".mp4") == true) ? .video : .image

        if let image = await ThumbnailCacheService.shared.getThumbnail(for: url, type: actualType) {
            await MainActor.run {
                self.thumbnail = image
            }
        }
    }
    
    private var placeholderView: some View {
        ZStack {
            Color(.systemGray5)
            ProgressView()
                .scaleEffect(0.5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var typeColor: Color {
        switch asset.assetType {
        case .image:
            return Color(hex: "6366f1")
        case .video:
            return Color(hex: "10b981")
        case .audio:
            return Color(hex: "f59e0b")
        case .document:
            return Color(hex: "64748b")
        }
    }
}

#Preview {
    GalleryAssetCard(asset: MediaAsset(
        id: "1",
        type: "image",
        filename: "test.jpg",
        url: "https://via.placeholder.com/150",
        model: "imagen",
        prompt: "A test prompt",
        createdAt: Date(),
        size: 1024,
        mimeType: "image/jpeg",
        source: "generated",
        tags: nil,
        collectionIds: nil,
        thumbnails: ["small": "https://via.placeholder.com/200"]
    ))
    .frame(width: 120, height: 120)
}
