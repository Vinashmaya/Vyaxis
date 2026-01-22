//
//  SettingsView.swift
//  Axel
//
//  Application settings and model configuration
//

import SwiftUI

struct SettingsView: View {
    @Binding var config: ModelConfig
    let selectedModel: AIModel
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authService: AuthService
    @State private var showCacheAlert = false
    
    var body: some View {
        NavigationStack {
            List {
                // MARK: - User Profile
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "person.circle.fill")
                            .font(.largeTitle)
                            .foregroundColor(Color(hex: "6366f1"))
                        
                        VStack(alignment: .leading) {
                            Text(authService.currentUser?.email ?? "Guest User")
                                .font(.headline)
                            Text("ID: \(authService.currentUser?.uid.prefix(8) ?? "N/A")...")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text("Account")
                }
                
                // MARK: - Model Configuration
                Section {
                    switch selectedModel {
                    case .imagen4:
                        ImagenOptionsSection(config: $config)
                    case .veo31:
                        VeoOptionsSection(config: $config)
                    case .axelvision:
                        AxelVisionOptionsSection(config: $config)
                    case .walkaround:
                        WalkaroundOptionsSection(config: $config)
                    default:
                        TextModelOptionsSection(config: $config)
                    }
                } header: {
                    Text("Active Model: \(selectedModel.displayName)")
                }
                
                // MARK: - App Storage
                Section {
                    Button(role: .destructive, action: {
                        clearCache()
                    }) {
                        HStack {
                            Text("Clear Thumbnail Cache")
                            Spacer()
                            Image(systemName: "trash")
                        }
                    }
                } header: {
                    Text("Storage")
                } footer: {
                    Text("Clearing cache releases disk space but thumbnails will need to reload.")
                }
                
                // MARK: - About
                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0 (Beta)")
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("About")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Cache Cleared", isPresented: $showCacheAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("All cached thumbnails have been removed.")
            }
        }
    }
    
    private func clearCache() {
        Task {
            await ThumbnailCacheService.shared.clearCache()
            HapticManager.shared.notification(type: .success)
            await MainActor.run {
                showCacheAlert = true
            }
        }
    }
}

// MARK: - Subviews (Keep existing logic)

struct TextModelOptionsSection: View {
    @Binding var config: ModelConfig
    
    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("Temperature")
                Spacer()
                Text(String(format: "%.1f", config.temperature))
                    .foregroundColor(.secondary)
            }
            Slider(value: $config.temperature, in: 0...2, step: 0.1)
                .tint(Color(hex: "6366f1"))
        }
        
        VStack(alignment: .leading) {
            HStack {
                Text("Max Tokens")
                Spacer()
                Text("\(config.maxTokens)")
                    .foregroundColor(.secondary)
            }
            Slider(value: Binding(
                get: { Double(config.maxTokens) },
                set: { config.maxTokens = Int($0) }
            ), in: 256...8192, step: 256)
                .tint(Color(hex: "6366f1"))
        }
        
        Text("Temperature: Lower = focused, higher = creative")
            .font(.caption)
            .foregroundColor(.secondary)
    }
}

struct ImagenOptionsSection: View {
    @Binding var config: ModelConfig
    let aspectRatios = ["1:1", "16:9", "9:16", "4:3", "3:4"]
    
    var body: some View {
        Picker("Aspect Ratio", selection: $config.aspectRatio) {
            ForEach(aspectRatios, id: \.self) { ratio in
                Text(ratio).tag(ratio)
            }
        }
        .pickerStyle(.menu)
        
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 20) {
                ForEach(aspectRatios.prefix(3), id: \.self) { ratio in
                    VStack {
                        AspectRatioPreview(ratio: ratio, isSelected: config.aspectRatio == ratio)
                        Text(ratio)
                            .font(.caption2)
                            .foregroundColor(config.aspectRatio == ratio ? Color(hex: "6366f1") : .secondary)
                    }
                    .onTapGesture {
                        config.aspectRatio = ratio
                    }
                }
            }
            .padding(.vertical, 8)
        }
    }
}

struct AspectRatioPreview: View {
    let ratio: String
    let isSelected: Bool
    
    var body: some View {
        let (w, h) = parseRatio(ratio)
        RoundedRectangle(cornerRadius: 4)
            .stroke(isSelected ? Color(hex: "6366f1") : Color.gray, lineWidth: isSelected ? 2 : 1)
            .frame(width: CGFloat(w) * 8, height: CGFloat(h) * 8)
    }
    
    private func parseRatio(_ ratio: String) -> (Int, Int) {
        let parts = ratio.split(separator: ":").compactMap { Int($0) }
        return parts.count == 2 ? (parts[0], parts[1]) : (1, 1)
    }
}

struct VeoOptionsSection: View {
    @Binding var config: ModelConfig
    let resolutions = ["480p", "720p", "1080p"]
    let aspectRatios = ["16:9", "9:16"]
    
    var body: some View {
        Picker("Resolution", selection: $config.resolution) {
            ForEach(resolutions, id: \.self) { res in
                Text(res).tag(res)
            }
        }
        
        Picker("Aspect Ratio", selection: $config.aspectRatio) {
            ForEach(aspectRatios, id: \.self) { ratio in
                Text(ratio).tag(ratio)
            }
        }
        .onAppear {
            if config.aspectRatio == "1:1" { config.aspectRatio = "16:9" }
        }
        
        VStack(alignment: .leading, spacing: 4) {
            Text("Veo 3.1 Features: Native audio, Physics motion, Cinematic camera.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct AxelVisionOptionsSection: View {
    @Binding var config: ModelConfig
    let audiences = ["Elementary", "High School", "College", "Expert"]
    let aesthetics = ["Default", "Minimalist", "Realistic", "Cartoon", "Vintage", "Futuristic"]
    let languages = ["English", "Spanish", "French", "German", "Japanese", "Chinese"]
    
    var body: some View {
        Picker("Target Audience", selection: $config.audience) {
            ForEach(audiences, id: \.self) { level in
                Text(level).tag(level)
            }
        }
        
        Picker("Aesthetic", selection: $config.aesthetic) {
            ForEach(aesthetics, id: \.self) { style in
                Text(style).tag(style)
            }
        }
        
        Picker("Language", selection: $config.language) {
            ForEach(languages, id: \.self) { lang in
                Text(lang).tag(lang)
            }
        }
    }
}

import PhotosUI

struct WalkaroundOptionsSection: View {
    @Binding var config: ModelConfig
    @State private var selectedItems: [PhotosPickerItem] = []
    let cameraStyles = ["cinematic", "showroom", "dramatic"]
    
    var body: some View {
        Picker("Camera Style", selection: $config.cameraStyle) {
            ForEach(cameraStyles, id: \.self) { style in
                Text(style.capitalized).tag(style)
            }
        }
        .pickerStyle(.segmented)
        
        PhotosPicker(
            selection: $selectedItems,
            maxSelectionCount: 10,
            matching: .images
        ) {
            HStack {
                Text("Reference Photos")
                Spacer()
                Text("\(selectedItems.count) selected")
                    .foregroundColor(.secondary)
                Image(systemName: "chevron.right")
                    .foregroundColor(Color(hex: "6366f1"))
            }
        }
        .onChange(of: selectedItems) {
            Task {
                var loaded: [Data] = []
                for item in selectedItems {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        loaded.append(data)
                    }
                }
                DispatchQueue.main.async { config.referenceImages = loaded }
            }
        }
    }
}

// Keep ModelConfig struct here or moving to a shared model file is better, but this file had it
struct ModelConfig {
    var temperature: Double = 0.7
    var maxTokens: Int = 2048
    var aspectRatio: String = "1:1"
    var resolution: String = "720p"
    var audience: String = "High School"
    var aesthetic: String = "Default"
    var language: String = "English"
    var cameraStyle: String = "cinematic"
    var referenceImages: [Data] = []
}
