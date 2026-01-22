//
//  CloudFunctionService.swift
//  Axel
//
//  Service for calling Firebase Cloud Functions
//

import Foundation
import FirebaseFunctions

/// Response from the onChat Cloud Function
struct ChatResponse: Codable {
    let success: Bool
    let response: String?
    let imageBase64: String?
    let videoUrl: String?
    let audioBase64: String?
    let assetId: String?
    let vehiclesFound: Bool?
}

/// Service for calling Firebase Cloud Functions
class CloudFunctionService {
    
    private let functions = Functions.functions()
    
    init() {
        // Optionally use emulator for local development
        // functions.useEmulator(withHost: "localhost", port: 5001)
    }
    
    /// Call the onChat Cloud Function
    /// - Parameters:
    ///   - message: User's message
    ///   - sessionId: Chat session ID
    ///   - history: Recent chat history
    ///   - config: AI configuration
    /// - Returns: ChatResponse with AI response
    func callOnChat(
        message: String,
        sessionId: String,
        history: [[String: String]],
        config: ChatConfig
    ) async throws -> ChatResponse {
        
        print("📤 [CloudFunction] Calling onChat...")
        print("   - Message: \(message.prefix(50))...")
        print("   - Model: \(config.model)")
        print("   - Session: \(sessionId)")
        
        // Build request payload
        var payload: [String: Any] = [
            "message": message,
            "sessionId": sessionId,
            "history": history,
            "config": [
                "model": config.model,
                "temperature": config.temperature,
                "maxOutputTokens": config.maxOutputTokens
            ]
        ]
        
        // Add optional config values
        if let systemInstruction = config.systemInstruction {
            var configDict = payload["config"] as! [String: Any]
            configDict["systemInstruction"] = systemInstruction
            payload["config"] = configDict
        }
        
        if let aspectRatio = config.aspectRatio {
            var configDict = payload["config"] as! [String: Any]
            configDict["aspectRatio"] = aspectRatio
            payload["config"] = configDict
        }
        
        if let resolution = config.resolution {
            var configDict = payload["config"] as! [String: Any]
            configDict["resolution"] = resolution
            payload["config"] = configDict
        }
        
        if let referenceImages = config.referenceImages {
            var configDict = payload["config"] as! [String: Any]
            configDict["referenceImages"] = referenceImages
            payload["config"] = configDict
        }
        
        // Set timeout based on model type
        // Video generation can take 2-5 minutes
        let isVideoModel = config.model.contains("veo") || config.model == "walkaround"
        let timeout: TimeInterval = isVideoModel ? 300 : 60  // 5 min for video, 1 min default
        
        print("   - Timeout: \(Int(timeout))s")
        
        do {
            // Create callable with custom timeout for video models
            let callable = functions.httpsCallable("onChat")
            callable.timeoutInterval = timeout
            let result = try await callable.call(payload)
            
            guard let data = result.data as? [String: Any] else {
                throw NSError(domain: "CloudFunctionService", code: -1, 
                            userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])
            }
            
            print("📥 [CloudFunction] Response received")
            
            // Parse response
            let success = data["success"] as? Bool ?? false
            let response = data["response"] as? String
            let imageBase64 = data["imageBase64"] as? String
            let videoUrl = data["videoUrl"] as? String
            let audioBase64 = data["audioBase64"] as? String
            let assetId = data["assetId"] as? String
            let vehiclesFound = data["vehiclesFound"] as? Bool
            
            if success {
                print("✅ [CloudFunction] Success")
                if let _ = imageBase64 { print("   - Contains image") }
                if let _ = videoUrl { print("   - Contains video URL") }
                if let _ = audioBase64 { print("   - Contains audio") }
            } else {
                print("⚠️ [CloudFunction] Response marked as not successful")
            }
            
            return ChatResponse(
                success: success,
                response: response,
                imageBase64: imageBase64,
                videoUrl: videoUrl,
                audioBase64: audioBase64,
                assetId: assetId,
                vehiclesFound: vehiclesFound
            )
            
        } catch {
            print("❌ [CloudFunction] Error: \(error.localizedDescription)")
            throw error
        }
    }
}
