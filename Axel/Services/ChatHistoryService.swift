//
//  ChatHistoryService.swift
//  Vyaxis
//
//  Firestore service for persisting chat sessions
//

import Foundation
import Combine
import FirebaseFirestore

@MainActor
class ChatHistoryService: ObservableObject {
    @Published var sessions: [ChatSession] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let db = Firestore.firestore(database: "bronze-heron")
    private var listener: ListenerRegistration?
    
    // MARK: - Session Listening
    
    /// Start listening to chat sessions for a user
    func startListening(userId: String) {
        guard !userId.isEmpty else { return }
        
        isLoading = true
        
        // DEBUG: Log the exact userId and path being queried
        print("🔍 [ChatHistory] Querying: chat_logs/\(userId)/sessions")
        
        listener = db.collection("chat_logs")
            .document(userId)
            .collection("sessions")
            // Removed ordering to ensure we get docs even if fields are missing
            // .order(by: "createdAt", descending: true)
            .limit(to: 500)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                self.isLoading = false
                
                // DEBUG: Log result count
                print("🔍 [ChatHistory] Found \(snapshot?.documents.count ?? 0) total documents")
                
                if let error = error {
                    self.errorMessage = "Failed to load history: \(error.localizedDescription)"
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    self.sessions = []
                    return
                }
                
                let loadedSessions = documents.compactMap { doc -> ChatSession? in
                    let data = doc.data()
                    
                    // Check for iOS-style metadata first
                    var count = data["messageCount"] as? Int ?? 0
                    var preview = data["preview"] as? String ?? ""
                    var title = data["title"] as? String ?? "Untitled"
                    
                    var lastMetadata: MessageMetadata?
                    
                    // FALLBACK: If no iOS metadata, parse web's messages[] array
                    if count == 0, let messagesArray = data["messages"] as? [[String: Any]], !messagesArray.isEmpty {
                        count = messagesArray.count
                        
                        // Generate title from first user message
                        if let firstUserMsg = messagesArray.first(where: { ($0["role"] as? String) == "user" }),
                           let content = firstUserMsg["content"] as? String {
                            // Use first 30 chars as title
                            title = String(content.prefix(30))
                            if content.count > 30 { title += "..." }
                        }
                        
                        // Generate preview from last message
                        if let lastMsg = messagesArray.last {
                             if let lastContent = lastMsg["content"] as? String {
                                preview = String(lastContent.prefix(100))
                            }
                        }
                        
                        // Extract metadata from the LAST MEDIA message (scan backwards)
                        // This handles cases where the AI sends text after the image
                        if let lastMediaMsg = messagesArray.reversed().first(where: {
                            if let metadata = $0["metadata"] as? [String: Any],
                               let type = metadata["type"] as? String,
                               !type.isEmpty,
                               ["image", "video"].contains(type) {
                                return true
                            }
                            return false
                        }) {
                            if let metaData = lastMediaMsg["metadata"] as? [String: Any],
                               let type = metaData["type"] as? String {
                                lastMetadata = MessageMetadata(
                                    assetId: metaData["assetId"] as? String,
                                    type: type,
                                    model: metaData["model"] as? String,
                                    imageBase64: nil,
                                    videoUrl: nil,
                                    audioBase64: nil
                                )
                            }
                        }
                    }
                    
                    // Filter out truly empty sessions
                    if count == 0 && preview.isEmpty && title == "Untitled" { return nil }
                    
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
                    
                    return ChatSession(
                        id: doc.documentID,
                        title: title,
                        preview: preview,
                        model: data["model"] as? String ?? "gemini",
                        createdAt: createdAt,
                        updatedAt: updatedAt,
                        messageCount: count,
                        lastMessageMetadata: lastMetadata
                    )
                }
                
                // Client-side sort by updatedAt to ensure most recent activity is at top
                // even if we queried by createdAt to catch legacy sessions
                self.sessions = loadedSessions.sorted { $0.updatedAt > $1.updatedAt }
            }
    }
    
    /// Stop listening
    func stopListening() {
        listener?.remove()
        listener = nil
    }
    
    // MARK: - Session CRUD
    
    /// Save or update a chat session
    func saveSession(
        userId: String,
        sessionId: String,
        messages: [ChatMessage],
        model: String
    ) async {
        guard !userId.isEmpty, !messages.isEmpty else { return }
        
        // Generate title from first user message
        let firstUserMessage = messages.first { $0.role == .user }?.content ?? "New Chat"
        let title = ChatSession.generateTitle(from: firstUserMessage)
        
        // Get last message for preview
        let lastMessage = messages.last?.content ?? ""
        let preview = String(lastMessage.prefix(100))
        
        var sessionData: [String: Any] = [
            "title": title,
            "preview": preview,
            "model": model,
            "messageCount": messages.count,
            "updatedAt": FieldValue.serverTimestamp()
        ]
        
        do {
            let sessionRef = db.collection("chat_logs")
                .document(userId)
                .collection("sessions")
                .document(sessionId)
            
            // Checks if document exists to determine if we add createdAt
            let docSnapshot = try await sessionRef.getDocument()
            
            if !docSnapshot.exists {
                sessionData["createdAt"] = FieldValue.serverTimestamp()
            }
            
            // Save session metadata
            try await sessionRef.setData(sessionData, merge: true)
            
            // Save messages as subcollection
            let messagesRef = sessionRef.collection("messages")
            
            // Batch write messages
            let batch = db.batch()
            for message in messages {
                let messageData: [String: Any] = [
                    "id": message.id,
                    "role": message.role.rawValue,
                    "content": message.content,
                    "timestamp": Timestamp(date: message.timestamp),
                    "metadata": message.metadata != nil ? [
                        "type": message.metadata?.type ?? "",
                        "model": message.metadata?.model ?? "",
                        "assetId": message.metadata?.assetId ?? ""
                    ] : NSNull()
                ]
                let docRef = messagesRef.document(message.id)
                batch.setData(messageData, forDocument: docRef)
            }
            try await batch.commit()
            
            print("✅ Saved session: \(sessionId) with \(messages.count) messages")
        } catch {
            print("❌ Failed to save session: \(error.localizedDescription)")
            errorMessage = "Failed to save: \(error.localizedDescription)"
        }
    }
    
    /// Load messages for a session
    func loadMessages(userId: String, sessionId: String) async -> [ChatMessage] {
        guard !userId.isEmpty, !sessionId.isEmpty else { return [] }
        
        // Strategy 1: Try Subcollection (New iOS Architecture)
        do {
            let snapshot = try await db.collection("chat_logs")
                .document(userId)
                .collection("sessions")
                .document(sessionId)
                .collection("messages")
                // Remove server-side ordering to ensure we get docs even if timestamp is missing
                // .order(by: "timestamp", descending: false)
                .getDocuments()
            
            if !snapshot.isEmpty {
                let messages: [ChatMessage] = snapshot.documents.compactMap { doc in
                    let data = doc.data()
                    
                    let timestamp: Date
                    if let ts = data["timestamp"] as? Timestamp {
                        timestamp = ts.dateValue()
                    } else {
                        timestamp = Date()
                    }
                    
                    let roleString = data["role"] as? String ?? "user"
                    let role = MessageRole(rawValue: roleString) ?? .user
                    
                    var message = ChatMessage(
                        id: data["id"] as? String ?? doc.documentID,
                        role: role,
                        content: data["content"] as? String ?? "",
                        timestamp: timestamp
                    )
                    
                    // Parse metadata if present - FIXED SYNTAX
                    if let metaData = data["metadata"] as? [String: Any],
                       let type = metaData["type"] as? String, !type.isEmpty {
                        
                        message.metadata = MessageMetadata(
                            assetId: metaData["assetId"] as? String,
                            type: type,
                            model: metaData["model"] as? String,
                            imageBase64: metaData["imageBase64"] as? String,
                            videoUrl: metaData["videoUrl"] as? String,
                            audioBase64: metaData["audioBase64"] as? String
                        )
                    }
                    
                    // Parse tiers if present (HMLR)
                    if let tiersData = data["tiers"] as? [String: Bool] {
                        message.memoryTiers = MemoryTiers(
                            st: tiersData["st"] ?? false,
                            lt: tiersData["lt"] ?? false,
                            rf: tiersData["rf"] ?? false
                        )
                    }
                    
                    return message
                }
                
                print("✅ [Strategy 1] Loaded \(messages.count) messages from subcollection")
                let sortedMessages = messages.sorted { $0.timestamp < $1.timestamp }
                return sortedMessages
            }
        } catch {
            print("⚠️ [Strategy 1] Failed subcollection load: \(error)")
        }
        
        // Strategy 2: Fallback to 'messages' array in parent document (Legacy Web Architecture?)
        do {
            let sessionDoc = try await db.collection("chat_logs")
                .document(userId)
                .collection("sessions")
                .document(sessionId)
                .getDocument()
            
            if let data = sessionDoc.data(),
               let messagesArray = data["messages"] as? [[String: Any]] {
                
                let messages = messagesArray.compactMap { msgData -> ChatMessage? in
                    let roleString = msgData["role"] as? String ?? "user"
                    let role = MessageRole(rawValue: roleString) ?? .user
                    let content = msgData["message"] as? String ?? msgData["content"] as? String ?? ""
                    
                    // Parse timestamp if present
                    var timestamp = Date()
                    if let ts = msgData["timestamp"] as? Timestamp {
                        timestamp = ts.dateValue()
                    } else if let tsDict = msgData["timestamp"] as? [String: Any],
                              let seconds = tsDict["_seconds"] as? Int {
                        timestamp = Date(timeIntervalSince1970: TimeInterval(seconds))
                    }
                    
                    var message = ChatMessage(
                        id: UUID().uuidString,
                        role: role,
                        content: content,
                        timestamp: timestamp
                    )
                    
                    // Parse metadata for media (images/videos)
                    if let metaData = msgData["metadata"] as? [String: Any],
                       let type = metaData["type"] as? String, !type.isEmpty {
                        message.metadata = MessageMetadata(
                            assetId: metaData["assetId"] as? String,
                            type: type,
                            model: metaData["model"] as? String,
                            imageBase64: nil,
                            videoUrl: nil,
                            audioBase64: nil
                        )
                    }
                    
                    return message
                }
                
                print("✅ [Strategy 2] Loaded \(messages.count) messages from legacy array")
                return messages
            }
        } catch {
            print("❌ [Strategy 2] Failed legacy load: \(error)")
        }
        
        return []
    }
    /// Delete a session
    func deleteSession(userId: String, sessionId: String) async {
        guard !userId.isEmpty, !sessionId.isEmpty else { return }
        
        do {
            // Delete messages subcollection first
            let messagesRef = db.collection("chat_logs")
                .document(userId)
                .collection("sessions")
                .document(sessionId)
                .collection("messages")
            
            let snapshot = try await messagesRef.getDocuments()
            let batch = db.batch()
            for doc in snapshot.documents {
                batch.deleteDocument(doc.reference)
            }
            try await batch.commit()
            
            // Delete session document
            try await db.collection("chat_logs")
                .document(userId)
                .collection("sessions")
                .document(sessionId)
                .delete()
            
            print("✅ Deleted session: \(sessionId)")
        } catch {
            print("❌ Failed to delete session: \(error.localizedDescription)")
        }
    }
    
    /// Rename a session
    func renameSession(userId: String, sessionId: String, newTitle: String) async {
        guard !userId.isEmpty, !sessionId.isEmpty, !newTitle.isEmpty else { return }
        
        do {
            try await db.collection("chat_logs")
                .document(userId)
                .collection("sessions")
                .document(sessionId)
                .updateData(["title": newTitle])
            
            print("✅ Renamed session: \(sessionId) to \(newTitle)")
        } catch {
            print("❌ Failed to rename session: \(error.localizedDescription)")
        }
    }
}

