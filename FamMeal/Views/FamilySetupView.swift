//
//  FamilySetupView.swift
//  FamMeal
//
//  Created by 梅澤遼 on 2026/03/03.
//

import SwiftUI

struct FamilySetupView: View {
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var mealViewModel = MealViewModel()
    @State private var familyName = ""
    @State private var familyId = ""
    @State private var selectedRole: User.UserRole = .child
    @State private var errorMessage: String?
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 30) {
                        // タイトル
                        VStack(spacing: 10) {
                            Image(systemName: "person.3.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.blue)
                            Text("家族グループを設定")
                                .font(.system(size: 32, weight: .bold))
                                .foregroundColor(.primary)
                        }
                        .padding(.top, 40)
                        
                        // エラーメッセージ
                        if let errorMessage = errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 16))
                                .foregroundColor(.red)
                                .padding()
                                .background(Color.red.opacity(0.1))
                                .cornerRadius(10)
                        }
                        
                        // 家族を作成
                        VStack(spacing: 20) {
                            Text("新しい家族グループを作成")
                                .font(.system(size: 20, weight: .semibold))
                            
                            TextField("家族名", text: $familyName)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(size: 20))
                            
                            Button(action: {
                                Task {
                                    await createFamily()
                                }
                            }) {
                                Text("家族を作成")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 15)
                                    .background(Color.blue)
                                    .cornerRadius(15)
                            }
                            .disabled(isLoading || familyName.isEmpty)
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(20)
                        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                        
                        // または
                        HStack {
                            Rectangle()
                                .fill(Color.gray.opacity(0.3))
                                .frame(height: 1)
                            Text("または")
                                .font(.system(size: 16))
                                .foregroundColor(.secondary)
                            Rectangle()
                                .fill(Color.gray.opacity(0.3))
                                .frame(height: 1)
                        }
                        .padding(.horizontal, 20)
                        
                        // 家族IDを入力して参加
                        VStack(spacing: 20) {
                            Text("既存の家族グループに参加")
                                .font(.system(size: 20, weight: .semibold))
                            
                            TextField("家族ID", text: $familyId)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(size: 20))
                                .autocapitalization(.none)
                            
                            Picker("役割", selection: $selectedRole) {
                                Text("子ども").tag(User.UserRole.child)
                                Text("親").tag(User.UserRole.parent)
                            }
                            .pickerStyle(.segmented)
                            
                            Button(action: {
                                Task {
                                    await joinFamily()
                                }
                            }) {
                                Text("家族に参加")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 15)
                                    .background(Color.green)
                                    .cornerRadius(15)
                            }
                            .disabled(isLoading || familyId.isEmpty)
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(20)
                        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                    }
                    .padding(.horizontal, 20)
                }
            }
            .navigationTitle("家族設定")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    private func createFamily() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let createdFamilyId = try await authViewModel.createFamily(familyName: familyName)
            // ユーザー情報を再読み込み
            await mealViewModel.refreshUserData()
            print("家族を作成しました: \(createdFamilyId)")
        } catch {
            errorMessage = "家族の作成に失敗しました: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    private func joinFamily() async {
        isLoading = true
        errorMessage = nil
        
        do {
            try await authViewModel.joinFamily(familyId: familyId, role: selectedRole)
            // ユーザー情報を再読み込み
            await mealViewModel.refreshUserData()
            print("家族に参加しました")
        } catch {
            errorMessage = "家族への参加に失敗しました: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
}

#Preview {
    FamilySetupView()
}
