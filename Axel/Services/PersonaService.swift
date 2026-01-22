//
//  PersonaService.swift
//  Vyaxis
//
//  Firestore service for managing AI personas
//

import Foundation
import Combine
import FirebaseFirestore

@MainActor
class PersonaService: ObservableObject {
    @Published var personas: [Persona] = []
    @Published var selectedPersonaId: String?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let db = Firestore.firestore(database: "bronze-heron")
    private var listener: ListenerRegistration?
    
    // MARK: - Selected Persona
    
    var selectedPersona: Persona? {
        guard let id = selectedPersonaId else { return nil }
        return personas.first { $0.id == id }
    }
    
    // MARK: - Listening
    
    func startListening(userId: String) {
        guard !userId.isEmpty else { return }
        
        isLoading = true
        
        listener = db.collection("users")
            .document(userId)
            .collection("personas")
            .order(by: "createdAt", descending: false)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                self.isLoading = false
                
                if let error = error {
                    self.errorMessage = "Failed to load personas: \(error.localizedDescription)"
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    self.personas = []
                    return
                }
                
                self.personas = documents.compactMap { doc -> Persona? in
                    let data = doc.data()
                    
                    let createdAt: Date
                    if let timestamp = data["createdAt"] as? Timestamp {
                        createdAt = timestamp.dateValue()
                    } else {
                        createdAt = Date()
                    }
                    
                    let updatedAt: Date
                    if let timestamp = data["updatedAt"] as? Timestamp {
                        updatedAt = timestamp.dateValue()
                    } else {
                        updatedAt = createdAt
                    }
                    
                    return Persona(
                        id: doc.documentID,
                        name: data["name"] as? String ?? "Untitled",
                        description: data["description"] as? String ?? "",
                        prompt: data["prompt"] as? String ?? "",
                        isDefault: data["isDefault"] as? Bool ?? false,
                        createdAt: createdAt,
                        updatedAt: updatedAt
                    )
                }
                
                // Auto-select first persona if none selected
                if self.selectedPersonaId == nil, let first = self.personas.first {
                    self.selectedPersonaId = first.id
                }
            }
    }
    
    func stopListening() {
        listener?.remove()
        listener = nil
    }
    
    // MARK: - Seed Default Personas
    
    func seedDefaultPersonasIfNeeded(userId: String) async {
        guard !userId.isEmpty else { return }
        
        do {
            let snapshot = try await db.collection("users")
                .document(userId)
                .collection("personas")
                .limit(to: 1)
                .getDocuments()
            
            // Only seed if user has no personas
            guard snapshot.documents.isEmpty else { return }
            
            // Add default personas
            for persona in Persona.defaultPersonas {
                let data: [String: Any] = [
                    "name": persona.name,
                    "description": persona.description,
                    "prompt": persona.prompt,
                    "isDefault": persona.isDefault,
                    "createdAt": FieldValue.serverTimestamp(),
                    "updatedAt": FieldValue.serverTimestamp()
                ]
                
                try await db.collection("users")
                    .document(userId)
                    .collection("personas")
                    .addDocument(data: data)
            }
            
            print("✅ Seeded default personas for user \(userId)")
        } catch {
            print("❌ Failed to seed personas: \(error)")
        }
    }
    
    // MARK: - CRUD Operations
    
    func savePersona(_ persona: Persona, userId: String) async throws {
        guard !userId.isEmpty else { return }
        
        let data: [String: Any] = [
            "name": persona.name,
            "description": persona.description,
            "prompt": persona.prompt,
            "isDefault": persona.isDefault,
            "updatedAt": FieldValue.serverTimestamp()
        ]
        
        if personas.contains(where: { $0.id == persona.id }) {
            // Update existing
            try await db.collection("users")
                .document(userId)
                .collection("personas")
                .document(persona.id)
                .updateData(data)
        } else {
            // Create new
            var createData = data
            createData["createdAt"] = FieldValue.serverTimestamp()
            
            try await db.collection("users")
                .document(userId)
                .collection("personas")
                .document(persona.id)
                .setData(createData)
        }
    }
    
    func deletePersona(_ personaId: String, userId: String) async throws {
        guard !userId.isEmpty, !personaId.isEmpty else { return }
        
        try await db.collection("users")
            .document(userId)
            .collection("personas")
            .document(personaId)
            .delete()
        
        // Clear selection if deleted persona was selected
        if selectedPersonaId == personaId {
            selectedPersonaId = personas.first { $0.id != personaId }?.id
        }
    }
}
