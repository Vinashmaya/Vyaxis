//
//  MessageBubble.swift
//  Axel
//
//  Chat message bubble component with HMLR memory tier badge
//

import SwiftUI

struct MessageBubble: View {
    let message: ChatMessage
    let onTierUpdate: (MemoryTiers) -> Void
    
    @State private var showTierEditor = false
    
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if message.role == .user {
                Spacer(minLength: 60)
            }
            
            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 6) {
                // Message content
                Group {
                    if message.role == .system {
                        // System message
                        Text(message.content)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .italic()
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                    } else if let metadata = message.metadata {
                        // Media message with tap-to-preview
                        MediaMessageContentWithPreview(metadata: metadata, content: message.content)
                    } else {
                        // Text message
                        Text(message.content)
                            .font(.body)
                            .foregroundColor(message.role == .user ? .white : .primary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(
                                message.role == .user
                                    ? Color(hex: "6366f1")
                                    : Color(.systemGray5)
                            )
                            .cornerRadius(20, corners: message.role == .user
                                          ? [.topLeft, .topRight, .bottomLeft]
                                          : [.topLeft, .topRight, .bottomRight])
                    }
                }
                
                // HMLR Memory tier badge (assistant messages only)
                if message.role == .assistant, let tiers = message.memoryTiers {
                    Button(action: { showTierEditor = true }) {
                        MemoryTierBadge(tiers: tiers)
                    }
                    .buttonStyle(.plain)
                }
            }
            
            if message.role == .assistant || message.role == .system {
                Spacer(minLength: 60)
            }
        }
        .sheet(isPresented: $showTierEditor) {
            MemoryTierEditor(
                tiers: message.memoryTiers ?? MemoryTiers(),
                onSave: { newTiers in
                    onTierUpdate(newTiers)
                }
            )
            .presentationDetents([.height(300)])
        }
    }
}

// MARK: - Media Message Content

struct MediaMessageContent: View {
    let metadata: MessageMetadata
    let content: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Media content
            Group {
                if let imageBase64 = metadata.imageBase64,
                   let imageData = Data(base64Encoded: imageBase64),
                   let uiImage = UIImage(data: imageData) {
                    // Display actual generated image
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: 280, maxHeight: 280)
                        .cornerRadius(12)
                } else if let videoUrl = metadata.videoUrl {
                    // Video placeholder with play button
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(.systemGray5))
                            .frame(height: 180)
                        
                        VStack(spacing: 8) {
                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 48))
                                .foregroundColor(Color(hex: "6366f1"))
                            
                            Text("Tap to play video")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .onTapGesture {
                        // Open video URL
                        if let url = URL(string: videoUrl) {
                            UIApplication.shared.open(url)
                        }
                    }
                } else {
                    // Fallback placeholder
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(.systemGray5))
                            .frame(height: 120)
                        
                        VStack(spacing: 8) {
                            Image(systemName: iconForType)
                                .font(.system(size: 32))
                                .foregroundColor(Color(hex: "6366f1"))
                            
                            Text(labelForType)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            
            // Model badge
            if let model = metadata.model {
                Text(model)
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color(hex: "6366f1").opacity(0.1))
                    .foregroundColor(Color(hex: "6366f1"))
                    .cornerRadius(4)
            }
        }
        .padding(8)
        .background(Color(.systemGray6))
        .cornerRadius(16)
    }
    
    private var iconForType: String {
        switch metadata.type {
        case "image": return "photo.fill"
        case "video": return "video.fill"
        case "audio": return "waveform"
        default: return "doc.fill"
        }
    }
    
    private var labelForType: String {
        switch metadata.type {
        case "image": return "Generated Image"
        case "video": return "Generated Video"
        case "audio": return "Generated Audio"
        default: return "Generated Media"
        }
    }
}

// MARK: - Memory Tier Badge

struct MemoryTierBadge: View {
    let tiers: MemoryTiers
    
    var body: some View {
        HStack(spacing: 4) {
            TierPill(label: "ST", isActive: tiers.st, color: Color(hex: "22c55e"))
            TierPill(label: "LT", isActive: tiers.lt, color: Color(hex: "3b82f6"))
            TierPill(label: "RF", isActive: tiers.rf, color: Color(hex: "a855f7"))
        }
    }
}

struct TierPill: View {
    let label: String
    let isActive: Bool
    let color: Color
    
    var body: some View {
        Text(label)
            .font(.system(size: 10, weight: .bold, design: .monospaced))
            .foregroundColor(isActive ? .white : color.opacity(0.5))
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(isActive ? color : color.opacity(0.1))
            )
    }
}

// MARK: - Memory Tier Editor

struct MemoryTierEditor: View {
    @State var tiers: MemoryTiers
    let onSave: (MemoryTiers) -> Void
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("HMLR Memory Tiers")
                    .font(.headline)
                
                Text("Configure which memory systems should retain this message.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                VStack(spacing: 16) {
                    TierToggle(
                        label: "Short-Term (ST)",
                        description: "Current session context",
                        isOn: $tiers.st,
                        color: Color(hex: "22c55e")
                    )
                    
                    TierToggle(
                        label: "Long-Term (LT)",
                        description: "Persistent across sessions",
                        isOn: $tiers.lt,
                        color: Color(hex: "3b82f6")
                    )
                    
                    TierToggle(
                        label: "Reflective (RF)",
                        description: "Insights and learnings",
                        isOn: $tiers.rf,
                        color: Color(hex: "a855f7")
                    )
                }
                .padding()
                
                Spacer()
            }
            .padding(.top)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(tiers)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

struct TierToggle: View {
    let label: String
    let description: String
    @Binding var isOn: Bool
    let color: Color
    
    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.subheadline.weight(.medium))
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .tint(color)
    }
}

// MARK: - Corner Radius Extension

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

#Preview {
    VStack {
        MessageBubble(
            message: ChatMessage.user("Hello, how are you?"),
            onTierUpdate: { _ in }
        )
        
        MessageBubble(
            message: ChatMessage.assistant("I'm doing great! How can I help you today?"),
            onTierUpdate: { _ in }
        )
        
        MessageBubble(
            message: ChatMessage.system("Chat session started"),
            onTierUpdate: { _ in }
        )
    }
    .padding()
}
