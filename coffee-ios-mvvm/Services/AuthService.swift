//
//  AuthService.swift
//  coffee-ios-mvvm
//
//  Created by Jeisson Chacon on 20/10/25.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

class AuthService {
    static let shared = AuthService()
    private let db = Firestore.firestore()
    
    private init() {}
    
    // MARK: - Current User
    var currentUser: FirebaseAuth.User? {
        Auth.auth().currentUser
    }
    
    var isAuthenticated: Bool {
        currentUser != nil
    }
    
    // MARK: - Sign Up
    func signUp(email: String, password: String, user: User) async throws -> User {
        // Create user in Firebase Auth
        let result = try await Auth.auth().createUser(withEmail: email, password: password)
        
        // Prepare user with uid
        var newUser = user
        newUser = User(
            id: result.user.uid,
            firstName: user.firstName,
            lastName: user.lastName,
            idCard: user.idCard,
            email: email,
            phone: user.phone,
            state: user.state,
            city: user.city,
            zipCode: user.zipCode,
            address: user.address,
            bornDate: user.bornDate,
            type: .customer,
            registrationDate: Date()
        )
        
        // Save to Firestore
        do {
            try db.collection("users")
                .document(result.user.uid)
                .setData(from: newUser)
        } catch {
            // If Firestore fails, delete auth user
            try await result.user.delete()
            throw NSError(domain: "AuthService", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to save user data"])
        }
        
        print("✅ User signed up: \(email)")
        return newUser
    }
    
    // MARK: - Sign In
    func signIn(email: String, password: String) async throws -> User {
        let result = try await Auth.auth().signIn(withEmail: email, password: password)
        let user = try await getUserProfile(uid: result.user.uid)
        print("✅ User signed in: \(email)")
        return user
    }
    
    // MARK: - Sign Out
    func signOut() throws {
        try Auth.auth().signOut()
        print("👋 User signed out")
    }
    
    // MARK: - Reset Password
    func resetPassword(email: String) async throws {
        try await Auth.auth().sendPasswordReset(withEmail: email)
        print("📧 Password reset email sent to: \(email)")
    }
    
    // MARK: - Get User Profile
    func getUserProfile(uid: String) async throws -> User {
        let document = try await db.collection("users")
            .document(uid)
            .getDocument()
        
        guard let user = try document.data(as: User?.self) else {
            throw NSError(domain: "AuthService", code: 404, userInfo: [NSLocalizedDescriptionKey: "User not found"])
        }
        
        return user
    }
    
    // MARK: - Update User Profile
    func updateUserProfile(_ user: User) async throws {
        try db.collection("users")
            .document(user.id)
            .setData(from: user, merge: true)
        
        print("✅ User profile updated: \(user.id)")
    }
}
