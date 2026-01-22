//
//  CollectionService.swift
//  Vyaxis
//
//  Firestore service for managing gallery collections
//

import Foundation
import Combine
import FirebaseFirestore

@MainActor
class CollectionService: ObservableObject {
    @Published var collections: [Collection] = []
    @Published var selectedCollectionId: String? = nil
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let db = Firestore.firestore(database: "bronze-heron")
    private var listener: ListenerRegistration?
    
    // MARK: - Computed Properties
    
    var selectedCollection: Collection? {
        guard let id = selectedCollectionId else { return nil }
        return collections.first { $0.id == id }
    }
    
    // MARK: - Listening
    
    func startListening(userId: String) {
        guard !userId.isEmpty else { return }
        
        isLoading = true
        
        listener = db.collection("media")
            .document(userId)
            .collection("collections")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                self.isLoading = false
                
                if let error = error {
                    self.errorMessage = "Failed to load collections: \(error.localizedDescription)"
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    self.collections = []
                    return
                }
                
                self.collections = documents.compactMap { doc -> Collection? in
                    let data = doc.data()
                    
                    let createdAt: Date
                    if let timestamp = data["createdAt"] as? Timestamp {
                        createdAt = timestamp.dateValue()
                    } else {
                        createdAt = Date()
                    }
                    
                    return Collection(
                        id: doc.documentID,
                        name: data["name"] as? String ?? "Untitled",
                        color: data["color"] as? String ?? "6366f1",
                        createdAt: createdAt,
                        assetCount: data["assetCount"] as? Int ?? 0
                    )
                }
            }
    }
    
    func stopListening() {
        listener?.remove()
        listener = nil
    }
    
    // MARK: - CRUD Operations
    
    func createCollection(name: String, color: String, userId: String) async throws {
        guard !userId.isEmpty, !name.isEmpty else { return }
        
        let collectionId = "col-\(Int(Date().timeIntervalSince1970 * 1000))"
        
        let data: [String: Any] = [
            "id": collectionId,
            "name": name,
            "color": color,
            "assetCount": 0,
            "createdAt": FieldValue.serverTimestamp()
        ]
        
        try await db.collection("media")
            .document(userId)
            .collection("collections")
            .document(collectionId)
            .setData(data)
    }
    
    func deleteCollection(collectionId: String, userId: String) async throws {
        guard !userId.isEmpty, !collectionId.isEmpty else { return }
        
        try await db.collection("media")
            .document(userId)
            .collection("collections")
            .document(collectionId)
            .delete()
        
        // Clear selection if deleted
        if selectedCollectionId == collectionId {
            selectedCollectionId = nil
        }
    }
    
    func renameCollection(collectionId: String, newName: String, userId: String) async throws {
        guard !userId.isEmpty, !collectionId.isEmpty, !newName.isEmpty else { return }
        
        try await db.collection("media")
            .document(userId)
            .collection("collections")
            .document(collectionId)
            .updateData(["name": newName])
    }
    
    // MARK: - Asset Collection Management
    
    func addAssetToCollection(assetId: String, collectionId: String, userId: String) async throws {
        guard !userId.isEmpty, !assetId.isEmpty, !collectionId.isEmpty else { return }
        
        // Update asset's collectionIds array
        try await db.collection("media")
            .document(userId)
            .collection("assets")
            .document(assetId)
            .updateData([
                "collectionIds": FieldValue.arrayUnion([collectionId])
            ])
        
        // Increment collection asset count
        try await db.collection("media")
            .document(userId)
            .collection("collections")
            .document(collectionId)
            .updateData([
                "assetCount": FieldValue.increment(Int64(1))
            ])
    }
    
    func removeAssetFromCollection(assetId: String, collectionId: String, userId: String) async throws {
        guard !userId.isEmpty, !assetId.isEmpty, !collectionId.isEmpty else { return }
        
        // Update asset's collectionIds array
        try await db.collection("media")
            .document(userId)
            .collection("assets")
            .document(assetId)
            .updateData([
                "collectionIds": FieldValue.arrayRemove([collectionId])
            ])
        
        // Decrement collection asset count
        try await db.collection("media")
            .document(userId)
            .collection("collections")
            .document(collectionId)
            .updateData([
                "assetCount": FieldValue.increment(Int64(-1))
            ])
    }
}
