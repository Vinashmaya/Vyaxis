//
//  AssetDetailView.swift
//  Vyaxis
//
//  Full preview and metadata view with share, download, and delete actions
//

import SwiftUI
import AVKit
import Photos
import FirebaseFirestore

struct AssetDetailView: View {
    let asset: MediaAsset
    @EnvironmentObject var authService: AuthService
    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer?
    @State private var showShareSheet = false
    @State private var showDeleteConfirm = false
    @State private var isDeleting = false
    @State private var isSaving = false
    @State private var saveMessage: String?
    
    // Editable fields
    @State private var editedName: String = ""
    @State private var editedTags: String = ""
    @State private var hasChanges = false
    
    var onDelete: (() -> Void)?
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Preview
                    previewSection
                    
                    // Editable fields
                    editSection
                    
                    // Action buttons
                    actionButtons
                    
                    // Metadata
                    metadataSection
                }
                .padding()
            }
            .navigationTitle(asset.filename)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: { showShareSheet = true }) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                        
                        if asset.assetType == .image || asset.assetType == .video {
                            Button(action: saveToPhotos) {
                                Label("Save to Photos", systemImage: "photo.on.rectangle")
                            }
                        }
                        
                        Divider()
                        
                        Button(role: .destructive, action: { showDeleteConfirm = true }) {
                            Label("Delete", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title3)
                    }
                }
            }
            .onDisappear {
                player?.pause()
            }
            .sheet(isPresented: $showShareSheet) {
                if let url = URL(string: asset.url) {
                    ShareSheet(items: [url])
                }
            }
            .alert("Delete Asset", isPresented: $showDeleteConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    deleteAsset()
                }
            } message: {
                Text("Are you sure you want to delete this asset? This cannot be undone.")
            }
            .overlay {
                if let message = saveMessage {
                    VStack {
                        Spacer()
                        Text(message)
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.black.opacity(0.8))
                            .cornerRadius(10)
                            .padding(.bottom, 60)
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .animation(.easeInOut, value: saveMessage)
                }
            }
        }
    }
    
    // MARK: - Edit Section
    
    private var editSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("EDIT")
                .font(.vyaxisDemiBold(size: 12))
                .foregroundColor(.secondary)
            
            // Rename field
            VStack(alignment: .leading, spacing: 6) {
                Text("Name")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Asset name", text: $editedName)
                    .textFieldStyle(.plain)
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                    .submitLabel(.done)
                    .onChange(of: editedName) { hasChanges = true }
            }
            
            // Tags editor
            VStack(alignment: .leading, spacing: 6) {
                Text("Tags (comma-separated)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("car, blue, 2026", text: $editedTags)
                    .textFieldStyle(.plain)
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                    .submitLabel(.done)
                    .onChange(of: editedTags) { hasChanges = true }
            }
            
            // Current tags display
            if let tags = asset.tags, !tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(tags, id: \.self) { tag in
                            Text(tag)
                                .font(.caption2)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color(hex: "6366f1").opacity(0.2))
                                .foregroundColor(Color(hex: "6366f1"))
                                .cornerRadius(10)
                        }
                    }
                }
            }
            
            // Save button
            if hasChanges {
                Button(action: saveChanges) {
                    HStack {
                        if isSaving {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "checkmark")
                        }
                        Text("Save Changes")
                    }
                    .font(.vyaxisDemiBold(size: 14))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .background(Color(hex: "6366f1"))
                    .cornerRadius(10)
                }
                .disabled(isSaving)
            }
        }
        .onAppear {
            editedName = asset.filename
            editedTags = asset.tags?.joined(separator: ", ") ?? ""
        }
    }
    
    // MARK: - Action Buttons
    
    private var actionButtons: some View {
        HStack(spacing: 16) {
            ActionButton(icon: "square.and.arrow.up", title: "Share", color: Color(hex: "6366f1")) {
                showShareSheet = true
            }
            
            if asset.assetType == .image || asset.assetType == .video {
                ActionButton(icon: "arrow.down.to.line", title: "Save", color: Color(hex: "10b981")) {
                    saveToPhotos()
                }
                .disabled(isSaving)
            }
            
            ActionButton(icon: "trash", title: "Delete", color: Color(hex: "ef4444")) {
                showDeleteConfirm = true
            }
            .disabled(isDeleting)
        }
        .padding(.vertical, 8)
    }
    
    // MARK: - Preview Section
    
    @ViewBuilder
    private var previewSection: some View {
        switch asset.assetType {
        case .image:
            imagePreview
        case .video:
            videoPreview
        case .audio:
            audioPreview
        case .document:
            documentPreview
        }
    }
    
    private var imagePreview: some View {
        AsyncImage(url: URL(string: asset.url)) { phase in
            switch phase {
            case .empty:
                ProgressView()
                    .frame(height: 300)
            case .success(let image):
                image
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .cornerRadius(12)
            case .failure:
                Image(systemName: "photo")
                    .font(.system(size: 64))
                    .foregroundColor(.secondary)
                    .frame(height: 300)
            @unknown default:
                EmptyView()
            }
        }
    }
    
    private var videoPreview: some View {
        Group {
            if let url = URL(string: asset.url) {
                VideoPlayer(player: player ?? AVPlayer(url: url))
                    .frame(height: 250)
                    .cornerRadius(12)
                    .onAppear {
                        player = AVPlayer(url: url)
                    }
            } else {
                placeholderCard(icon: "video.slash", message: "Unable to load video")
            }
        }
    }
    
    private var audioPreview: some View {
        VStack(spacing: 16) {
            Image(systemName: "waveform.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(hex: "f59e0b"), Color(hex: "d97706")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            if let url = URL(string: asset.url) {
                VideoPlayer(player: player ?? AVPlayer(url: url))
                    .frame(height: 60)
                    .onAppear {
                        player = AVPlayer(url: url)
                    }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var documentPreview: some View {
        placeholderCard(icon: "doc.text", message: "Document preview not available")
    }
    
    private func placeholderCard(icon: String, message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 200)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    // MARK: - Metadata Section
    
    private var metadataSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("DETAILS")
                .font(.vyaxisDemiBold(size: 12))
                .foregroundColor(.secondary)
            
            VStack(spacing: 12) {
                if let model = asset.model {
                    MetadataRow(label: "Model", value: model)
                }
                
                if let prompt = asset.prompt, !prompt.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Prompt")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(prompt)
                            .font(.subheadline)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }
                
                MetadataRow(label: "Type", value: asset.assetType.displayName)
                MetadataRow(label: "Created", value: formattedDate)
                
                if let size = asset.size {
                    MetadataRow(label: "Size", value: formatBytes(size))
                }
                
                if let mimeType = asset.mimeType {
                    MetadataRow(label: "Format", value: mimeType)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: asset.createdAt)
    }
    
    private func formatBytes(_ bytes: Int) -> String {
        let bcf = ByteCountFormatter()
        bcf.allowedUnits = [.useKB, .useMB, .useGB]
        bcf.countStyle = .file
        return bcf.string(fromByteCount: Int64(bytes))
    }
    
    // MARK: - Actions
    
    private func saveToPhotos() {
        isSaving = true
        
        guard let url = URL(string: asset.url) else {
            showSaveMessage("Failed: Invalid URL")
            isSaving = false
            return
        }
        
        Task {
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                
                // Request photo library access
                let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
                guard status == .authorized || status == .limited else {
                    await MainActor.run {
                        showSaveMessage("Please allow Photos access")
                        isSaving = false
                    }
                    return
                }
                
                // Save based on type
                try await PHPhotoLibrary.shared().performChanges {
                    if self.asset.assetType == .video {
                        // Save video to temp file first
                        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4")
                        try? data.write(to: tempURL)
                        PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: tempURL)
                    } else {
                        PHAssetChangeRequest.creationRequestForAsset(from: UIImage(data: data) ?? UIImage())
                    }
                }
                
                await MainActor.run {
                    showSaveMessage("Saved to Photos ✓")
                    isSaving = false
                }
            } catch {
                await MainActor.run {
                    showSaveMessage("Save failed")
                    isSaving = false
                }
            }
        }
    }
    
    private func showSaveMessage(_ message: String) {
        saveMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            saveMessage = nil
        }
    }
    
    private func deleteAsset() {
        isDeleting = true
        onDelete?()
        dismiss()
    }
    
    private func saveChanges() {
        guard let userId = authService.currentUser?.uid else { return }
        
        isSaving = true
        
        // Parse tags from comma-separated string
        let tagsArray = editedTags
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        
        let db = Firestore.firestore(database: "bronze-heron")
        
        Task {
            do {
                try await db.collection("users")
                    .document(userId)
                    .collection("gallery")
                    .document(asset.id)
                    .updateData([
                        "filename": editedName,
                        "name": editedName,
                        "tags": tagsArray
                    ])
                
                await MainActor.run {
                    showSaveMessage("Saved ✓")
                    hasChanges = false
                    isSaving = false
                }
                print("✅ Updated asset: \(asset.id)")
            } catch {
                await MainActor.run {
                    showSaveMessage("Failed to save")
                    isSaving = false
                }
                print("❌ Failed to update: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - Action Button

struct ActionButton: View {
    let icon: String
    let title: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                Text(title)
                    .font(.caption2.weight(.medium))
            }
            .foregroundColor(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(color.opacity(0.1))
            .cornerRadius(10)
        }
    }
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Metadata Row

struct MetadataRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.vyaxisDemiBold(size: 14))
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

#Preview {
    AssetDetailView(asset: MediaAsset(
        id: "1",
        type: "image",
        filename: "generated_image.png",
        url: "https://via.placeholder.com/400",
        model: "Imagen 4",
        prompt: "A futuristic sports car in a neon-lit cityscape",
        createdAt: Date(),
        size: 256000,
        mimeType: "image/png",
        source: "generated",
        tags: ["car", "neon"],
        collectionIds: nil,
        thumbnails: nil
    ))
}
