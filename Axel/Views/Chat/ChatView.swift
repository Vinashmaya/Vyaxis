//
//  ChatView.swift
//  Vyaxis
//
//  Main Chat Playground view with history sidebar
//

import SwiftUI
import FirebaseFirestore
import UIKit

struct ChatView: View {
    @EnvironmentObject var authService: AuthService
    @StateObject private var viewModel = ChatViewModel()
    @StateObject private var personaService = PersonaService()
    @State private var showModelPicker = false
    @State private var showSettings = false
    @State private var showHistory = false
    @State private var showPersonaPicker = false
    
    private let haptics = HapticManager.shared
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Model selector bar
                ModelSelectorBar(
                    selectedModel: $viewModel.selectedModel,
                    showPicker: $showModelPicker
                )
                
                // Persona selector bar (for text models only)
                if !viewModel.selectedModel.isMediaModel {
                    PersonaSelectorBar(
                        personas: personaService.personas,
                        selectedPersonaId: $personaService.selectedPersonaId,
                        showPicker: $showPersonaPicker
                    )
                }
                
                // Chat messages
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(viewModel.messages) { message in
                                MessageBubble(
                                    message: message,
                                    onTierUpdate: { tiers in
                                        viewModel.updateMemoryTier(for: message.id, tiers: tiers)
                                    }
                                )
                                .id(message.id)
                            }
                            
                            // Loading indicator
                            if viewModel.isGenerating {
                                HStack {
                                    TypingIndicator()
                                    Spacer()
                                    Button(action: {
                                        viewModel.isGenerating = false
                                        viewModel.errorMessage = "Generation cancelled."
                                    }) {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .padding(.horizontal)
                                .id("loading")
                            }
                        }
                        .padding()
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: viewModel.messages.count) {
                        withAnimation {
                            proxy.scrollTo(viewModel.messages.last?.id ?? "loading", anchor: .bottom)
                        }
                    }
                }
                
                // Error message
                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding(.horizontal)
                        .padding(.bottom, 4)
                }
                
                // Input bar
                if viewModel.selectedModel == .walkaround {
                    WalkaroundInputBar(
                        text: $viewModel.inputText,
                        config: $viewModel.modelConfig,
                        isGenerating: viewModel.isGenerating,
                        onSend: {
                            Task {
                                await viewModel.sendMessage()
                            }
                        }
                    )
                } else {
                    ChatInputBar(
                        text: $viewModel.inputText,
                        isGenerating: viewModel.isGenerating,
                        onSend: {
                            Task {
                                await viewModel.sendMessage()
                            }
                        }
                    )
                }
            }
            .navigationTitle("Chat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 12) {
                        // History button
                        Button(action: { 
                            HapticManager.shared.impact(style: .light)
                            showHistory.toggle() 
                        }) {
                            Image(systemName: "clock.arrow.circlepath")
                                .foregroundColor(Color(hex: "6366f1"))
                        }
                        
                        // New chat button
                        Button(action: { viewModel.clearChat() }) {
                            Image(systemName: "square.and.pencil")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { showSettings.toggle() }) {
                        Image(systemName: "slider.horizontal.3")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView(
                    config: $viewModel.modelConfig,
                    selectedModel: viewModel.selectedModel
                )
                .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showModelPicker) {
                ModelPickerSheet(selectedModel: $viewModel.selectedModel)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showHistory) {
                ChatHistorySheet(
                    userId: authService.currentUser?.uid ?? "",
                    onSelectSession: { sessionId in
                        viewModel.loadSession(sessionId)
                        showHistory = false
                    }
                )
                .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showPersonaPicker) {
                PersonaPickerSheet(
                    personas: personaService.personas,
                    selectedId: $personaService.selectedPersonaId
                )
                .presentationDetents([.medium])
            }
            .onAppear {
                // Set userId for session persistence
                if let userId = authService.currentUser?.uid {
                    viewModel.setUserId(userId)
                    personaService.startListening(userId: userId)
                    // Seed default personas if first time
                    Task {
                        await personaService.seedDefaultPersonasIfNeeded(userId: userId)
                    }
                }
                // Pass persona prompt to view model
                viewModel.personaPrompt = personaService.selectedPersona?.prompt
            }
            .onDisappear {
                personaService.stopListening()
            }
            .onChange(of: personaService.selectedPersonaId) {
                viewModel.personaPrompt = personaService.selectedPersona?.prompt
            }
        }
    }
}

// MARK: - Chat History Sheet

struct ChatHistorySheet: View {
    let userId: String
    let onSelectSession: (String) -> Void
    @Environment(\.dismiss) var dismiss
    @StateObject private var historyService = ChatHistoryService()
    @State private var sessionToRename: ChatSession?
    @State private var renameText = ""
    @State private var showRenameAlert = false
    @State private var sessionToShare: String?
    
    var body: some View {
        NavigationStack {
            Group {
                if historyService.isLoading {
                    VStack(spacing: 16) {
                        Spacer()
                        ProgressView()
                        Text("Loading history...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                } else if historyService.sessions.isEmpty {
                    VStack(spacing: 20) {
                        Spacer()
                        Image(systemName: "bubble.left.and.bubble.right")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        
                        Text("No Chat History")
                            .font(.vyaxisBrand(size: 18))
                        
                        Text("Your conversations will appear here")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                } else {
                    List {
                        ForEach(historyService.sessions) { session in
                            Button {
                                onSelectSession(session.id)
                            } label: {
                                ChatHistoryRow(session: session)
                            }
                            .buttonStyle(.plain) // Standard row appearance
                            .contextMenu {
                                Button {
                                    sessionToRename = session
                                    renameText = session.title
                                    showRenameAlert = true
                                } label: {
                                    Label("Rename", systemImage: "pencil")
                                }
                                
                                Button {
                                    sessionToShare = session.id
                                } label: {
                                    Label("Share", systemImage: "square.and.arrow.up")
                                }
                                
                                Divider()
                                
                                Button(role: .destructive) {
                                    Task {
                                        await historyService.deleteSession(userId: userId, sessionId: session.id)
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    Task {
                                        await historyService.deleteSession(userId: userId, sessionId: session.id)
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 2) {
                        Text("History")
                            .font(.headline)
                        // DEBUG: Show userId being queried
                        Text("ID: \(userId.prefix(12))...")
                            .font(.caption2)
                            .foregroundColor(.orange)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                historyService.startListening(userId: userId)
            }
            .onDisappear {
                historyService.stopListening()
            }
            .alert("Rename Chat", isPresented: $showRenameAlert) {
                TextField("Chat name", text: $renameText)
                Button("Cancel", role: .cancel) {}
                Button("Save") {
                    if let session = sessionToRename {
                        Task {
                            await historyService.renameSession(
                                userId: userId,
                                sessionId: session.id,
                                newTitle: renameText
                            )
                        }
                    }
                }
            }
            .sheet(isPresented: Binding(
                get: { sessionToShare != nil },
                set: { if !$0 { sessionToShare = nil } }
            )) {
                if let sessionId = sessionToShare {
                    ShareSessionSheet(userId: userId, sessionId: sessionId)
                }
            }
        }
    }
}

struct ChatHistoryRow: View {
    let session: ChatSession
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Thumbnail
            if let metadata = session.lastMessageMetadata,
               (metadata.type == "image" || metadata.type == "video") {
                SessionThumbnailView(metadata: metadata)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(session.title)
                        .font(.vyaxisDemiBold(size: 14))
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text(session.timeAgo)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Text(session.preview)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                
                HStack(spacing: 8) {
                    Label(session.model, systemImage: "cpu")
                        .font(.caption2)
                        .foregroundColor(Color(hex: "6366f1"))
                    
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    Text("\(session.messageCount) messages")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle()) // Ensures entire row is tappable
    }
}

// MARK: - Session Thumbnail

struct SessionThumbnailView: View {
    let metadata: MessageMetadata
    @EnvironmentObject var authService: AuthService
    @State private var thumbnail: UIImage?
    
    private let db = Firestore.firestore(database: "bronze-heron")
    
    var body: some View {
        Group {
            if let image = thumbnail {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 50, height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                    .overlay(
                        Group {
                            if metadata.type == "video" {
                                Image(systemName: "play.circle.fill")
                                    .font(.caption)
                                    .foregroundColor(.white)
                                    .shadow(radius: 2)
                            }
                        }
                    )
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.systemGray6))
                    .frame(width: 50, height: 50)
                    .overlay(
                        ProgressView()
                            .scaleEffect(0.7)
                    )
            }
        }
        .task {
            await loadThumbnail()
        }
    }
    
    private func loadThumbnail() async {
        // 1. Resolve URL if needed
        var urlString: String?
        
        // Priority: Metadata Thumbnail -> Metadata Video/Image URL -> Fetch from Firestore
        
        // Check Metadata Thumbnails first (if available)
        if let thumbs = metadata.thumbnails {
            if metadata.type == "video" {
                urlString = thumbs["poster_small"] ?? thumbs["poster_large"]
            } else {
                urlString = thumbs["small"] ?? thumbs["medium"]
            }
        }
        
        // Fallback to video/image URL in metadata if no thumbnail
        if urlString == nil, let vidUrl = metadata.videoUrl {
            urlString = vidUrl
        }
        
        // If still no URL, fetch from Asset
        if urlString == nil, let assetId = metadata.assetId, let userId = authService.currentUser?.uid {
            do {
                let doc = try await db.collection("media")
                    .document(userId)
                    .collection("assets")
                    .document(assetId)
                    .getDocument()
                
                if let data = doc.data() {
                    // Check asset thumbnails
                    if let thumbs = data["thumbnails"] as? [String: String],
                       let thumbUrl = thumbs["small"] ?? thumbs["medium"] {
                        urlString = thumbUrl
                    } else if let url = data["url"] as? String {
                        urlString = url
                    }
                }
            } catch {
                print("⚠️ Thumbnail resolve failed: \(error)")
            }
        }
        
        // 2. Load from Cache Service
        if let validStr = urlString, let url = URL(string: validStr) {
            let type: ThumbnailCacheService.MediaType = (urlString?.hasSuffix(".mp4") == true) ? .video : .image
            
            if let image = await ThumbnailCacheService.shared.getThumbnail(for: url, type: type) {
                await MainActor.run {
                    withAnimation(.easeIn(duration: 0.2)) {
                        self.thumbnail = image
                    }
                }
            }
        }
    }
}

// MARK: - Model Selector Bar

struct ModelSelectorBar: View {
    @Binding var selectedModel: AIModel
    @Binding var showPicker: Bool
    
    
    var body: some View {
        Button(action: { 
            HapticManager.shared.selection()
            showPicker = true 
        }) {
            HStack {
                Image(systemName: selectedModel.icon)
                    .foregroundColor(Color(hex: "6366f1"))
                
                Text(selectedModel.displayName)
                    .font(.vyaxisDemiBold(size: 14))
                
                Image(systemName: "chevron.down")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                if selectedModel.isMediaModel {
                    Text("Media")
                        .font(.vyaxisDemiBold(size: 10))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(hex: "6366f1").opacity(0.2))
                        .foregroundColor(Color(hex: "6366f1"))
                        .cornerRadius(4)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            .background(Color(.systemBackground))
        }
        .buttonStyle(.plain)
        .overlay(Rectangle().frame(height: 1).foregroundColor(Color(.systemGray5)), alignment: .bottom)
    }
}

// MARK: - Persona Selector Bar

struct PersonaSelectorBar: View {
    let personas: [Persona]
    @Binding var selectedPersonaId: String?
    @Binding var showPicker: Bool
    
    var selectedPersona: Persona? {
        guard let id = selectedPersonaId else { return nil }
        return personas.first { $0.id == id }
    }
    
    var body: some View {
        Button(action: { showPicker = true }) {
            HStack {
                Image(systemName: "theatermasks.fill")
                    .foregroundColor(Color(hex: "8b5cf6"))
                
                Text(selectedPersona?.name ?? "Select Persona")
                    .font(.vyaxisDemiBold(size: 13))
                    .foregroundColor(selectedPersona != nil ? .primary : .secondary)
                
                Image(systemName: "chevron.down")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                if let persona = selectedPersona, persona.isDefault {
                    Text("Default")
                        .font(.vyaxisDemiBold(size: 9))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Color(hex: "8b5cf6").opacity(0.2))
                        .foregroundColor(Color(hex: "8b5cf6"))
                        .cornerRadius(4)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
            .background(Color(.secondarySystemBackground))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Persona Picker Sheet

struct PersonaPickerSheet: View {
    let personas: [Persona]
    @Binding var selectedId: String?
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                if personas.isEmpty {
                    ContentUnavailableView(
                        "No Personas",
                        systemImage: "theatermasks",
                        description: Text("Personas will be created automatically")
                    )
                } else {
                    ForEach(personas) { persona in
                        PersonaRow(
                            persona: persona,
                            isSelected: selectedId == persona.id
                        ) {
                            selectedId = persona.id
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle("Select Persona")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Persona Row

struct PersonaRow: View {
    let persona: Persona
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                Image(systemName: "theatermasks.fill")
                    .font(.title2)
                    .foregroundColor(Color(hex: "8b5cf6"))
                    .frame(width: 40, height: 40)
                    .background(Color(hex: "8b5cf6").opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(persona.name)
                            .font(.vyaxisDemiBold(size: 15))
                        
                        if persona.isDefault {
                            Text("Default")
                                .font(.vyaxisDemiBold(size: 9))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color(hex: "8b5cf6").opacity(0.2))
                                .foregroundColor(Color(hex: "8b5cf6"))
                                .cornerRadius(3)
                        }
                    }
                    
                    Text(persona.description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(Color(hex: "8b5cf6"))
                        .font(.title3)
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Model Picker Sheet

struct ModelPickerSheet: View {
    @Binding var selectedModel: AIModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("TEXT MODELS")
                        .font(.vyaxisDemiBold(size: 11))
                        .foregroundColor(.secondary)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
                
                Section {
                    ForEach([AIModel.gemini3Flash, .gemini3Pro, .gemini25Flash], id: \.self) { model in
                        ModelRow(model: model, isSelected: selectedModel == model) {
                            selectedModel = model
                            dismiss()
                        }
                    }
                }
                
                Section {
                    Text("MEDIA MODELS")
                        .font(.vyaxisDemiBold(size: 11))
                        .foregroundColor(.secondary)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
                
                Section {
                    ForEach([AIModel.imagen4, .veo31, .walkaround, .axelvision], id: \.self) { model in
                        ModelRow(model: model, isSelected: selectedModel == model) {
                            selectedModel = model
                            dismiss()
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Select Model")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct ModelRow: View {
    let model: AIModel
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack {
                Image(systemName: model.icon)
                    .foregroundColor(Color(hex: "6366f1"))
                    .frame(width: 24)
                
                Text(model.displayName)
                    .font(.vyaxisDemiBold(size: 14))
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark")
                    .foregroundColor(Color(hex: "6366f1"))
                }
            }
        }
        .foregroundColor(.primary)
    }
}

// MARK: - Chat Input Bar

struct ChatInputBar: View {
    @Binding var text: String
    let isGenerating: Bool
    let onSend: () -> Void
    
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            Divider()
            
            HStack(alignment: .bottom, spacing: 12) {
                // Text field
                TextField("Message...", text: $text, axis: .vertical)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color(.systemGray6))
                    .cornerRadius(24)
                    .lineLimit(1...5)
                    .focused($isFocused)
                    .submitLabel(.send)
                    .onSubmit {
                        if !text.isEmpty { 
                            HapticManager.shared.impact(style: .medium)
                            onSend() 
                        }
                    }
                
                // Keyboard dismiss button (only when focused)
                if isFocused {
                    Button(action: { isFocused = false }) {
                        Image(systemName: "keyboard.chevron.compact.down")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.secondary)
                            .frame(width: 36, height: 36)
                            .background(Color(.systemGray6))
                            .clipShape(Circle())
                    }
                }
                
                // Send button
                Button(action: {
                    HapticManager.shared.impact(style: .medium)
                    onSend()
                }) {
                    Image(systemName: isGenerating ? "stop.fill" : "arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle()
                                .fill(text.isEmpty && !isGenerating
                                      ? Color.gray
                                      : Color(hex: "6366f1"))
                        )
                }
                .disabled(text.isEmpty && !isGenerating)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(Color(.systemBackground))
        }
    }
}

// MARK: - Walkaround Input Bar

import PhotosUI

struct WalkaroundInputBar: View {
    @Binding var text: String
    @Binding var config: ModelConfig
    let isGenerating: Bool
    let onSend: () -> Void
    
    @State private var selectedItems: [PhotosPickerItem] = []
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            Divider()
            
            VStack(spacing: 12) {
                // Header & Add Photos
                HStack {
                    Text("Min 4. Photos Required")
                        .font(.vyaxisDemiBold(size: 10))
                        .foregroundColor(config.referenceImages.count >= 4 ? .green : .orange)
                    
                    Spacer()
                    
                    PhotosPicker(
                        selection: $selectedItems,
                        maxSelectionCount: 10,
                        matching: .images
                    ) {
                        HStack(spacing: 4) {
                            Image(systemName: "plus.circle.fill")
                            Text("Add Photos")
                        }
                        .font(.vyaxisDemiBold(size: 11))
                        .foregroundColor(Color(hex: "6366f1"))
                    }
                    .onChange(of: selectedItems) {
                        Task {
                            var loadedImages: [Data] = []
                            for item in selectedItems {
                                if let data = try? await item.loadTransferable(type: Data.self) {
                                    loadedImages.append(data)
                                }
                            }
                            DispatchQueue.main.async {
                                config.referenceImages = loadedImages
                            }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)
                
                // Photos ScrollView
                if !config.referenceImages.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Array(config.referenceImages.enumerated()), id: \.offset) { index, imageData in
                                if let uiImage = UIImage(data: imageData) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 60, height: 60)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                        )
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                } else {
                    HStack {
                        Image(systemName: "car.side")
                        Text("Upload Front, Left, Rear, Right photos")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                }
                
                // Context Input (replacing standard chat bar)
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Context (Optional)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            
                            Spacer()
                            
                            if isFocused {
                                Button("Done") { isFocused = false }
                                    .font(.caption2.weight(.bold))
                                    .foregroundColor(Color(hex: "6366f1"))
                            }
                        }
                        
                        TextField("Add details...", text: $text, axis: .vertical)
                            .font(.system(size: 13))
                            .padding(8)
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                            .lineLimit(2...4)
                            .focused($isFocused)
                    }
                    
                    // Main Generate Button
                    Button(action: onSend) {
                        VStack(spacing: 2) {
                            if isGenerating {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "video.badge.plus")
                                    .font(.system(size: 20))
                            }
                            Text("Generate")
                                .font(.vyaxisDemiBold(size: 10))
                        }
                        .foregroundColor(.white)
                        .frame(width: 64, height: 64)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(config.referenceImages.count >= 4 && !isGenerating
                                      ? Color(hex: "6366f1")
                                      : Color.gray)
                        )
                    }
                    .disabled(config.referenceImages.count < 4 || isGenerating)
                }
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
            .background(Color(.systemBackground))
        }
    }
}

// MARK: - Typing Indicator

struct TypingIndicator: View {
    @State private var animating = false
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(Color.gray)
                    .frame(width: 8, height: 8)
                    .scaleEffect(animating ? 1.0 : 0.5)
                    .animation(
                        .easeInOut(duration: 0.6)
                        .repeatForever()
                        .delay(Double(index) * 0.2),
                        value: animating
                    )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemGray5))
        .cornerRadius(18)
        .onAppear { animating = true }
    }
}

// MARK: - Share Session Sheet

struct ShareSessionSheet: View {
    let userId: String
    let sessionId: String
    @Environment(\.dismiss) var dismiss
    @State private var shareLink = ""
    @State private var isCopied = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Image(systemName: "link.circle.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "6366f1"), Color(hex: "8b5cf6")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                
                Text("Share this Chat")
                    .font(.vyaxisBrand(size: 22))
                
                Text("Anyone with the link can view this conversation")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                
                // Link display
                HStack {
                    Text(shareLink)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    
                    Spacer()
                    
                    Button(action: copyLink) {
                        Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                            .foregroundColor(Color(hex: "6366f1"))
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(10)
                
                if isCopied {
                    Text("Link copied!")
                        .font(.caption)
                        .foregroundColor(Color(hex: "10b981"))
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Share")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                shareLink = "https://bronzeheron.web.app/share?session=\(sessionId)&owner=\(userId)"
            }
        }
    }
    
    private func copyLink() {
        UIPasteboard.general.string = shareLink
        isCopied = true
    }
}

// MARK: - String Binding Extension

extension Optional where Wrapped == String {
    var asBinding: Binding<String?> {
        Binding(
            get: { self },
            set: { _ in }
        )
    }
}

extension Binding where Value == String? {
    func isNotNil() -> Binding<Bool> {
        Binding<Bool>(
            get: { self.wrappedValue != nil },
            set: { if !$0 { self.wrappedValue = nil } }
        )
    }
}

#Preview {
    ChatView()
        .environmentObject(AuthService())
}

