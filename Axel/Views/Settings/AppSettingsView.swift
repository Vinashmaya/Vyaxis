//
//  AppSettingsView.swift
//  Axel
//
//  Global application settings
//

import SwiftUI

struct AppSettingsView: View {
    @EnvironmentObject var authService: AuthService
    @StateObject private var themeManager = ThemeManager.shared
    
    // Profile Editing
    @State private var isEditingProfile = false
    @State private var displayName = ""
    @State private var showSaveSuccess = false
    
    // Veeelox Config (Using AppStorage direct for MVP)
    @AppStorage("veeeloxSourceLang") private var sourceLang = "English"
    @AppStorage("veeeloxTargetLang") private var targetLang = "Spanish"
    
    let languages = ["English", "Spanish", "French", "German", "Japanese", "Chinese", "Korean", "Italian", "Portuguese", "Russian"]
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()
                
                List {
                    // MARK: - User Profile
                    Section {
                        if let user = authService.currentUser {
                            HStack(spacing: 16) {
                                // Avatar with Gradient
                                ZStack {
                                    Circle()
                                        .fill(
                                            LinearGradient(
                                                colors: [Color(hex: "6366f1"), Color(hex: "8b5cf6")],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 60, height: 60)
                                    
                                    Text(user.initial)
                                        .font(.vyaxisBrand(size: 24))
                                        .foregroundColor(.white)
                                }
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    if isEditingProfile {
                                        TextField("Display Name", text: $displayName)
                                            .textFieldStyle(.roundedBorder)
                                            .onSubmit { saveProfile() }
                                    } else {
                                        Text(user.displayName ?? "Axel User")
                                            .font(.vyaxisHeadline)
                                    }
                                    
                                    Text(user.email)
                                        .font(.vyaxisBody)
                                        .foregroundColor(.secondary)
                                    
                                    HStack(spacing: 8) {
                                        Text("L\(user.roleLevel.rawValue)")
                                            .font(.system(size: 10, weight: .bold))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color(hex: "6366f1").opacity(0.15))
                                            .foregroundColor(Color(hex: "6366f1"))
                                            .cornerRadius(4)
                                        
                                        Text(user.roleDisplayName.uppercased())
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(.secondary)
                                            .tracking(1.0)
                                    }
                                }
                                
                                Spacer()
                                
                                Button(action: {
                                    if isEditingProfile {
                                        saveProfile()
                                    } else {
                                        displayName = user.displayName ?? ""
                                        isEditingProfile = true
                                    }
                                }) {
                                    Image(systemName: isEditingProfile ? "checkmark.circle.fill" : "pencil.circle.fill")
                                        .font(.title2)
                                        .foregroundColor(Color(hex: "6366f1"))
                                }
                            }
                            .padding(.vertical, 8)
                        }
                    } header: {
                        Text("Profile")
                            .font(.vyaxisDemiBold(size: 12))
                    }
                    
                    // MARK: - Appearance
                    Section {
                        Picker("Theme", selection: $themeManager.currentTheme) {
                            ForEach(AppTheme.allCases) { theme in
                                Text(theme.rawValue).tag(theme)
                            }
                        }
                        .pickerStyle(.segmented)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                        .padding(.vertical, 8)
                    } header: {
                        Text("Appearance")
                            .font(.vyaxisDemiBold(size: 12))
                    }
                    
                    // MARK: - Veeelox Preferences
                    Section {
                        Picker("Default Source", selection: $sourceLang) {
                            ForEach(languages, id: \.self) { Text($0) }
                        }
                        
                        Picker("Default Target", selection: $targetLang) {
                            ForEach(languages, id: \.self) { Text($0) }
                        }
                    } header: {
                        HStack {
                            Image(systemName: "sparkles")
                            Text("Axel Translation")
                        }
                        .font(.vyaxisDemiBold(size: 12))
                        .foregroundColor(Color(hex: "ef4444"))
                    }
                    
                    // MARK: - Storage & Data
                    Section {
                        Button(role: .destructive, action: clearCache) {
                            HStack {
                                Text("Clear Thumbnail Cache")
                                    .font(.vyaxisBody)
                                Spacer()
                                Image(systemName: "trash")
                            }
                        }
                    } header: {
                        Text("Storage")
                            .font(.vyaxisDemiBold(size: 12))
                    } footer: {
                        Text("Clearing cache will remove downloaded thumbnails to free space.")
                            .font(.caption)
                    }
                    
                    // MARK: - About
                    Section {
                        HStack {
                            Text("Version")
                                .font(.vyaxisBody)
                            Spacer()
                            Text("1.0.0 (Build 5)")
                                .font(.vyaxisBody)
                                .foregroundColor(.secondary)
                        }
                        
                        Button("Sign Out", role: .destructive) {
                            try? authService.signOut()
                        }
                    } header: {
                        Text("System")
                            .font(.vyaxisDemiBold(size: 12))
                    }
                }
            }
            .navigationTitle("Global Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.white.opacity(0.8), for: .navigationBar)
            .alert("Success", isPresented: $showSaveSuccess) {
                Button("OK") {}
            } message: {
                Text("Profile updated successfully.")
            }
        }
        .preferredColorScheme(themeManager.currentTheme.colorScheme)
    }
    
    private func saveProfile() {
        Task {
            do {
                try await authService.updateProfile(displayName: displayName)
                await MainActor.run {
                    isEditingProfile = false
                    showSaveSuccess = true
                    HapticManager.shared.notification(type: .success)
                }
            } catch {
                print("Failed update: \(error)")
                HapticManager.shared.notification(type: .error)
            }
        }
    }
    
    private func clearCache() {
        Task {
            await ThumbnailCacheService.shared.clearCache()
            await MainActor.run {
                HapticManager.shared.notification(type: .success)
            }
        }
    }
}
