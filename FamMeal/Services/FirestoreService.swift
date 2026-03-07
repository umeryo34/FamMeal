//
//  FirestoreService.swift
//  FamMeal
//
//  Created by 梅澤遼 on 2026/03/03.
//

import Foundation
import FirebaseFirestore

class FirestoreService {
    static let shared = FirestoreService()
    private let db = Firestore.firestore()
    
    private init() {}
    
    // MARK: - MealRequest操作
    
    /// 今日の日付を取得（"2026-03-03"形式）
    func getTodayDateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "ja_JP")
        return formatter.string(from: Date())
    }
    
    /// ドキュメントIDを生成（familyId_date形式）
    func getMealRequestDocumentId(familyId: String, date: String) -> String {
        return "\(familyId)_\(date)"
    }
    
    /// 夕食リクエストを保存・更新
    func saveMealRequest(
        familyId: String,
        userId: String,
        mealStatus: MealRequest.MealStatus,
        returnTime: String?
    ) async throws {
        let date = getTodayDateString()
        let documentId = getMealRequestDocumentId(familyId: familyId, date: date)
        
        let mealRequest = MealRequest(
            familyId: familyId,
            userId: userId,
            date: date,
            mealStatus: mealStatus,
            returnTime: returnTime,
            updatedAt: Timestamp()
        )
        
        let data = try Firestore.Encoder().encode(mealRequest)
        
        try await db.collection("mealRequests")
            .document(documentId)
            .setData(data, merge: true)
    }
    
    /// 今日の夕食リクエストを取得
    func getTodayMealRequest(familyId: String) async throws -> MealRequest? {
        let date = getTodayDateString()
        let documentId = getMealRequestDocumentId(familyId: familyId, date: date)
        
        let document = try await db.collection("mealRequests")
            .document(documentId)
            .getDocument()
        
        guard document.exists,
              let data = document.data() else {
            return nil
        }
        
        // @DocumentIDを手動で設定してからデコード
        var mealRequestData = data
        mealRequestData["id"] = document.documentID
        
        let decoder = Firestore.Decoder()
        return try decoder.decode(MealRequest.self, from: mealRequestData)
    }
    
    /// リアルタイム監視リスナーを設定
    func observeTodayMealRequest(
        familyId: String,
        onUpdate: @escaping (MealRequest?) -> Void
    ) -> ListenerRegistration {
        let date = getTodayDateString()
        let documentId = getMealRequestDocumentId(familyId: familyId, date: date)
        
        return db.collection("mealRequests")
            .document(documentId)
            .addSnapshotListener { documentSnapshot, error in
                if let error = error {
                    print("Error observing meal request: \(error)")
                    onUpdate(nil)
                    return
                }
                
                guard let document = documentSnapshot,
                      document.exists,
                      let data = document.data() else {
                    onUpdate(nil)
                    return
                }
                
                do {
                    // @DocumentIDを手動で設定してからデコード
                    var mealRequestData = data
                    mealRequestData["id"] = document.documentID
                    
                    let decoder = Firestore.Decoder()
                    let mealRequest = try decoder.decode(MealRequest.self, from: mealRequestData)
                    onUpdate(mealRequest)
                } catch {
                    print("Error decoding meal request: \(error)")
                    onUpdate(nil)
                }
            }
    }
    
    // MARK: - User操作
    
    /// ユーザー情報を取得
    func getUser(userId: String) async throws -> User? {
        let document = try await db.collection("users")
            .document(userId)
            .getDocument()
        
        guard document.exists,
              let data = document.data() else {
            return nil
        }
        
        // idを手動で設定してからデコード
        var userData = data
        let userId = document.documentID
        userData["id"] = userId
        
        let decoder = Firestore.Decoder()
        var user = try decoder.decode(User.self, from: userData)
        // idがnilの場合はdocumentIDを設定
        if user.id.isEmpty {
            user.id = userId
        }
        return user
    }
    
    /// 家族情報を取得
    func getFamily(familyId: String) async throws -> Family? {
        let document = try await db.collection("families")
            .document(familyId)
            .getDocument()
        
        guard document.exists,
              let data = document.data() else {
            return nil
        }
        
        // idを手動で設定してからデコード
        var familyData = data
        familyData["id"] = document.documentID
        
        let decoder = Firestore.Decoder()
        return try decoder.decode(Family.self, from: familyData)
    }
    
    /// 家族メンバーを取得
    func getFamilyMembers(familyId: String) async throws -> [User] {
        let snapshot = try await db.collection("users")
            .whereField("familyId", isEqualTo: familyId)
            .getDocuments()
        
        var members: [User] = []
        
        for document in snapshot.documents {
            guard let data = document.data() as? [String: Any] else {
                continue
            }
            
            // idを手動で設定してからデコード
            var userData = data
            let userId = document.documentID
            userData["id"] = userId
            
            let decoder = Firestore.Decoder()
            if var user = try? decoder.decode(User.self, from: userData) {
                // idが空の場合はdocumentIDを設定
                if user.id.isEmpty {
                    user.id = userId
                }
                members.append(user)
            }
        }
        
        // 役割でソート（親が先、その後名前順）
        members.sort { user1, user2 in
            if user1.role == .parent && user2.role != .parent {
                return true
            } else if user1.role != .parent && user2.role == .parent {
                return false
            } else {
                return user1.name < user2.name
            }
        }
        
        return members
    }
    
    /// ユーザー情報を保存
    func saveUser(_ user: User) async throws {
        guard !user.id.isEmpty else {
            throw NSError(domain: "FirestoreService", code: -1, userInfo: [NSLocalizedDescriptionKey: "User ID is required"])
        }
        
        let data = try Firestore.Encoder().encode(user)
        
        try await db.collection("users")
            .document(user.id)
            .setData(data, merge: true)
    }
}
