//
//  User.swift
//  Axel
//
//  User profile model matching Firestore 'users' collection
//

import Foundation
import FirebaseFirestore

/// User profile stored in Firestore
struct User: Identifiable, Codable {
    @DocumentID var id: String?
    let uid: String
    let email: String
    let role: String
    var displayName: String?
    let groupId: String?
    let storeId: String?
    @ServerTimestamp var createdAt: Timestamp?
    
    /// Role hierarchy levels
    enum RoleLevel: Int {
        case platformAdmin = 1
        case groupAdmin = 2
        case dealerAdmin = 3
        case aiSpecialist = 4
        case salesAgent = 5
        case unknown = 99
    }
    
    /// Get the role level for this user
    var roleLevel: RoleLevel {
        switch role {
        case "platform_admin": return .platformAdmin
        case "group_admin": return .groupAdmin
        case "dealer_admin": return .dealerAdmin
        case "ai_specialist": return .aiSpecialist
        case "sales_agent": return .salesAgent
        default: return .unknown
        }
    }
    
    /// Display-friendly role name
    var roleDisplayName: String {
        switch role {
        case "platform_admin": return "Platform Admin"
        case "group_admin": return "Group Admin"
        case "dealer_admin": return "Dealer Admin"
        case "ai_specialist": return "AI Specialist"
        case "sales_agent": return "Sales Agent"
        default: return "Unknown"
        }
    }
    
    /// User's initial for avatar
    var initial: String {
        String(email.prefix(1)).uppercased()
    }
}
