//
//  MealRequest.swift
//  FamMeal
//
//  Created by 梅澤遼 on 2026/03/03.
//

import Foundation
import FirebaseFirestore

struct MealRequest: Codable, Identifiable {
    var id: String? // @DocumentIDを削除して通常のプロパティに
    var familyId: String
    var userId: String
    var date: String // "2026-03-03" 形式
    var mealStatus: MealStatus
    var returnTime: String? // "19:30" 形式
    var createdAt: Timestamp
    var updatedAt: Timestamp
    
    enum MealStatus: String, Codable, Equatable {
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

extension MealRequest: Equatable {
    static func == (lhs: MealRequest, rhs: MealRequest) -> Bool {
        return lhs.id == rhs.id &&
               lhs.familyId == rhs.familyId &&
               lhs.userId == rhs.userId &&
               lhs.date == rhs.date &&
               lhs.mealStatus == rhs.mealStatus &&
               lhs.returnTime == rhs.returnTime &&
               lhs.createdAt.dateValue() == rhs.createdAt.dateValue() &&
               lhs.updatedAt.dateValue() == rhs.updatedAt.dateValue()
    }
}

// ユーザー情報
struct User: Codable, Identifiable {
    var id: String // Identifiableに準拠するため非オプショナルに
    var familyId: String? // オプショナル：後から設定可能
    var name: String
    var role: UserRole? // オプショナル：後から設定可能
    var createdAt: Timestamp
    
    enum UserRole: String, Codable {
        case child = "child"
        case parent = "parent"
    }
    
    init(
        id: String,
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

// 家族情報
struct Family: Codable {
    var id: String?
    var familyName: String
    var createdAt: Timestamp
    
    init(
        id: String? = nil,
        familyName: String,
        createdAt: Timestamp = Timestamp()
    ) {
        self.id = id
        self.familyName = familyName
        self.createdAt = createdAt
    }
}
