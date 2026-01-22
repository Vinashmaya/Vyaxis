//
//  GalleryViewModel.swift
//  Vyaxis
//
//  ViewModel for Media Gallery with search, filters, and sorting
//

import SwiftUI
import FirebaseFirestore
import Combine

/// Sort options for gallery
enum GallerySortOption: String, CaseIterable {
    case newest = "Newest"
    case oldest = "Oldest"
    case name = "Name"
    
    var icon: String {
        switch self {
        case .newest: return "arrow.down"
        case .oldest: return "arrow.up"
        case .name: return "textformat"
        }
    }
}

/// Source filter options
enum GallerySourceFilter: String, CaseIterable {
    case all = "All"
    case generated = "Generated"
    case uploaded = "Uploaded"
    
    var icon: String {
        switch self {
        case .all: return "tray.full"
        case .generated: return "sparkles"
        case .uploaded: return "arrow.up.doc"
        }
    }
}

@MainActor
class GalleryViewModel: ObservableObject {
    // MARK: - Published State
    
    @Published var assets: [MediaAsset] = []
    @Published var filteredAssets: [MediaAsset] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // Filters and Search
    @Published var searchText: String = ""
    @Published var selectedTypeFilter: MediaAsset.AssetType?
    @Published var selectedSourceFilter: GallerySourceFilter = .all
    @Published var selectedCollectionId: String? = nil  // Collection filter
    @Published var sortOption: GallerySortOption = .newest
    
    // Stats
    var totalCount: Int { assets.count }
    var imageCount: Int { assets.filter { $0.assetType == .image }.count }
    var videoCount: Int { assets.filter { $0.assetType == .video }.count }
    var audioCount: Int { assets.filter { $0.assetType == .audio }.count }
    var documentCount: Int { assets.filter { $0.assetType == .document }.count }
    
    // For compatibility with existing code
    var selectedFilter: MediaAsset.AssetType? {
        get { selectedTypeFilter }
        set { selectedTypeFilter = newValue }
    }
    
    private var listener: ListenerRegistration?
    private let db = Firestore.firestore(database: "bronze-heron")
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        // Auto-apply filters when any filter/search changes
        $searchText
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.applyFilters() }
            .store(in: &cancellables)
        
        $selectedTypeFilter
            .sink { [weak self] _ in self?.applyFilters() }
            .store(in: &cancellables)
        
        $selectedSourceFilter
            .sink { [weak self] _ in self?.applyFilters() }
            .store(in: &cancellables)
        
        $sortOption
            .sink { [weak self] _ in self?.applyFilters() }
            .store(in: &cancellables)
    }
    
    // MARK: - Firestore
    
    /// Start listening to gallery assets for a user
    func startListening(userId: String) {
        isLoading = true
        errorMessage = nil
        
        listener = db.collection("media")
            .document(userId)
            .collection("assets")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                self.isLoading = false
                
                if let error = error {
                    self.errorMessage = "Failed to load gallery: \(error.localizedDescription)"
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    self.assets = []
                    self.applyFilters()
                    return
                }
                
                self.assets = documents.compactMap { doc -> MediaAsset? in
                    let data = doc.data()
                    
                    // Parse Firestore Timestamp to Date
                    let createdAt: Date
                    if let timestamp = data["createdAt"] as? Timestamp {
                        createdAt = timestamp.dateValue()
                    } else {
                        createdAt = Date()
                    }
                    
                    return MediaAsset(
                        id: doc.documentID,
                        type: data["type"] as? String ?? "document",
                        filename: data["filename"] as? String ?? data["name"] as? String ?? "Untitled",
                        url: data["url"] as? String ?? "",
                        model: data["model"] as? String,
                        prompt: data["prompt"] as? String,
                        createdAt: createdAt,
                        size: data["size"] as? Int,
                        mimeType: data["mimeType"] as? String,
                        source: data["source"] as? String,
                        tags: data["tags"] as? [String],
                        collectionIds: data["collectionIds"] as? [String],
                        thumbnails: nil
                    )
                }
                
                self.applyFilters()
            }
    }
    
    /// Stop listening to Firestore updates
    func stopListening() {
        listener?.remove()
        listener = nil
    }
    
    // MARK: - Filtering & Sorting
    
    /// Apply all filters and sorting
    func applyFilters() {
        var result = assets
        
        // Type filter
        if let type = selectedTypeFilter {
            result = result.filter { $0.assetType == type }
        }
        
        // Source filter
        if selectedSourceFilter != .all {
            let sourceValue = selectedSourceFilter == .generated ? "generated" : "uploaded"
            result = result.filter { $0.source == sourceValue }
        }
        
        // Collection filter
        if let collectionId = selectedCollectionId {
            result = result.filter { asset in
                asset.collectionIds?.contains(collectionId) ?? false
            }
        }
        
        // Search filter
        if !searchText.isEmpty {
            let query = searchText.lowercased()
            result = result.filter { asset in
                asset.filename.lowercased().contains(query) ||
                (asset.prompt?.lowercased().contains(query) ?? false) ||
                (asset.tags?.contains { $0.lowercased().contains(query) } ?? false)
            }
        }
        
        // Sort
        switch sortOption {
        case .newest:
            result.sort { $0.createdAt > $1.createdAt }
        case .oldest:
            result.sort { $0.createdAt < $1.createdAt }
        case .name:
            result.sort { $0.filename.localizedCaseInsensitiveCompare($1.filename) == .orderedAscending }
        }
        
        filteredAssets = result
    }
    
    /// Legacy compatibility method
    func applyFilter() {
        applyFilters()
    }
    
    /// Set type filter
    func setFilter(_ type: MediaAsset.AssetType?) {
        selectedTypeFilter = type
    }
    
    /// Refresh the gallery data
    func refresh(userId: String) {
        stopListening()
        startListening(userId: userId)
    }
    
    /// Delete an asset from Firestore
    func deleteAsset(userId: String, assetId: String) {
        Task {
            do {
                try await db.collection("users")
                    .document(userId)
                    .collection("gallery")
                    .document(assetId)
                    .delete()
                print("✅ Deleted asset: \(assetId)")
            } catch {
                print("❌ Failed to delete asset: \(error.localizedDescription)")
                self.errorMessage = "Failed to delete: \(error.localizedDescription)"
            }
        }
    }
}
