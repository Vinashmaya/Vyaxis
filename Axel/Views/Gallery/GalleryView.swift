//
//  GalleryView.swift
//  Vyaxis
//
//  Media Gallery with search, filters, sorting, and brand styling
//

import SwiftUI
import PhotosUI
import FirebaseFirestore

struct GalleryView: View {
    @EnvironmentObject var authService: AuthService
    @StateObject private var viewModel = GalleryViewModel()
    @StateObject private var collectionService = CollectionService()
    @State private var selectedAsset: MediaAsset?
    @State private var showSortPicker = false
    @State private var showCollections = false
    @State private var showUploadPicker = false
    @State private var selectedPhotosItems: [PhotosPickerItem] = []
    @State private var isUploading = false
    
    private let columns = [
        GridItem(.adaptive(minimum: 100, maximum: 150), spacing: 8)
    ]
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search bar
                searchBar
                    .padding(.horizontal)
                    .padding(.top, 8)
                
                // Stats header
                statsHeader
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                
                // Filter row (type + source + sort)
                filterRow
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                
                // Content
                if viewModel.isLoading && viewModel.assets.isEmpty {
                    loadingView
                } else if let error = viewModel.errorMessage {
                    errorView(error)
                } else if viewModel.filteredAssets.isEmpty {
                    emptyView
                } else {
                    gridView
                }
            }
            .navigationTitle("Gallery")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { showCollections = true }) {
                        HStack(spacing: 4) {
                            Image(systemName: "folder")
                            if let collection = collectionService.collections.first(where: { $0.id == viewModel.selectedCollectionId }) {
                                Text(collection.name)
                                    .font(.caption)
                            }
                        }
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    PhotosPicker(
                        selection: $selectedPhotosItems,
                        maxSelectionCount: 10,
                        matching: .any(of: [.images, .videos])
                    ) {
                        Image(systemName: isUploading ? "arrow.up.circle" : "plus")
                    }
                    .disabled(isUploading)
                }
            }
            .refreshable {
                if let userId = authService.currentUser?.uid {
                    viewModel.refresh(userId: userId)
                }
            }
            .onAppear {
                if let userId = authService.currentUser?.uid {
                    viewModel.startListening(userId: userId)
                    collectionService.startListening(userId: userId)
                }
            }
            .onDisappear {
                viewModel.stopListening()
                collectionService.stopListening()
            }
            .sheet(item: $selectedAsset) { asset in
                AssetDetailView(asset: asset) {
                    if let userId = authService.currentUser?.uid {
                        viewModel.deleteAsset(userId: userId, assetId: asset.id)
                    }
                }
                .environmentObject(authService)
            }
            .sheet(isPresented: $showCollections) {
                CollectionsSheet(
                    collectionService: collectionService,
                    selectedCollectionId: $viewModel.selectedCollectionId,
                    userId: authService.currentUser?.uid ?? ""
                )
                .presentationDetents([.medium])
            }
            .onChange(of: selectedPhotosItems) {
                handleSelectedPhotos()
            }
            .onChange(of: viewModel.selectedCollectionId) {
                viewModel.applyFilters()
            }
        }
    }
    
    // MARK: - Upload Handler
    
    private func handleSelectedPhotos() {
        guard !selectedPhotosItems.isEmpty,
              let userId = authService.currentUser?.uid else { return }
        
        isUploading = true
        
        Task {
            for item in selectedPhotosItems {
                await uploadPhotoItem(item, userId: userId)
            }
            selectedPhotosItems = []
            isUploading = false
        }
    }
    
    private func uploadPhotoItem(_ item: PhotosPickerItem, userId: String) async {
        do {
            // Determine type
            let isVideo = item.supportedContentTypes.contains { $0.conforms(to: .movie) }
            let type = isVideo ? "video" : "image"
            
            // Load data
            guard let data = try await item.loadTransferable(type: Data.self) else { return }
            
            // Generate asset ID and filename
            let assetId = UUID().uuidString
            let ext = isVideo ? "mp4" : "jpg"
            let filename = "upload_\(Int(Date().timeIntervalSince1970)).\(ext)"
            
            // TODO: Upload to Firebase Storage and get URL
            // For now, save metadata to Firestore (URL placeholder)
            let db = Firestore.firestore(database: "bronze-heron")
            
            var assetData: [String: Any] = [
                "type": type,
                "filename": filename,
                "url": "", // Would be storage URL
                "source": "uploaded",
                "createdAt": FieldValue.serverTimestamp(),
                "size": data.count
            ]
            
            // Add to current collection if one is selected
            if let collectionId = viewModel.selectedCollectionId {
                assetData["collectionIds"] = [collectionId]
            }
            
            try await db.collection("media")
                .document(userId)
                .collection("assets")
                .document(assetId)
                .setData(assetData)
            
        } catch {
            print("❌ Upload failed: \(error)")
        }
    }
    
    // MARK: - Search Bar
    
    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            
            TextField("Search by name, prompt, or tags", text: $viewModel.searchText)
                .textFieldStyle(.plain)
            
            if !viewModel.searchText.isEmpty {
                Button(action: { viewModel.searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(10)
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
    
    // MARK: - Stats Header
    
    private var statsHeader: some View {
        HStack(spacing: 16) {
            StatBadge(count: viewModel.totalCount, label: "Total", color: .primary)
            StatBadge(count: viewModel.imageCount, label: "Images", color: Color(hex: "6366f1"))
            StatBadge(count: viewModel.videoCount, label: "Videos", color: Color(hex: "8b5cf6"))
            StatBadge(count: viewModel.audioCount, label: "Audio", color: Color(hex: "f59e0b"))
            
            Spacer()
        }
    }
    
    // MARK: - Filter Row
    
    private var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                // Type filters
                FilterChip(
                    title: "All",
                    icon: "square.grid.2x2",
                    isSelected: viewModel.selectedTypeFilter == nil
                ) {
                    viewModel.setFilter(nil)
                }
                
                ForEach(MediaAsset.AssetType.allCases, id: \.self) { type in
                    FilterChip(
                        title: type.displayName,
                        icon: type.icon,
                        isSelected: viewModel.selectedTypeFilter == type
                    ) {
                        viewModel.setFilter(type)
                    }
                }
                
                Divider()
                    .frame(height: 20)
                
                // Source filter
                Menu {
                    ForEach(GallerySourceFilter.allCases, id: \.self) { source in
                        Button(action: { viewModel.selectedSourceFilter = source }) {
                            HStack {
                                Image(systemName: source.icon)
                                Text(source.rawValue)
                                if viewModel.selectedSourceFilter == source {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: viewModel.selectedSourceFilter.icon)
                        Text(viewModel.selectedSourceFilter.rawValue)
                            .font(.vyaxisDemiBold(size: 11))
                        Image(systemName: "chevron.down")
                            .font(.caption2)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color(.systemGray5))
                    .cornerRadius(16)
                }
                
                // Sort picker
                Menu {
                    ForEach(GallerySortOption.allCases, id: \.self) { option in
                        Button(action: { viewModel.sortOption = option }) {
                            HStack {
                                Image(systemName: option.icon)
                                Text(option.rawValue)
                                if viewModel.sortOption == option {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: viewModel.sortOption.icon)
                        Text(viewModel.sortOption.rawValue)
                            .font(.vyaxisDemiBold(size: 11))
                        Image(systemName: "chevron.down")
                            .font(.caption2)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color(.systemGray5))
                    .cornerRadius(16)
                }
            }
        }
    }
    
    // MARK: - Content Views
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            Spacer()
            ProgressView()
                .scaleEffect(1.5)
            Text("Loading gallery...")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
        }
    }
    
    private func errorView(_ message: String) -> some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.orange)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
        }
    }
    
    private var emptyView: some View {
        VStack(spacing: 20) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "f59e0b").opacity(0.2), Color(hex: "d97706").opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)
                
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 48))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "f59e0b"), Color(hex: "d97706")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            
            Text(viewModel.searchText.isEmpty ? "No Media Yet" : "No Results")
                .font(.vyaxisBrand(size: 22))
            
            Text(viewModel.searchText.isEmpty
                 ? "Generated images, videos, and audio\nwill appear here"
                 : "Try a different search term")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Spacer()
        }
        .padding(.horizontal, 40)
    }
    
    private var gridView: some View {
        ScrollView {
            // Results count
            HStack {
                Text("\(viewModel.filteredAssets.count) of \(viewModel.totalCount) items")
                    .font(.vyaxisDemiBold(size: 12))
                    .foregroundColor(.secondary)
                Spacer()
            }
            .padding(.horizontal)
            .padding(.top, 4)
            
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(viewModel.filteredAssets) { asset in
                    GalleryAssetCard(asset: asset)
                        .onTapGesture {
                            selectedAsset = asset
                        }
                        .contextMenu {
                            Button {
                                selectedAsset = asset
                            } label: {
                                Label("View", systemImage: "eye")
                            }
                            
                            Button(role: .destructive) {
                                if let userId = authService.currentUser?.uid {
                                    viewModel.deleteAsset(userId: userId, assetId: asset.id)
                                }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }
            .padding()
        }
    }
}

// MARK: - Stat Badge

struct StatBadge: View {
    let count: Int
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 2) {
            Text("\(count)")
                .font(.vyaxisBrand(size: 16))
                .foregroundColor(color)
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - Filter Chip

struct FilterChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption)
                Text(title)
                    .font(.vyaxisDemiBold(size: 11))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                isSelected
                    ? LinearGradient(
                        colors: [Color(hex: "6366f1"), Color(hex: "8b5cf6")],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    : LinearGradient(
                        colors: [Color(.systemGray5), Color(.systemGray5)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
            )
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(16)
        }
    }
}

#Preview {
    GalleryView()
        .environmentObject(AuthService())
}
