//
//  MealViewModel.swift
//  FamMeal
//
//  Created by 梅澤遼 on 2026/03/03.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine

@MainActor
class MealViewModel: ObservableObject {
    @Published var mealRequest: MealRequest?
    @Published var currentUser: User?
    @Published var currentFamily: Family?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let firestoreService = FirestoreService.shared
    private var listenerRegistration: ListenerRegistration?
    
    init() {
        // 認証状態を監視
        Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                if let user = user {
                    await self?.loadUserData(userId: user.uid)
                    await self?.startObserving()
                } else {
                    self?.stopObserving()
                    self?.mealRequest = nil
                    self?.currentUser = nil
                }
            }
        }
    }
    
    deinit {
        // deinitは非分離コンテキストなので、リスナーの削除のみ実行
        listenerRegistration?.remove()
    }
    
    // MARK: - データ読み込み
    
    /// ユーザー情報を読み込む
    func loadUserData(userId: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            currentUser = try await firestoreService.getUser(userId: userId)
            
            // 家族情報も読み込む
            if let familyId = currentUser?.familyId {
                currentFamily = try await firestoreService.getFamily(familyId: familyId)
            } else {
                currentFamily = nil
            }
        } catch {
            errorMessage = "ユーザー情報の読み込みに失敗しました: \(error.localizedDescription)"
            print("Error loading user: \(error)")
        }
        
        isLoading = false
    }
    
    /// リアルタイム監視を開始
    func startObserving() async {
        guard let user = currentUser,
              let familyId = user.familyId else { return }
        
        stopObserving() // 既存のリスナーを停止
        
        listenerRegistration = firestoreService.observeTodayMealRequest(
            familyId: familyId
        ) { [weak self] mealRequest in
            Task { @MainActor in
                self?.mealRequest = mealRequest
            }
        }
    }
    
    /// リアルタイム監視を停止
    func stopObserving() {
        listenerRegistration?.remove()
        listenerRegistration = nil
    }
    
    // MARK: - データ更新
    
    /// 夕食の有無を更新
    func updateMealStatus(_ status: MealRequest.MealStatus) async {
        guard let user = currentUser,
              let familyId = user.familyId,
              let userId = Auth.auth().currentUser?.uid else {
            errorMessage = "家族グループが設定されていません"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            try await firestoreService.saveMealRequest(
                familyId: familyId,
                userId: userId,
                mealStatus: status,
                returnTime: mealRequest?.returnTime
            )
        } catch {
            errorMessage = "更新に失敗しました: \(error.localizedDescription)"
            print("Error updating meal status: \(error)")
        }
        
        isLoading = false
    }
    
    /// 帰宅時間を更新
    func updateReturnTime(_ time: String?) async {
        guard let user = currentUser,
              let familyId = user.familyId,
              let userId = Auth.auth().currentUser?.uid else {
            errorMessage = "家族グループが設定されていません"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            try await firestoreService.saveMealRequest(
                familyId: familyId,
                userId: userId,
                mealStatus: mealRequest?.mealStatus ?? .need,
                returnTime: time
            )
        } catch {
            errorMessage = "更新に失敗しました: \(error.localizedDescription)"
            print("Error updating return time: \(error)")
        }
        
        isLoading = false
    }
    
    /// 両方を一度に更新
    func updateMealRequest(
        mealStatus: MealRequest.MealStatus,
        returnTime: String?
    ) async {
        guard let user = currentUser,
              let familyId = user.familyId,
              let userId = Auth.auth().currentUser?.uid else {
            errorMessage = "家族グループが設定されていません"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            try await firestoreService.saveMealRequest(
                familyId: familyId,
                userId: userId,
                mealStatus: mealStatus,
                returnTime: returnTime
            )
        } catch {
            errorMessage = "更新に失敗しました: \(error.localizedDescription)"
            print("Error updating meal request: \(error)")
        }
        
        isLoading = false
    }
    
    /// ユーザー情報を再読み込み（家族設定後に呼び出す）
    func refreshUserData() async {
        if let userId = Auth.auth().currentUser?.uid {
            await loadUserData(userId: userId)
            await startObserving()
        }
    }
}
