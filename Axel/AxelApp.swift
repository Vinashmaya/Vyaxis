//
//  AxelApp.swift
//  Axel
//
//  Main entry point for the Axel iOS app
//

import SwiftUI
import FirebaseCore

// AppDelegate for Firebase initialization
class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        FirebaseApp.configure()
        return true
    }
}

@main
struct AxelApp: App {
    // Inject Firebase AppDelegate
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    // Auth service as shared state
    @StateObject private var authService = AuthService()
    
    init() {
        // Configure brand appearance for navigation bars
        AppearanceConfiguration.configure()
    }
    
    var body: some Scene {
        WindowGroup {
            Group {
                if authService.isLoading {
                    // Loading screen while checking auth state
                    LoadingView()
                } else if authService.currentUser != nil {
                    // User is logged in
                    MainTabView()
                        .environmentObject(authService)
                } else {
                    // User needs to log in
                    LoginView(authService: authService)
                        .environmentObject(authService)
                }
            }
        }
    }
}

// MARK: - Loading View

struct LoadingView: View {
    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Image("VyaxisLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 80)
                
                Text("VYAXIS")
                    .font(.vyaxisBrand(size: 32))
                    .foregroundColor(.primary)
                
                ProgressView()
                    .tint(Color(hex: "6366f1"))
                    .scaleEffect(1.2)
            }
        }
    }
}
