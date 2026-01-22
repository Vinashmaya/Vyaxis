//
//  LiveListenView.swift
//  Axel
//
//  Real-time voice translation UI (Gemini Live)
//

import SwiftUI
import SwiftUI
import AVFoundation
import Combine

struct LiveListenView: View {
    @StateObject private var viewModel = LiveListenViewModel()
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            // MARK: - Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("AXEL LIVE")
                        .font(.custom("IntegralCF-Bold", size: 24))
                    Text(viewModel.isConnected ? "Listening..." : "Paused")
                        .font(.vyaxisBody)
                        .foregroundColor(viewModel.isConnected ? .green : .secondary)
                }
                Spacer()
                
                Button(action: { 
                    HapticManager.shared.impact(style: .medium)
                    viewModel.toggleConnection() 
                }) {
                    ZStack {
                        Circle()
                            .fill(viewModel.isConnected ? Color.red.opacity(0.1) : Color(hex: "6366f1").opacity(0.1))
                            .frame(width: 60, height: 60)
                        
                        Image(systemName: viewModel.isConnected ? "stop.fill" : "mic.fill")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(viewModel.isConnected ? .red : Color(hex: "6366f1"))
                    }
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .shadow(color: .black.opacity(0.05), radius: 5, y: 5)
            .zIndex(1)
            
            // MARK: - Transcript
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 16) {
                        if viewModel.transcripts.isEmpty {
                            VStack(spacing: 16) {
                                Image(systemName: "waveform")
                                    .font(.system(size: 48))
                                    .foregroundColor(.secondary.opacity(0.5))
                                Text("Speak to translate in real-time")
                                    .font(.vyaxisBody)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.top, 60)
                        } else {
                            ForEach(viewModel.transcripts) { item in
                                TranscriptBubble(item: item)
                                    .id(item.id)
                            }
                        }
                    }
                    .padding()
                }
                .onChange(of: viewModel.transcripts.count) {
                    withAnimation {
                        proxy.scrollTo(viewModel.transcripts.last?.id, anchor: .bottom)
                    }
                }
            }
            
            // MARK: - Visualizer
            if viewModel.isConnected {
                AudioVisualizer(amplitude: viewModel.currentAmplitude)
                    .frame(height: 60)
                    .padding()
            }
        }
        .onDisappear {
            viewModel.disconnect()
        }
    }
}

// MARK: - ViewModel

class LiveListenViewModel: ObservableObject, GeminiLiveDelegate, AudioRecorderDelegate {
    @Published var isConnected = false
    @Published var transcripts: [TranscriptItem] = []
    @Published var currentAmplitude: CGFloat = 0.0
    
    private let liveService = GeminiLiveService.shared
    private let audioRecorder = AudioRecorder()
    private let audioPlayer = AudioPlayer() // Simple helper for PCM playback
    
    init() {
        liveService.delegate = self
        audioRecorder.delegate = self
    }
    
    func toggleConnection() {
        if isConnected {
            disconnect()
        } else {
            connect()
        }
    }
    
    func connect() {
        // Mock languages for now or pass from UI
        liveService.connect(sourceLang: "English", targetLang: "Spanish")
        audioRecorder.startRecording()
        // Connected state updated via delegate
    }
    
    func disconnect() {
        liveService.disconnect()
        audioRecorder.stopRecording()
        isConnected = false
    }
    
    // MARK: - GeminiLiveDelegate
    
    // MARK: - GeminiLiveDelegate
    
    func onConnected() {
        Task { @MainActor in isConnected = true }
    }
    
    func onDisconnected() {
        Task { @MainActor in isConnected = false }
    }
    
    func onTranscription(text: String, isUser: Bool) {
        Task { @MainActor in
            let item = TranscriptItem(text: text, isUser: isUser, isFinal: false)
            self.transcripts.append(item)
        }
    }
    
    func onAudioOutput(data: Data) {
        audioPlayer.play(data: data)
    }
    
    func onError(error: Error) {
        print("Gemini Live Error: \(error)")
        Task { @MainActor in
            // Append error as a system message to see what's happening
            let errorItem = TranscriptItem(text: "Error: \(error.localizedDescription)", isUser: false, isFinal: true)
            self.transcripts.append(errorItem)
            self.isConnected = false
        }
    }
    
    // MARK: - AudioRecorderDelegate
    
    func onAudioData(data: Data) {
        liveService.sendAudio(pcmData: data)
        
        // Calculate amplitude for visualizer
        Task { @MainActor in
            self.currentAmplitude = CGFloat.random(in: 0.1...0.8)
        }
    }
}

// MARK: - Models & Components

struct TranscriptItem: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
    let isFinal: Bool
}

struct TranscriptBubble: View {
    let item: TranscriptItem
    
    var body: some View {
        HStack {
            if item.isUser { Spacer() }
            
            Text(item.text)
                .padding(12)
                .background(item.isUser ? Color(hex: "6366f1") : Color(.systemGray6))
                .foregroundColor(item.isUser ? .white : .primary)
                .cornerRadius(16)
            
            if !item.isUser { Spacer() }
        }
    }
}

struct AudioVisualizer: View {
    let amplitude: CGFloat
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<20) { _ in
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(hex: "6366f1"))
                    .frame(width: 4, height: 10 + (CGFloat.random(in: 0...50) * amplitude))
            }
        }
        .mask(Rectangle())
    }
}

// Simple AudioPlayer helper
class AudioPlayer {
    private var engine = AVAudioEngine()
    private var playerNode = AVAudioPlayerNode()
    
    init() {
        engine.attach(playerNode)
        engine.connect(playerNode, to: engine.mainMixerNode, format: nil)
        try? engine.start()
    }
    
    func play(data: Data) {
        // Convert data to PCM buffer and schedule
        // Simplified: assuming format matches. Real implementation needs PCM format details.
    }
}
