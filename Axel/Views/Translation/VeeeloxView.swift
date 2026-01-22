//
//  VeeeloxView.swift
//  Axel
//
//  Main container for Veeelox Translation Suite
//  Toggles between Text (TranslationView) and Voice (LiveListenView)
//

import SwiftUI

struct VeeeloxView: View {
    @State private var activeMode: TranslationMode = .text
    @State private var showInfo = false
    
    enum TranslationMode {
        case text
        case voice
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // MARK: - Custom Top Bar
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundColor(Color(hex: "ef4444")) // Veeelox Red
                        .padding(6)
                        .background(Color(hex: "ef4444").opacity(0.1))
                        .cornerRadius(6)
                    
                    Text("Veeelox")
                        .font(.headline)
                        .tracking(0.5)
                }
                
                Spacer()
                
                // Mode Switcher
                HStack(spacing: 0) {
                    ModeButton(title: "Text", isActive: activeMode == .text) {
                        HapticManager.shared.selection()
                        activeMode = .text
                    }
                    
                    ModeButton(title: "Voice", isActive: activeMode == .voice) {
                        HapticManager.shared.selection()
                        activeMode = .voice
                    }
                }
                .padding(2)
                .background(Color(.systemGray6))
                .cornerRadius(8)
                
                Spacer()
                
                Button(action: { showInfo.toggle() }) {
                    Image(systemName: "info.circle")
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .shadow(color: .black.opacity(0.05), radius: 2, y: 2)
            .zIndex(1)
            
            // MARK: - Content
            switch activeMode {
            case .text:
                TranslationView()
            case .voice:
                LiveListenView()
            }
        }
        .sheet(isPresented: $showInfo) {
            VStack(spacing: 20) {
                Image(systemName: "sparkles")
                    .font(.largeTitle)
                    .foregroundColor(Color(hex: "ef4444"))
                Text("About Veeelox")
                    .font(.title2.bold())
                Text("Native AI Companion for automotive translation and real-time voice interpretation.")
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                    .padding()
            }
            .presentationDetents([.fraction(0.3)])
        }
    }
}

struct ModeButton: View {
    let title: String
    let isActive: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .bold))
                .padding(.vertical, 6)
                .padding(.horizontal, 12)
                .foregroundColor(isActive ? .white : .secondary)
                .background(isActive ? Color(hex: "6366f1") : Color.clear)
                .cornerRadius(6)
        }
    }
}

#Preview {
    VeeeloxView()
}
