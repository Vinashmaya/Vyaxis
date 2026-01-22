//
//  TranslationService.swift
//  Axel
//
//  Service for text translation using Gemini API
//  Ports logic from Veeelox/gemini.ts
//

import Foundation
import FirebaseFunctions
import Combine

struct TranslationResult: Codable {
    let translatedText: String
    let detectedLanguage: String?
}

class TranslationService: ObservableObject {
    static let shared = TranslationService()
    static let fallback = TranslationService(model: "gemini-1.5-flash")
    
    private lazy var functions = Functions.functions()
    
    // Direct API key usage for MVP/Demo parity with Veeelox
    // In production, this should use Firebase Functions or a secure backend proxy
    private let apiKey = "AIzaSyCEhRow26CsSDWP0zzPGORpsDQVcKksFMU"
    private let modelName: String
    
    @Published var isTranslating = false
    @Published var lastError: String?
    
    private init(model: String = "gemini-3-pro-preview") {
        self.modelName = model
    }
    
    func translate(text: String, targetLang: String, imageBase64: String? = nil) async throws -> TranslationResult {
        await MainActor.run { isTranslating = true; lastError = nil }
        
        defer {
            Task { await MainActor.run { isTranslating = false } }
        }
        
        let promptText: String
        var requestBody: [String: Any] = [:]
        
        if let imageBase64 = imageBase64 {
            // Multimodal Request
            promptText = """
                You are a professional translator and formatter.
                Task: Analyze the provided IMAGE and translate the text within it to \(targetLang).
                
                Rules:
                1. Extract the text from the image visual context.
                2. Preserve the VISUAL structure (headings, lists, layout) using Markdown.
                3. OUTPUT the translation in **Markdown format**.
                4. Ignore UI chrome or irrelevant background noise, focus on the main content.
            """
            
            requestBody = [
                "contents": [
                    [
                        "parts": [
                            ["text": promptText],
                            [
                                "inline_data": [
                                    "mime_type": "image/png",
                                    "data": imageBase64
                                ]
                            ]
                        ]
                    ]
                ]
            ]
        } else {
            // Text-only Request - Optimized for speed
            promptText = """
                Translate this to \(targetLang) formatted as Markdown. Keep meaning and tone.
                
                "\(text)"
            """
            
            requestBody = [
                "contents": [
                    [
                        "parts": [
                            ["text": promptText]
                        ]
                    ]
                ],
                "generationConfig": [
                    "temperature": 0.3,
                    "maxOutputTokens": 2048
                ]
            ]
        }
        
        // Construct API URL
        let urlString = "https://generativelanguage.googleapis.com/v1beta/models/\(modelName):generateContent?key=\(apiKey)"
        guard let url = URL(string: urlString) else {
            throw NSError(domain: "TranslationService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
            // Failed, try fallback if we aren't already on the fallback
            if modelName == "gemini-3-pro-preview" {
                 print("Gemini 3 Pro failed, falling back to Flash")
                 let fallbackService = TranslationService.fallback
                 return try await fallbackService.translate(text: text, targetLang: targetLang, imageBase64: imageBase64)
            }
            
            let errorMsg = String(data: data, encoding: .utf8) ?? "Unknown Error"
            throw NSError(domain: "TranslationService", code: -2, userInfo: [NSLocalizedDescriptionKey: "API Error: \(errorMsg)"])
        }
        
        // Parse Response
        // Structure: candidates[0].content.parts[0].text
        let json = try JSONDecoder().decode(GeminiResponse.self, from: data)
        
        if let text = json.candidates?.first?.content?.parts?.first?.text {
            return TranslationResult(translatedText: text, detectedLanguage: "auto")
        } else {
            throw NSError(domain: "TranslationService", code: -3, userInfo: [NSLocalizedDescriptionKey: "Empty response from API"])
        }
    }
}

// MARK: - API Response Models

struct GeminiResponse: Codable {
    let candidates: [GeminiCandidate]?
}

struct GeminiCandidate: Codable {
    let content: GeminiContent?
}

struct GeminiContent: Codable {
    let parts: [GeminiPart]?
}

struct GeminiPart: Codable {
    let text: String?
}
