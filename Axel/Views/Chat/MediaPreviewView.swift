//
//  MediaPreviewView.swift
//  Axel
//
//  Fullscreen media preview with video player and image viewer
//

import SwiftUI
import AVKit
import FirebaseFirestore

/// Fullscreen media preview sheet
struct MediaPreviewSheet: View {
    let metadata: MessageMetadata
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                
                if let imageBase64 = metadata.imageBase64,
                   let imageData = Data(base64Encoded: imageBase64),
                   let uiImage = UIImage(data: imageData) {
                    // Image viewer
                    ImagePreviewView(image: uiImage)
                } else if let videoUrl = metadata.videoUrl {
                    // Video player
                    VideoPreviewView(urlString: videoUrl)
                } else {
                    // Fallback
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 48))
                            .foregroundColor(.yellow)
                        Text("Media not available")
                            .foregroundColor(.white)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    if let model = metadata.model {
                        Text(model)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(hex: "6366f1").opacity(0.8))
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
    }
}

// MARK: - Image Preview

struct ImagePreviewView: View {
    let image: UIImage
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    
    var body: some View {
        GeometryReader { geometry in
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .scaleEffect(scale)
                .offset(offset)
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            scale = lastScale * value
                        }
                        .onEnded { value in
                            lastScale = scale
                            // Prevent too small
                            if scale < 1.0 {
                                withAnimation {
                                    scale = 1.0
                                    lastScale = 1.0
                                    offset = .zero
                                    lastOffset = .zero
                                }
                            }
                        }
                )
                .simultaneousGesture(
                    DragGesture()
                        .onChanged { value in
                            if scale > 1.0 {
                                offset = CGSize(
                                    width: lastOffset.width + value.translation.width,
                                    height: lastOffset.height + value.translation.height
                                )
                            }
                        }
                        .onEnded { value in
                            lastOffset = offset
                        }
                )
                .onTapGesture(count: 2) {
                    withAnimation(.spring()) {
                        if scale > 1.0 {
                            scale = 1.0
                            lastScale = 1.0
                            offset = .zero
                            lastOffset = .zero
                        } else {
                            scale = 2.5
                            lastScale = 2.5
                        }
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }
}

// MARK: - Video Preview

struct VideoPreviewView: View {
    let urlString: String
    @State private var player: AVPlayer?
    @State private var isLoading = true
    @State private var error: String?
    
    var body: some View {
        ZStack {
            if let player = player {
                VideoPlayer(player: player)
                    .ignoresSafeArea()
                    .onAppear {
                        player.play()
                    }
                    .onDisappear {
                        player.pause()
                    }
            } else if isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .scaleEffect(1.5)
                        .tint(.white)
                    
                    Text("Loading video...")
                        .foregroundColor(.white.opacity(0.8))
                }
            } else if let error = error {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 48))
                        .foregroundColor(.yellow)
                    
                    Text("Failed to load video")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
            }
        }
        .onAppear {
            loadVideo()
        }
    }
    
    private func loadVideo() {
        guard let url = URL(string: urlString) else {
            error = "Invalid video URL"
            isLoading = false
            return
        }
        
        // Create player
        let videoPlayer = AVPlayer(url: url)
        
        // Simple approach: just set player and let it buffer
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.player = videoPlayer
            self.isLoading = false
        }
    }
}

// MARK: - Updated MediaMessageContent with tap preview

struct MediaMessageContentWithPreview: View {
    let metadata: MessageMetadata
    let content: String
    @State private var showPreview = false
    @State private var assetUrl: String?
    @State private var isLoadingAsset = false
    @State private var videoThumbnail: UIImage?
    @EnvironmentObject var authService: AuthService
    
    private let db = Firestore.firestore(database: "bronze-heron")
    
    var body: some View {
        Button(action: { showPreview = true }) {
            VStack(alignment: .leading, spacing: 8) {
                // Media content
                Group {
                    if let imageBase64 = metadata.imageBase64,
                       let imageData = Data(base64Encoded: imageBase64),
                       let uiImage = UIImage(data: imageData) {
                        // Display actual generated image from base64
                        ZStack(alignment: .bottomTrailing) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxWidth: 280, maxHeight: 280)
                                .cornerRadius(12)
                            
                            // Expand icon
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.caption)
                                .foregroundColor(.white)
                                .padding(6)
                                .background(Color.black.opacity(0.5))
                                .cornerRadius(6)
                                .padding(8)
                        }
                    } else if metadata.videoUrl != nil || (metadata.type == "video" && assetUrl != nil) {
                        // Video with thumbnail extraction
                        ZStack {
                            // Background: Thumbnail if available, else gradient
                            if let thumbnail = videoThumbnail {
                                Image(uiImage: thumbnail)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 280, height: 180)
                                    .clipped()
                                    .cornerRadius(12)
                                    .overlay(
                                        Color.black.opacity(0.3)
                                            .cornerRadius(12)
                                    )
                            } else {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(hex: "6366f1"), Color(hex: "8b5cf6")],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 280, height: 180)
                            }
                            
                            // Play button overlay
                            VStack(spacing: 12) {
                                Image(systemName: "play.circle.fill")
                                    .font(.system(size: 56))
                                    .foregroundColor(.white)
                                    .shadow(radius: 4)
                                
                                Text("Tap to play video")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(.white.opacity(0.9))
                            }
                        }
                    } else if let _ = assetUrl, metadata.type == "image" {
                        // Display image from Gallery URL using Cache Service
                        ZStack(alignment: .bottomTrailing) {
                            if let thumbnail = videoThumbnail {
                                Image(uiImage: thumbnail)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(maxWidth: 280, maxHeight: 280)
                                    .cornerRadius(12)
                            } else {
                                ProgressView()
                                    .frame(width: 280, height: 200)
                            }
                            
                            // Expand icon
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.caption)
                                .foregroundColor(.white)
                                .padding(6)
                                .background(Color.black.opacity(0.5))
                                .cornerRadius(6)
                                .padding(8)
                        }
                    } else if isLoadingAsset {
                        // Loading state
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(.systemGray5))
                                .frame(height: 120)
                            
                            ProgressView()
                        }
                    } else {
                        // Fallback placeholder
                        placeholderView
                    }
                }
                
                // Model badge
                if let model = metadata.model {
                    Text(model)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(hex: "6366f1").opacity(0.1))
                        .foregroundColor(Color(hex: "6366f1"))
                        .cornerRadius(4)
                }
            }
            .padding(8)
            .background(Color(.systemGray6))
            .cornerRadius(16)
        }
        .buttonStyle(.plain)
        .fullScreenCover(isPresented: $showPreview) {
            // Pass fetched URL to preview if available
            if let url = assetUrl {
                MediaPreviewSheet(metadata: MessageMetadata(
                    assetId: metadata.assetId,
                    type: metadata.type,
                    model: metadata.model,
                    imageBase64: metadata.imageBase64,
                    videoUrl: metadata.type == "video" ? url : metadata.videoUrl,
                    audioBase64: metadata.audioBase64
                ))
            } else {
                MediaPreviewSheet(metadata: metadata)
            }
        }
        .task {
            await loadThumbnail()
        }
    }
    
    private var placeholderView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray5))
                .frame(height: 120)
            
            VStack(spacing: 8) {
                Image(systemName: iconForType)
                    .font(.system(size: 32))
                    .foregroundColor(Color(hex: "6366f1"))
                
                Text(labelForType)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    /// Load thumbnail using the unified Cache Service
    private func loadThumbnail() async {
        // If we already have base64 image, do nothing
        if metadata.imageBase64 != nil { return }
        
        // 1. Get the URL
        let urlString = metadata.videoUrl ?? assetUrl
        
        // 2. If no URL but we have assetId, resolve it first
        if urlString == nil, let assetId = metadata.assetId, let userId = authService.currentUser?.uid {
            isLoadingAsset = true
            do {
                let doc = try await db.collection("media")
                    .document(userId)
                    .collection("assets")
                    .document(assetId)
                    .getDocument()
                
                if let data = doc.data(),
                   let resolvedUrl = data["url"] as? String, !resolvedUrl.isEmpty {
                    self.assetUrl = resolvedUrl
                    
                    // Now fetch media
                     await fetchMedia(from: resolvedUrl)
                }
            } catch {
                print("❌ Failed to resolve asset \(assetId): \(error)")
            }
            isLoadingAsset = false
        } else if let validUrl = urlString {
            // 3. Directly fetch
             await fetchMedia(from: validUrl)
        }
    }
    
    private func fetchMedia(from urlString: String) async {
        guard let url = URL(string: urlString) else { return }
        
        // Use Cache Service for instant result
        let type: ThumbnailCacheService.MediaType = (metadata.type == "video" || metadata.videoUrl != nil) ? .video : .image
        
        if let thumb = await ThumbnailCacheService.shared.getThumbnail(for: url, type: type) {
            await MainActor.run {
                self.videoThumbnail = thumb
            }
        }
    }
    
    private var iconForType: String {
        switch metadata.type {
        case "image": return "photo.fill"
        case "video": return "video.fill"
        case "audio": return "waveform"
        default: return "doc.fill"
        }
    }
    
    private var labelForType: String {
        switch metadata.type {
        case "image": return "Generated Image"
        case "video": return "Generated Video"
        case "audio": return "Generated Audio"
        default: return "Generated Media"
        }
    }
}
