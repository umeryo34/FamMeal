//
//  FamilyView.swift
//  FamMeal
//
//  Created by 梅澤遼 on 2026/03/03.
//

import SwiftUI

struct FamilyView: View {
    @ObservedObject var mealViewModel: MealViewModel
    private let firestoreService = FirestoreService.shared
    @State private var familyMembers: [User] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                if isLoading {
                    ProgressView()
                } else if let errorMessage = errorMessage {
                    VStack(spacing: 20) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 60))
                            .foregroundColor(.orange)
                        Text(errorMessage)
                            .font(.system(size: 18))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else if mealViewModel.currentUser?.familyId == nil {
                    VStack(spacing: 20) {
                        Image(systemName: "person.3.slash")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("家族グループが設定されていません")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(.secondary)
                        Text("「設定」タブで家族グループを作成または参加してください")
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    ScrollView {
                        VStack(spacing: 30) {
                            // 家族情報カード
                            if let family = mealViewModel.currentFamily {
                                FamilyInfoCard(family: family)
                            }
                            
                            // メンバー一覧
                            VStack(alignment: .leading, spacing: 15) {
                                Text("家族メンバー")
                                    .font(.system(size: 24, weight: .bold))
                                    .padding(.horizontal, 20)
                                
                                if familyMembers.isEmpty {
                                    Text("メンバーがいません")
                                        .font(.system(size: 16))
                                        .foregroundColor(.secondary)
                                        .padding()
                                        .frame(maxWidth: .infinity)
                                        .background(Color(.systemBackground))
                                        .cornerRadius(15)
                                        .padding(.horizontal, 20)
                                } else {
                                    ForEach(familyMembers) { member in
                                        FamilyMemberRow(member: member)
                                    }
                                    .padding(.horizontal, 20)
                                }
                            }
                            
                            Spacer(minLength: 20)
                        }
                        .padding(.top, 20)
                    }
                }
            }
            .navigationTitle("家族")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await loadFamilyMembers()
            }
            .refreshable {
                await loadFamilyMembers()
            }
        }
    }
    
    private func loadFamilyMembers() async {
        guard let familyId = mealViewModel.currentUser?.familyId else {
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            familyMembers = try await firestoreService.getFamilyMembers(familyId: familyId)
        } catch {
            errorMessage = "メンバー情報の読み込みに失敗しました: \(error.localizedDescription)"
            print("Error loading family members: \(error)")
        }
        
        isLoading = false
    }
}

// 家族情報カード
struct FamilyInfoCard: View {
    let family: Family
    
    var body: some View {
        VStack(spacing: 15) {
            HStack {
                Image(systemName: "house.fill")
                    .font(.system(size: 30))
                    .foregroundColor(.blue)
                Text("家族名")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.secondary)
                Spacer()
            }
            
            Text(family.familyName)
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            if let familyId = family.id {
                HStack {
                    Text("家族ID")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(familyId)
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(.blue)
                }
            }
        }
        .padding(20)
        .background(Color(.systemBackground))
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
        .padding(.horizontal, 20)
    }
}

// メンバー行
struct FamilyMemberRow: View {
    let member: User
    
    var body: some View {
        HStack(spacing: 15) {
            // アイコン
            ZStack {
                Circle()
                    .fill(member.role == .parent ? Color.blue.opacity(0.2) : Color.green.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Image(systemName: member.role == .parent ? "person.fill" : "person")
                    .font(.system(size: 24))
                    .foregroundColor(member.role == .parent ? .blue : .green)
            }
            
            // 名前と役割
            VStack(alignment: .leading, spacing: 5) {
                Text(member.name)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.primary)
                
                Text(member.role == .parent ? "親" : "子ども")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(15)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

#Preview {
    FamilyView(mealViewModel: MealViewModel())
}
