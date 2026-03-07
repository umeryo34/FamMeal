//
//  FamilySettingView.swift
//  FamMeal
//
//  Created by 梅澤遼 on 2026/03/03.
//

import SwiftUI

struct FamilySettingView: View {
    @StateObject private var authViewModel = AuthViewModel()
    @ObservedObject var mealViewModel: MealViewModel
    @State private var familyName = ""
    @State private var familyId = ""
    @State private var selectedRole: User.UserRole = .child
    @State private var errorMessage: String?
    @State private var isLoading = false
    @State private var createdFamilyId: String?
    @State private var showCopiedAlert = false
    @State private var showSuccessMessage = false
    
    @MainActor
    init(mealViewModel: MealViewModel? = nil) {
        if let mealViewModel = mealViewModel {
            _mealViewModel = ObservedObject(wrappedValue: mealViewModel)
        } else {
            _mealViewModel = ObservedObject(wrappedValue: MealViewModel())
        }
    }
    
    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()
            
            // 成功メッセージ（画面の真ん中に表示）
            if showSuccessMessage {
                VStack {
                    Spacer()
                    VStack(spacing: 15) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.green)
                        Text("家族に参加しました！")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.primary)
                        Text("ホームタブで情報を確認できます")
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                    }
                    .padding(30)
                    .background(Color(.systemBackground))
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 10)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black.opacity(0.3))
                .transition(.opacity)
                .zIndex(1)
            }
            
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
                        .padding(.top, 20)
                        
                        // エラーメッセージ
                        if let errorMessage = errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 16))
                                .foregroundColor(.red)
                                .padding()
                                .background(Color.red.opacity(0.1))
                                .cornerRadius(10)
                        }
                        
                        // 家族ID表示（作成後）
                        if let createdFamilyId = createdFamilyId {
                            VStack(spacing: 15) {
                                Text("家族ID")
                                    .font(.system(size: 20, weight: .semibold))
                                
                                HStack {
                                    Text(createdFamilyId)
                                        .font(.system(size: 24, weight: .bold, design: .monospaced))
                                        .foregroundColor(.blue)
                                        .padding()
                                        .background(Color.blue.opacity(0.1))
                                        .cornerRadius(10)
                                    
                                    Button(action: {
                                        UIPasteboard.general.string = createdFamilyId
                                        showCopiedAlert = true
                                    }) {
                                        Image(systemName: "doc.on.doc")
                                            .font(.system(size: 24))
                                            .foregroundColor(.blue)
                                            .padding()
                                            .background(Color.blue.opacity(0.1))
                                            .cornerRadius(10)
                                    }
                                }
                                
                                Text("このIDを家族に共有してください")
                                    .font(.system(size: 16))
                                    .foregroundColor(.secondary)
                                
                                if showCopiedAlert {
                                    Text("コピーしました！")
                                        .font(.system(size: 16))
                                        .foregroundColor(.green)
                                        .padding(.top, 5)
                                }
                            }
                            .padding()
                            .background(Color(.systemBackground))
                            .cornerRadius(20)
                            .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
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
    
    private func createFamily() async {
        isLoading = true
        errorMessage = nil
        showCopiedAlert = false
        showSuccessMessage = false
        
        do {
            let createdFamilyId = try await authViewModel.createFamily(familyName: familyName)
            // ユーザー情報を再読み込み
            await mealViewModel.refreshUserData()
            // 作成された家族IDを保存
            self.createdFamilyId = createdFamilyId
            showSuccessMessage = true
            print("家族を作成しました: \(createdFamilyId)")
        } catch {
            errorMessage = "家族の作成に失敗しました: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    private func joinFamily() async {
        isLoading = true
        errorMessage = nil
        showSuccessMessage = false
        
        do {
            try await authViewModel.joinFamily(familyId: familyId, role: selectedRole)
            // ユーザー情報を再読み込み
            await mealViewModel.refreshUserData()
            showSuccessMessage = true
            print("家族に参加しました")
            
            // 成功メッセージを3秒後に消す
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                showSuccessMessage = false
            }
        } catch {
            errorMessage = "家族への参加に失敗しました: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
}

#Preview {
    FamilySettingView()
}
