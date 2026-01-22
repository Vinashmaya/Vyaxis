//
//  MainTabView.swift
//  Axel
//
//  Main tab bar navigation after login
//

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var authService: AuthService
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Chat Tab
            ChatView()
                .tabItem {
                    Label("Chat", systemImage: "bubble.left.and.bubble.right")
                }
                .tag(0)
            
            // Catalogue Tab
            CatalogueView()
                .tabItem {
                    Label("Catalogue", systemImage: "car.2")
                }
                .tag(1)
            
            // Gallery Tab
            GalleryView()
                .tabItem {
                    Label("Gallery", systemImage: "photo.on.rectangle")
                }
                .tag(2)
            
            // Axel Tab (Translation)
            VeeeloxView()
                .tabItem {
                    Label("Axel", systemImage: "sparkles")
                }
                .tag(3)
            
            // Settings Tab
            AppSettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
                .tag(4)
        }
        .tint(Color(hex: "6366f1"))
    }
}

// MARK: - Placeholder Views (to be replaced in later phases)

struct ChatPlaceholderView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "6366f1"), Color(hex: "8b5cf6")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                
                Text("AI Playground")
                    .font(.title2.bold())
                
                Text("Chat with Gemini, generate images with Imagen, and create videos with Veo")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            .navigationTitle("Chat")
        }
    }
}

struct CataloguePlaceholderView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "car.2.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "10b981"), Color(hex: "059669")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                
                Text("Model Catalogue")
                    .font(.title2.bold())
                
                Text("Browse 1,744 CDJR vehicles from 2000-2026")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            .navigationTitle("Catalogue")
        }
    }
}

struct GalleryPlaceholderView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "photo.on.rectangle.angled.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "f59e0b"), Color(hex: "d97706")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                
                Text("Media Gallery")
                    .font(.title2.bold())
                
                Text("View generated images, videos, and uploaded documents")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            .navigationTitle("Gallery")
        }
    }
}



struct PersonasPlaceholderView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.2.fill")
                .font(.system(size: 64))
                .foregroundColor(.secondary)
            
            Text("Personas")
                .font(.title2.bold())
            
            Text("Create and manage AI personas for different use cases")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .navigationTitle("Personas")
    }
}

#Preview {
    MainTabView()
        .environmentObject(AuthService())
}
