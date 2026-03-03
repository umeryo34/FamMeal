//
//  AuthViewModel.swift
//  FamMeal
//
//  Created by 梅澤遼 on 2026/03/03.
//

import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

@MainActor
class AuthViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let db = Firestore.firestore()
    
    init() {
        // 認証状態を監視
        Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.isAuthenticated = user != nil
            }
        }
    }
    
    // MARK: - 認証
    
    /// 匿名ログイン（簡易版）
    func signInAnonymously() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let result = try await Auth.auth().signInAnonymously()
            // ユーザー情報を作成
            await createUserIfNeeded(userId: result.user.uid)
        } catch {
            errorMessage = "ログインに失敗しました: \(error.localizedDescription)"
            print("Error signing in anonymously: \(error)")
        }
        
        isLoading = false
    }
    
    /// メール/パスワードでログイン
    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            await createUserIfNeeded(userId: result.user.uid)
        } catch {
            errorMessage = "ログインに失敗しました: \(error.localizedDescription)"
            print("Error signing in: \(error)")
        }
        
        isLoading = false
    }
    
    /// メール/パスワードで新規登録（名前とメールのみ、家族IDとroleは後から設定）
    func signUp(email: String, password: String, name: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            
            // ユーザー情報を保存（familyIdとroleは後から設定）
            let user = User(
                id: result.user.uid,
                familyId: nil,
                name: name,
                role: nil
            )
            
            let data = try Firestore.Encoder().encode(user)
            try await db.collection("users")
                .document(result.user.uid)
                .setData(data)
        } catch {
            // エラーメッセージを分かりやすく変換
            let errorMessageText: String
            if let authError = error as NSError? {
                if authError.domain == "FIRAuthErrorDomain" {
                    switch authError.code {
                    case 17999: // ERROR_INTERNAL_ERROR
                        errorMessageText = "Firebase Authentication の設定が完了していません。\n\n設定手順：\n1. Firebase Console を開く\n2. Authentication を有効化\n3. サインイン方法で「メール/パスワード」を有効化\n4. GoogleService-Info.plist を確認"
                    case 17007: // ERROR_EMAIL_ALREADY_IN_USE
                        errorMessageText = "このメールアドレスは既に使用されています"
                    case 17008: // ERROR_INVALID_EMAIL
                        errorMessageText = "メールアドレスの形式が正しくありません"
                    case 17026: // ERROR_WEAK_PASSWORD
                        errorMessageText = "パスワードが弱すぎます（6文字以上必要です）"
                    default:
                        errorMessageText = "登録に失敗しました: \(error.localizedDescription)"
                    }
                } else {
                    errorMessageText = "登録に失敗しました: \(error.localizedDescription)"
                }
            } else {
                errorMessageText = "登録に失敗しました: \(error.localizedDescription)"
            }
            
            errorMessage = errorMessageText
            print("Error signing up: \(error)")
        }
        
        isLoading = false
    }
    
    /// ログアウト
    func signOut() {
        do {
            try Auth.auth().signOut()
        } catch {
            errorMessage = "ログアウトに失敗しました: \(error.localizedDescription)"
            print("Error signing out: \(error)")
        }
    }
    
    // MARK: - ヘルパー
    
    /// ユーザー情報が存在しない場合に作成
    private func createUserIfNeeded(userId: String) async {
        let userRef = db.collection("users").document(userId)
        
        do {
            let document = try await userRef.getDocument()
            if !document.exists {
                // ユーザー情報が存在しない場合は作成（familyIdとroleは未設定）
                let user = User(
                    id: userId,
                    familyId: nil,
                    name: "ユーザー",
                    role: nil
                )
                
                let data = try Firestore.Encoder().encode(user)
                try await userRef.setData(data)
            }
        } catch {
            print("Error creating user: \(error)")
        }
    }
    
    /// 家族グループを作成（作成者は自動的に親になる）
    func createFamily(familyName: String) async throws -> String {
        guard let userId = Auth.auth().currentUser?.uid else {
            throw NSError(domain: "AuthViewModel", code: -1, userInfo: [NSLocalizedDescriptionKey: "ログインが必要です"])
        }
        
        // 家族ドキュメントを作成
        let familyRef = db.collection("families").document()
        let familyId = familyRef.documentID
        
        let familyData: [String: Any] = [
            "familyName": familyName,
            "createdAt": Timestamp()
        ]
        
        try await familyRef.setData(familyData)
        
        // ユーザー情報を更新（familyIdとroleを設定）
        let userRef = db.collection("users").document(userId)
        try await userRef.updateData([
            "familyId": familyId,
            "role": User.UserRole.parent.rawValue
        ])
        
        return familyId
    }
    
    /// 家族IDを入力して参加（roleを選択）
    func joinFamily(familyId: String, role: User.UserRole) async throws {
        guard let userId = Auth.auth().currentUser?.uid else {
            throw NSError(domain: "AuthViewModel", code: -1, userInfo: [NSLocalizedDescriptionKey: "ログインが必要です"])
        }
        
        // 家族が存在するか確認
        let familyRef = db.collection("families").document(familyId)
        let familyDoc = try await familyRef.getDocument()
        
        guard familyDoc.exists else {
            throw NSError(domain: "AuthViewModel", code: -2, userInfo: [NSLocalizedDescriptionKey: "家族IDが見つかりません"])
        }
        
        // ユーザー情報を更新
        let userRef = db.collection("users").document(userId)
        try await userRef.updateData([
            "familyId": familyId,
            "role": role.rawValue
        ])
    }
}
