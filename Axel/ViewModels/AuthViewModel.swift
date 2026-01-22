//
//  AuthViewModel.swift
//  Axel
//
//  ViewModel for login/logout UI
//

import Foundation
import SwiftUI
import Combine

/// ViewModel for authentication UI
@MainActor
class AuthViewModel: ObservableObject {
    
    @Published var email = ""
    @Published var password = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let authService: AuthService
    
    init(authService: AuthService) {
        self.authService = authService
    }
    
    /// Attempt to sign in with current credentials
    func signIn() async {
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "Please enter email and password."
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            try await authService.signIn(email: email, password: password)
            // Clear form on success
            password = ""
        } catch {
            errorMessage = authService.error ?? "Login failed."
        }
        
        isLoading = false
    }
    
    /// Sign out the current user
    func signOut() {
        do {
            try authService.signOut()
        } catch {
            errorMessage = "Logout failed: \(error.localizedDescription)"
        }
    }
}
