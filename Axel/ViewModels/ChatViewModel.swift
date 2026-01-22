//
//  ChatViewModel.swift
//  Axel
//
//  ViewModel for the Chat Playground
//

import Foundation
import SwiftUI
import Combine

/// ViewModel managing chat state and AI interactions
@MainActor
class ChatViewModel: ObservableObject {
    
    // MARK: - Published State
    
    @Published var messages: [ChatMessage] = []
    @Published var inputText: String = ""
    @Published var isGenerating: Bool = false
    @Published var errorMessage: String?
    
    // Configuration
    @Published var selectedModel: AIModel = .gemini3Flash
    @Published var modelConfig: ModelConfig = ModelConfig()
    
    // Session
    @Published var sessionId: String = ""
    
    // Persona
    var personaPrompt: String?
    
    // MARK: - Services
    
    private let cloudFunctions = CloudFunctionService()
    
    // MARK: - Initialization
    
    init() {
        resetSession()
    }
    
    // MARK: - Public Methods
    
    /// Send a message to the AI
    func sendMessage() async {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Validation:
        // 1. Must not be generating
        guard !isGenerating else { return }
        
        // 2. Text must not be empty OR it must be a Walkaround with images
        let isWalkaround = selectedModel == .walkaround
        let hasImages = !modelConfig.referenceImages.isEmpty
        
        if !isWalkaround && text.isEmpty {
            return
        }
        
        if isWalkaround && text.isEmpty && !hasImages {
            return
        }
        
        // If empty text for Walkaround, use a default label
        let finalMessageText = (isWalkaround && text.isEmpty) ? "📸 [Walkaround Request]" : text
        
        // Clear input immediately for better UX
        inputText = ""
        errorMessage = nil
        
        // Add user message
        let userMessage = ChatMessage.user(finalMessageText)
        messages.append(userMessage)
        
        // Show loading state
        isGenerating = true
        
        do {
            // Build history for context (last 10 messages)
            let history = messages.suffix(10).map { msg -> [String: String] in
                ["role": msg.role.rawValue, "content": msg.content]
            }
            
            // Build config from modelConfig
            var config = ChatConfig()
            config.model = selectedModel.rawValue
            config.temperature = modelConfig.temperature
            config.maxOutputTokens = modelConfig.maxTokens
            config.resolution = modelConfig.resolution
            
            // Video models (Veo, Walkaround) only support 16:9 and 9:16, not 1:1
            if selectedModel == .veo31 || selectedModel == .walkaround {
                // Force valid video aspect ratio
                let validVideoRatios = ["16:9", "9:16"]
                config.aspectRatio = validVideoRatios.contains(modelConfig.aspectRatio) ? modelConfig.aspectRatio : "16:9"
            } else {
                config.aspectRatio = modelConfig.aspectRatio
            }
            
            // Add AxelVision-specific options if using that model
            if selectedModel == .axelvision {
                config.systemInstruction = "audience:\(modelConfig.audience)|aesthetic:\(modelConfig.aesthetic)|language:\(modelConfig.language)"
            }
            
            // Add Walkaround camera style and reference images if using that model
            if selectedModel == .walkaround {
                config.systemInstruction = "cameraStyle:\(modelConfig.cameraStyle)"
                
                // Convert images to base64 with resizing
                if !modelConfig.referenceImages.isEmpty {
                    config.referenceImages = modelConfig.referenceImages.compactMap { data in
                        guard let image = UIImage(data: data) else { return nil }
                        // Resize to max 1024 dimension to reduce payload size
                        let maxDimension: CGFloat = 1024
                        let size = image.size
                        
                        var newSize = size
                        if size.width > maxDimension || size.height > maxDimension {
                            let ratio = min(maxDimension / size.width, maxDimension / size.height)
                            newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
                        }
                        
                        let renderer = UIGraphicsImageRenderer(size: newSize)
                        let resizedImage = renderer.image { _ in
                            image.draw(in: CGRect(origin: .zero, size: newSize))
                        }
                        
                        // Compress to JPEG 0.7 quality
                        return resizedImage.jpegData(compressionQuality: 0.7)?.base64EncodedString()
                    }
                }
            }
            
            // Call Cloud Function
            let response = try await cloudFunctions.callOnChat(
                message: finalMessageText,
                sessionId: sessionId,
                history: Array(history),
                config: config
            )
            
            if response.success {
                // Handle different response types
                if let imageBase64 = response.imageBase64 {
                    // Image response
                    var msg = ChatMessage.assistant("[Generated Image]")
                    msg.metadata = MessageMetadata(
                        assetId: response.assetId,
                        type: "image",
                        model: selectedModel.rawValue,
                        imageBase64: imageBase64
                    )
                    messages.append(msg)
                    
                } else if let videoUrl = response.videoUrl {
                    // Video response
                    var msg = ChatMessage.assistant("[Generated Video]")
                    msg.metadata = MessageMetadata(
                        assetId: response.assetId,
                        type: "video",
                        model: selectedModel.rawValue,
                        videoUrl: videoUrl
                    )
                    messages.append(msg)
                    
                } else if let audioBase64 = response.audioBase64 {
                    // Audio response
                    var msg = ChatMessage.assistant("[Generated Audio]")
                    msg.metadata = MessageMetadata(
                        assetId: response.assetId,
                        type: "audio",
                        model: selectedModel.rawValue,
                        audioBase64: audioBase64
                    )
                    messages.append(msg)
                    
                } else if let text = response.response {
                    // Text response
                    let assistantMessage = ChatMessage.assistant(text)
                    messages.append(assistantMessage)
                }
                
                // Log vehicle RAG usage
                if response.vehiclesFound == true {
                    print("🚗 Vehicle RAG context was used")
                }
                
            } else {
                errorMessage = "AI response was unsuccessful. Please try again."
            }
            
        } catch {
            print("❌ [ChatViewModel] Error: \(error)")
            errorMessage = "Failed to get response: \(error.localizedDescription)"
            
            // Add error as system message
            messages.append(ChatMessage.system("Sorry, I encountered an error. Please try again."))
        }
        
        isGenerating = false
        
        // Auto-save session after each exchange
        autoSaveSession()
    }
    
    /// Clear chat and start fresh
    func clearChat() {
        // Save current session before clearing if it has content
        if messages.count > 1 {  // More than just system message
            Task {
                await saveCurrentSession()
            }
        }
        
        messages = []
        resetSession()
        messages.append(ChatMessage.system("Chat cleared. Start a new conversation!"))
    }
    
    /// Update memory tier for a message
    func updateMemoryTier(for messageId: String, tiers: MemoryTiers) {
        if let index = messages.firstIndex(where: { $0.id == messageId }) {
            messages[index].memoryTiers = tiers
            print("[HMLR] Updated tiers for \(messageId): ST=\(tiers.st), LT=\(tiers.lt), RF=\(tiers.rf)")
        }
    }
    
    // MARK: - Session Persistence
    
    /// Save current session to Firestore
    func saveCurrentSession() async {
        guard !userId.isEmpty, messages.count > 1 else { return }
        
        await historyService.saveSession(
            userId: userId,
            sessionId: sessionId,
            messages: messages,
            model: selectedModel.rawValue
        )
    }
    
    /// Load a previous chat session
    func loadSession(_ loadSessionId: String) {
        Task {
            // Save current session first
            if messages.count > 1 {
                await saveCurrentSession()
            }
            
            // Load the requested session
            self.sessionId = loadSessionId
            let loadedMessages = await historyService.loadMessages(
                userId: userId,
                sessionId: loadSessionId
            )
            
            if loadedMessages.isEmpty {
                messages = [ChatMessage.system("Session loaded (no messages found)")]
            } else {
                messages = loadedMessages
            }
            
            print("📜 Loaded session: \(loadSessionId) with \(messages.count) messages")
        }
    }
    
    /// Set user ID for session persistence
    func setUserId(_ id: String) {
        userId = id
    }
    
    // MARK: - Private Methods
    
    private var userId: String = ""
    private let historyService = ChatHistoryService()
    
    private func resetSession() {
        sessionId = "session-\(Int(Date().timeIntervalSince1970 * 1000))"
    }
    
    /// Auto-save session after receiving a response
    private func autoSaveSession() {
        guard !userId.isEmpty, messages.count > 2 else { return }
        
        Task {
            await historyService.saveSession(
                userId: userId,
                sessionId: sessionId,
                messages: messages,
                model: selectedModel.rawValue
            )
        }
    }
}

