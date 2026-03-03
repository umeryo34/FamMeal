//
//  MealRequest.swift
//  FamMeal
//
//  Created by 梅澤遼 on 2026/03/03.
//

import Foundation
import FirebaseFirestore

struct MealRequest: Codable, Identifiable {
    @DocumentID var id: String?
    var familyId: String
    var userId: String
    var date: String // "2026-03-03" 形式
    var mealStatus: MealStatus
    var returnTime: String? // "19:30" 形式
    var createdAt: Timestamp
    var updatedAt: Timestamp
    
    enum MealStatus: String, Codable {
        case need = "need"
        case noNeed = "no_need"
    }
    
    init(
        id: String? = nil,
        familyId: String,
        userId: String,
        date: String,
        mealStatus: MealStatus,
        returnTime: String? = nil,
        createdAt: Timestamp = Timestamp(),
        updatedAt: Timestamp = Timestamp()
    ) {
        self.id = id
        self.familyId = familyId
        self.userId = userId
        self.date = date
        self.mealStatus = mealStatus
        self.returnTime = returnTime
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

// ユーザー情報
struct User: Codable {
    @DocumentID var id: String?
    var familyId: String? // オプショナル：後から設定可能
    var name: String
    var role: UserRole? // オプショナル：後から設定可能
    var createdAt: Timestamp
    
    enum UserRole: String, Codable {
        case child = "child"
        case parent = "parent"
    }
    
    init(
        id: String? = nil,
        familyId: String? = nil,
        name: String,
        role: UserRole? = nil,
        createdAt: Timestamp = Timestamp()
    ) {
        self.id = id
        self.familyId = familyId
        self.name = name
        self.role = role
        self.createdAt = createdAt
    }
}
