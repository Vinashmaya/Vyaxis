//
//  TranslationView.swift
//  Axel
//
//  Native UI for text translation (Veeelox port)
//

import SwiftUI

struct TranslationView: View {
    @StateObject private var translationService = TranslationService.shared
    @State private var inputText = ""
    @State private var translatedText = ""
    @State private var sourceLang = "English"
    @State private var targetLang = "Spanish"
    @State private var isTargetActive = false
    
    let languages = ["English", "Spanish", "French", "German", "Japanese", "Chinese", "Korean", "Italian", "Portuguese", "Russian"]
    
    var body: some View {
        VStack(spacing: 0) {
            // MARK: - Language Selector
            HStack {
                LanguageButton(language: sourceLang) {
                    isTargetActive = false
                }
                
                Button(action: swapLanguages) {
                    Image(systemName: "arrow.left.arrow.right")
                        .foregroundColor(Color(hex: "6366f1"))
                        .padding(.horizontal, 8)
                }
                
                LanguageButton(language: targetLang) {
                    isTargetActive = true
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .shadow(color: .black.opacity(0.05), radius: 5, y: 5)
            .zIndex(1)
            
            ScrollView {
                VStack(spacing: 24) {
                    // MARK: - Input Area
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Original Text")
                            .font(.vyaxisDemiBold(size: 12))
                            .foregroundColor(.secondary)
                        
                        TextField("Enter text to translate...", text: $inputText, axis: .vertical)
                            .lineLimit(3...8)
                            .textFieldStyle(.plain)
                            .font(.vyaxisBody)
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                        
                        if !inputText.isEmpty {
                            HStack {
                                Spacer()
                                Button(action: { inputText = "" }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top)
                    
                    // MARK: - Translate Button
                    Button(action: performTranslation) {
                        HStack {
                            if translationService.isTranslating {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "sparkles")
                                Text("Translate")
                                    .font(.vyaxisDemiBold(size: 16))
                            }
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            LinearGradient(
                                colors: inputText.isEmpty ? [.gray] : [Color(hex: "6366f1"), Color(hex: "8b5cf6")],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(16)
                        .shadow(color: Color(hex: "6366f1").opacity(inputText.isEmpty ? 0 : 0.3), radius: 8, y: 4)
                    }
                    .disabled(inputText.isEmpty || translationService.isTranslating)
                    .padding(.horizontal)
                    
                    // MARK: - Output Area
                    if !translatedText.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Translation")
                                    .font(.vyaxisDemiBold(size: 12))
                                    .foregroundColor(.secondary)
                                Spacer()
                                Button(action: copyToClipboard) {
                                    Label("Copy", systemImage: "doc.on.doc")
                                        .font(.caption.bold())
                                        .foregroundColor(Color(hex: "6366f1"))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Color(hex: "6366f1").opacity(0.1))
                                        .cornerRadius(6)
                                }
                            }
                            
                            VStack(alignment: .leading) {
                                Text(try! AttributedString(markdown: translatedText))
                                    .font(.vyaxisBody)
                                    .textSelection(.enabled)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(hex: "6366f1").opacity(0.05))
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color(hex: "6366f1").opacity(0.1), lineWidth: 1)
                            )
                        }
                        .padding(.horizontal)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    
                    // Error handling
                    if let error = translationService.lastError {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                            Text(error)
                        }
                        .foregroundColor(.red)
                        .font(.vyaxisBody)
                        .padding()
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(8)
                        .padding(.horizontal)
                    }
                    
                    Spacer()
                }
            }
        }
    }
    
    // MARK: - Actions
    
    private func swapLanguages() {
        let temp = sourceLang
        sourceLang = targetLang
        targetLang = temp
        
        let tempText = inputText
        inputText = translatedText
        translatedText = tempText
    }
    
    private func performTranslation() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        
        HapticManager.shared.impact(style: .medium)
        Task {
            do {
                let result = try await translationService.translate(
                    text: inputText,
                    targetLang: targetLang
                )
                await MainActor.run {
                    withAnimation {
                        translatedText = result.translatedText
                    }
                }
                HapticManager.shared.notification(type: .success)
            } catch {
                print("Translation failed: \(error)")
                HapticManager.shared.notification(type: .error)
            }
        }
    }
    
    private func copyToClipboard() {
        UIPasteboard.general.string = translatedText
        HapticManager.shared.selection()
    }
}

// MARK: - Components

struct LanguageButton: View {
    let language: String
    let action: () -> Void
    
    var body: some View {
        Menu {
            Text("Select Language (Use Toolbar)")
        } label: {
            HStack {
                Text(language)
                    .font(.vyaxisDemiBold(size: 14))
                Image(systemName: "chevron.down")
                    .font(.caption2)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 16)
            .background(Color(.systemGray6))
            .cornerRadius(20)
            .foregroundColor(.primary)
        }
        .simultaneousGesture(TapGesture().onEnded {
            action()
        })
    }
}
