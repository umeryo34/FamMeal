//
//  RootView.swift
//  FamMeal
//
//  Created by 梅澤遼 on 2026/03/03.
//

import SwiftUI
import FirebaseAuth

struct RootView: View {
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var mealViewModel = MealViewModel()
    
    var body: some View {
        Group {
            if authViewModel.isAuthenticated {
                // 家族グループが設定されているか確認
                if mealViewModel.currentUser?.familyId != nil {
                    HomeView()
                } else {
                    FamilySetupView()
                }
            } else {
                LoginView()
            }
        }
        .onAppear {
            // 初期認証状態を確認
            authViewModel.isAuthenticated = Auth.auth().currentUser != nil
        }
    }
}

#Preview {
    RootView()
}
