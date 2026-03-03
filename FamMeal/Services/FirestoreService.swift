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
        
        guard let data = document.data() else {
            return nil
        }
        
        return try Firestore.Decoder().decode(MealRequest.self, from: data)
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
                      let data = document.data() else {
                    onUpdate(nil)
                    return
                }
                
                do {
                    let mealRequest = try Firestore.Decoder().decode(MealRequest.self, from: data)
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
        
        guard let data = document.data() else {
            return nil
        }
        
        return try Firestore.Decoder().decode(User.self, from: data)
    }
    
    /// ユーザー情報を保存
    func saveUser(_ user: User) async throws {
        guard let userId = user.id else {
            throw NSError(domain: "FirestoreService", code: -1, userInfo: [NSLocalizedDescriptionKey: "User ID is required"])
        }
        
        let data = try Firestore.Encoder().encode(user)
        
        try await db.collection("users")
            .document(userId)
            .setData(data, merge: true)
    }
}
