//
//  GeminiLiveService.swift
//  Axel
//
//  Real-time audio translation using Gemini Multimodal Live API
//  Ports logic from Veeelox/geminiLive.ts
//

import Foundation
import AVFoundation

protocol GeminiLiveDelegate: AnyObject {
    func onConnected()
    func onDisconnected()
    func onTranscription(text: String, isUser: Bool)
    func onAudioOutput(data: Data)
    func onError(error: Error)
}

class GeminiLiveService: NSObject {
    static let shared = GeminiLiveService()
    
    weak var delegate: GeminiLiveDelegate?
    
    private var webSocketTask: URLSessionWebSocketTask?
    private let apiKey = "AIzaSyCEhRow26CsSDWP0zzPGORpsDQVcKksFMU" // Production Key from GoogleService-Info.plist
    private let modelName = "gemini-2.5-flash-native-audio-preview-12-2025"
    private let host = "generativelanguage.googleapis.com"
    
    private var isConnected = false
    
    // Audio Glossary from Veeelox
    private let automotiveGlossary = """
    CRITICAL AUTOMOTIVE GLOSSARY & TRANSLATION RULES:
    Use "Concept Mapping" to translate the meaning, not the literal words.
    
    1. Dealership Operations:
    - "Up" -> New Prospective Customer
    - "Be-Back" -> Returning Potential Buyer
    - "T.O." / "Turn Over" -> Manager Intervention / Hand-off
    - "Demo" -> Test Drive / Vehicle Showcase
    - "Desk" / "Tower" -> Sales Management Desk
    
    2. Finance & Insurance (F&I):
    - "Money Factor" -> Lease Interest Rate
    - "Residual Value" -> Future Resale Value
    - "Negative Equity" / "Upside Down" -> Debt exceeding value
    - "Gap Insurance" -> Total Loss Shortfall Insurance
    - "TT&L" -> Registration Fees and Taxes
    """
    
    func connect(sourceLang: String, targetLang: String) {
        let urlString = "wss://\(host)/ws/google.ai.generativelanguage.v1alpha.GenerativeService.BidiGenerateContent?key=\(apiKey)"
        guard let url = URL(string: urlString) else { return }
        
        let session = URLSession(configuration: .default)
        webSocketTask = session.webSocketTask(with: url)
        webSocketTask?.resume()
        
        isConnected = true
        print("WebSocket Connected via URLSession")
        delegate?.onConnected()
        
        // Start listening
        receiveMessage()
        
        // Send initial setup configuration
        sendSetupMessage(sourceLang: sourceLang, targetLang: targetLang)
    }
    
    func disconnect() {
        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        isConnected = false
        delegate?.onDisconnected()
    }
    
    func sendAudio(pcmData: Data) {
        guard isConnected else { return }
        
        // Construct RealtimeInput message
        // JSON structure: { "realtime_input": { "media_chunks": [ { "mime_type": "audio/pcm", "data": "BASE64..." } ] } }
        
        let base64Audio = pcmData.base64EncodedString()
        
        let message: [String: Any] = [
            "realtime_input": [
                "media_chunks": [
                    [
                        "mime_type": "audio/pcm",
                        "data": base64Audio
                    ]
                ]
            ]
        ]
        
        sendJSON(message)
    }
    
    private func sendSetupMessage(sourceLang: String, targetLang: String) {
        let systemInstruction = """
        You are a real-time voice translator for automotive sales conversations.
        
        LANGUAGES:
        - Detect if speaker is using \(sourceLang) or \(targetLang)
        - If \(sourceLang) is spoken, translate to \(targetLang)
        - If \(targetLang) is spoken, translate to \(sourceLang)
        
        \(automotiveGlossary)
        
        RULES:
        - Translate immediately as speech is detected
        - Keep translations concise and natural
        - No introductions or explanations
        - Pure translation output only
        - Maintain a professional, friendly tone
        """
        
        let setup: [String: Any] = [
            "setup": [
                "model": "models/\(modelName)",
                "generation_config": [
                    "response_modalities": ["AUDIO", "TEXT"],
                    "speech_config": [
                        "voice_config": [
                            "prebuilt_voice_config": [
                                "voice_name": "Puck"
                            ]
                        ]
                    ]
                ],
                "tools": [],
                "system_instruction": [
                    "parts": [
                        ["text": systemInstruction]
                    ]
                ]
            ]
        ]
        
        sendJSON(setup)
    }
    
    private func sendJSON(_ json: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: json),
              let jsonString = String(data: data, encoding: .utf8) else { return }
        
        let message = URLSessionWebSocketTask.Message.string(jsonString)
        webSocketTask?.send(message) { error in
            if let error = error {
                print("WebSocket Send Error: \(error)")
            }
        }
    }
    
    private func receiveMessage() {
        webSocketTask?.receive { [weak self] result in
            guard let self = self else { return }
            
            switch result {
                print("WebSocket Connection Failed: \(error.localizedDescription)")
                self.delegate?.onError(error: error)
                self.disconnect()
            case .success(let message):
                switch message {
                case .string(let text):
                    self.handleServerMessage(jsonString: text)
                case .data(let data):
                    print("Received binary data (unexpected): \(data.count) bytes")
                @unknown default:
                    break
                }
                
                // Continue listening loop
                if self.isConnected {
                    self.receiveMessage()
                }
            }
        }
    }
    
    private func handleServerMessage(jsonString: String) {
        guard let data = jsonString.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        
        // Handle serverContent
        if let serverContent = json["serverContent"] as? [String: Any],
           let modelTurn = serverContent["modelTurn"] as? [String: Any],
           let parts = modelTurn["parts"] as? [[String: Any]] {
            
            // 1. Text Output
            for part in parts {
                if let text = part["text"] as? String, !text.isEmpty {
                    DispatchQueue.main.async {
                        self.delegate?.onTranscription(text: text, isUser: false)
                    }
                }
            }
            
            // 2. Audio Output
            for part in parts {
                if let inlineData = part["inlineData"] as? [String: Any],
                   let base64Audio = inlineData["data"] as? String,
                   let audioData = Data(base64Encoded: base64Audio) {
                    
                    DispatchQueue.main.async {
                        self.delegate?.onAudioOutput(data: audioData)
                    }
                }
            }
        }
    }
}
