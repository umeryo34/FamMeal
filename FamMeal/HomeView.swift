//
//  HomeView.swift
//  FamMeal
//
//  Created by 梅澤遼 on 2026/03/03.
//

import SwiftUI
import FirebaseAuth

struct HomeView: View {
    @StateObject private var viewModel = MealViewModel()
    @State private var showingTimePicker = false
    @State private var selectedTime: Date = Date()
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                if viewModel.isLoading && viewModel.mealRequest == nil {
                    ProgressView()
                } else {
                    ScrollView {
                        VStack(spacing: 30) {
                            // タイトル
                            VStack(spacing: 10) {
                                Image(systemName: "house.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(.blue)
                                Text("今日の夕食")
                                    .font(.system(size: 32, weight: .bold))
                                    .foregroundColor(.primary)
                            }
                            .padding(.top, 20)
                            
                            // エラーメッセージ
                            if let errorMessage = viewModel.errorMessage {
                                Text(errorMessage)
                                    .font(.system(size: 16))
                                    .foregroundColor(.red)
                                    .padding()
                                    .background(Color.red.opacity(0.1))
                                    .cornerRadius(10)
                            }
                            
                            // メインカード（子ども側は編集可能、親側は表示のみ）
                            if let mealRequest = viewModel.mealRequest {
                                MealRequestCard(
                                    mealRequest: mealRequest,
                                    isEditable: viewModel.currentUser?.role == .child,
                                    viewModel: viewModel,
                                    showingTimePicker: $showingTimePicker,
                                    selectedTime: $selectedTime
                                )
                            } else {
                                // データがない場合（子ども側のみ表示）
                                if viewModel.currentUser?.role == .child {
                                    EmptyMealRequestCard(
                                        viewModel: viewModel,
                                        showingTimePicker: $showingTimePicker,
                                        selectedTime: $selectedTime
                                    )
                                } else if viewModel.currentUser?.role == .parent {
                                    Text("まだ情報がありません")
                                        .font(.system(size: 24))
                                        .foregroundColor(.secondary)
                                        .padding()
                                }
                            }
                            
                            Spacer(minLength: 20)
                        }
                        .padding(.horizontal, 20)
                    }
                }
            }
            .navigationTitle("ホーム")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingTimePicker) {
                TimePickerView(
                    selectedTime: $selectedTime,
                    onSave: { timeString in
                        Task {
                            await viewModel.updateReturnTime(timeString)
                        }
                    }
                )
            }
            .task {
                if let userId = Auth.auth().currentUser?.uid {
                    await viewModel.loadUserData(userId: userId)
                    await viewModel.startObserving()
                }
            }
        }
    }
}

// メインカード（夕食リクエスト表示・編集）
struct MealRequestCard: View {
    let mealRequest: MealRequest
    let isEditable: Bool
    @ObservedObject var viewModel: MealViewModel
    @Binding var showingTimePicker: Bool
    @Binding var selectedTime: Date
    
    var mealStatus: MealRequest.MealStatus {
        mealRequest.mealStatus
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // 夕食の有無
            VStack(spacing: 15) {
                Text("夕食")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.secondary)
                
                if isEditable {
                    // 子ども側：編集可能
                    HStack(spacing: 30) {
                        MealStatusButton(
                            status: .need,
                            isSelected: mealStatus == .need,
                            action: {
                                Task {
                                    await viewModel.updateMealStatus(.need)
                                }
                            },
                            viewModel: viewModel
                        )
                        
                        MealStatusButton(
                            status: .noNeed,
                            isSelected: mealStatus == .noNeed,
                            action: {
                                Task {
                                    await viewModel.updateMealStatus(.noNeed)
                                }
                            },
                            viewModel: viewModel
                        )
                    }
                } else {
                    // 親側：表示のみ
                    HStack(spacing: 30) {
                        MealStatusDisplay(status: mealStatus)
                    }
                }
            }
            
            // 帰宅時間
            VStack(spacing: 10) {
                Text("帰宅予定")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.secondary)
                
                if let returnTime = mealRequest.returnTime {
                    if isEditable {
                        // 子ども側：タップで編集
                        Button(action: {
                            // 既存の時間をDateに変換
                            if let date = parseTimeString(returnTime) {
                                selectedTime = date
                            }
                            showingTimePicker = true
                        }) {
                            Text(returnTime)
                                .font(.system(size: 48, weight: .bold, design: .rounded))
                                .foregroundColor(.blue)
                        }
                    } else {
                        // 親側：表示のみ
                        Text(returnTime)
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundColor(.blue)
                    }
                } else {
                    if isEditable {
                        // 子ども側：タップで設定
                        Button(action: {
                            showingTimePicker = true
                        }) {
                            Text("タップして設定")
                                .font(.system(size: 32, weight: .medium))
                                .foregroundColor(.blue)
                        }
                    } else {
                        // 親側：未設定表示
                        Text("未設定")
                            .font(.system(size: 32, weight: .medium))
                            .foregroundColor(.gray)
                    }
                }
            }
        }
        .padding(25)
        .background(Color(.systemBackground))
        .cornerRadius(25)
        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
    }
    
    private func parseTimeString(_ timeString: String) -> Date? {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        formatter.locale = Locale(identifier: "ja_JP")
        
        let components = timeString.split(separator: ":")
        guard components.count == 2,
              let hour = Int(components[0]),
              let minute = Int(components[1]) else {
            return nil
        }
        
        var calendar = Calendar.current
        calendar.locale = Locale(identifier: "ja_JP")
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: Date())
    }
}

// 空のカード（データがない場合、子ども側のみ）
struct EmptyMealRequestCard: View {
    @ObservedObject var viewModel: MealViewModel
    @Binding var showingTimePicker: Bool
    @Binding var selectedTime: Date
    
    var body: some View {
        VStack(spacing: 20) {
            Text("今日の情報を入力してください")
                .font(.system(size: 24, weight: .medium))
                .foregroundColor(.secondary)
            
            // 夕食の有無
            VStack(spacing: 15) {
                Text("夕食")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.secondary)
                
                HStack(spacing: 30) {
                    MealStatusButton(
                        status: .need,
                        isSelected: false,
                        action: {
                            Task {
                                await viewModel.updateMealStatus(.need)
                            }
                        },
                        viewModel: viewModel
                    )
                    
                    MealStatusButton(
                        status: .noNeed,
                        isSelected: false,
                        action: {
                            Task {
                                await viewModel.updateMealStatus(.noNeed)
                            }
                        },
                        viewModel: viewModel
                    )
                }
            }
            
            // 帰宅時間
            VStack(spacing: 10) {
                Text("帰宅予定")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.secondary)
                
                Button(action: {
                    showingTimePicker = true
                }) {
                    Text("タップして設定")
                        .font(.system(size: 32, weight: .medium))
                        .foregroundColor(.blue)
                }
            }
        }
        .padding(25)
        .background(Color(.systemBackground))
        .cornerRadius(25)
        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
    }
}

// 夕食ステータスボタン（子ども側用）
struct MealStatusButton: View {
    let status: MealRequest.MealStatus
    let isSelected: Bool
    let action: () -> Void
    @ObservedObject var viewModel: MealViewModel
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Image(systemName: isSelected ? (status == .need ? "checkmark.circle.fill" : "xmark.circle.fill") : "circle")
                    .font(.system(size: 50))
                Text(status == .need ? "あり" : "なし")
                    .font(.system(size: 28, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 25)
            .background(isSelected ? (status == .need ? Color.green.opacity(0.2) : Color.red.opacity(0.2)) : Color.gray.opacity(0.1))
            .foregroundColor(isSelected ? (status == .need ? .green : .red) : .gray)
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(isSelected ? (status == .need ? Color.green : Color.red) : Color.clear, lineWidth: 4)
            )
        }
        .disabled(viewModel.isLoading)
    }
}

// 夕食ステータス表示（親側用）
struct MealStatusDisplay: View {
    let status: MealRequest.MealStatus
    
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: status == .need ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.system(size: 50))
            Text(status == .need ? "あり" : "なし")
                .font(.system(size: 28, weight: .semibold))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 25)
        .background(status == .need ? Color.green.opacity(0.2) : Color.red.opacity(0.2))
        .foregroundColor(status == .need ? .green : .red)
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(status == .need ? Color.green : Color.red, lineWidth: 4)
        )
    }
}

// 時間選択ビュー
struct TimePickerView: View {
    @Binding var selectedTime: Date
    let onSave: (String) -> Void
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                DatePicker(
                    "帰宅時間",
                    selection: $selectedTime,
                    displayedComponents: .hourAndMinute
                )
                .datePickerStyle(.wheel)
                .labelsHidden()
                .padding()
                
                Button(action: {
                    let formatter = DateFormatter()
                    formatter.dateFormat = "HH:mm"
                    formatter.locale = Locale(identifier: "ja_JP")
                    onSave(formatter.string(from: selectedTime))
                    dismiss()
                }) {
                    Text("保存")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Color.blue)
                        .cornerRadius(15)
                }
                .padding(.horizontal, 20)
            }
            .padding()
            .navigationTitle("帰宅時間")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("キャンセル") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    HomeView()
}
