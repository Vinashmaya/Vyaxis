//
//  AuthService.swift
//  Axel
//
//  Firebase Authentication service wrapper
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine

/// Handles Firebase Authentication operations
@MainActor
class AuthService: ObservableObject {
    
    @Published var currentFirebaseUser: FirebaseAuth.User?
    @Published var currentUser: User?
    @Published var isLoading = true
    @Published var error: String?
    
    private var authStateListener: AuthStateDidChangeListenerHandle?
    private let db = Firestore.firestore(database: "bronze-heron")
    
    init() {
        startAuthStateListener()
    }
    
    deinit {
        if let listener = authStateListener {
            Auth.auth().removeStateDidChangeListener(listener)
        }
    }
    
    /// Start listening for auth state changes
    private func startAuthStateListener() {
        authStateListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentFirebaseUser = user
                
                if let user = user {
                    await self?.loadUserProfile(uid: user.uid)
                } else {
                    self?.currentUser = nil
                }
                
                self?.isLoading = false
            }
        }
    }
    
    /// Load user profile from Firestore
    private func loadUserProfile(uid: String) async {
        do {
            let docRef = db.collection("users").document(uid)
            let document = try await docRef.getDocument()
            
            if document.exists {
                currentUser = try document.data(as: User.self)
            } else {
                // Create default profile for new users
                let newUser = User(
                    uid: uid,
                    email: currentFirebaseUser?.email ?? "",
                    role: "sales_agent",
                    displayName: currentFirebaseUser?.displayName,
                    groupId: nil,
                    storeId: nil
                )
                try docRef.setData(from: newUser)
                currentUser = newUser
            }
        } catch {
            print("Error loading user profile: \(error)")
            // Fallback user
            currentUser = User(
                uid: uid,
                email: currentFirebaseUser?.email ?? "",
                role: "sales_agent",
                displayName: nil,
                groupId: nil,
                storeId: nil
            )
        }
    }
    
    /// Sign in with email and password
    func signIn(email: String, password: String) async throws {
        error = nil
        print("🔐 [AuthService] Attempting sign in for: \(email)")
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            print("✅ [AuthService] Sign in successful: \(result.user.uid)")
        } catch let authError as NSError {
            print("❌ [AuthService] Sign in failed:")
            print("   - Code: \(authError.code)")
            print("   - Domain: \(authError.domain)")
            print("   - Message: \(authError.localizedDescription)")
            print("   - Full error: \(authError)")
            error = getErrorMessage(for: authError)
            throw authError
        }
    }
    
    /// Sign out the current user
    func signOut() throws {
        try Auth.auth().signOut()
        currentUser = nil
    }
    
    /// Update user profile data
    func updateProfile(displayName: String) async throws {
        guard let user = Auth.auth().currentUser else { return }
        
        let changeRequest = user.createProfileChangeRequest()
        changeRequest.displayName = displayName
        try await changeRequest.commitChanges()
        
        // Update Firestore
        try await db.collection("users").document(user.uid).updateData([
            "displayName": displayName
        ])
        
        await MainActor.run {
            self.currentFirebaseUser = Auth.auth().currentUser
            if var userModel = self.currentUser {
                userModel.displayName = displayName
                self.currentUser = userModel
            }
        }
    }
    
    /// Get user-friendly error message
    private func getErrorMessage(for error: NSError) -> String {
        switch error.code {
        case AuthErrorCode.userNotFound.rawValue:
            return "No account found with this email."
        case AuthErrorCode.wrongPassword.rawValue:
            return "Incorrect password."
        case AuthErrorCode.invalidEmail.rawValue:
            return "Invalid email address."
        case AuthErrorCode.tooManyRequests.rawValue:
            return "Too many attempts. Please try again later."
        case AuthErrorCode.invalidCredential.rawValue:
            return "Invalid credentials. Please check your email and password."
        default:
            return "Login failed. Please try again."
        }
    }
}
