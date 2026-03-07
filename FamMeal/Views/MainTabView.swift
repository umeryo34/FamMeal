//
//  MainTabView.swift
//  FamMeal
//
//  Created by 梅澤遼 on 2026/03/03.
//

import SwiftUI
import FirebaseAuth

struct MainTabView: View {
    var body: some View {
        TabView {
            HomeTab()
                .tabItem {
                    Label("ホーム", systemImage: "house.fill")
                }
            
            FamilyTab()
                .tabItem {
                    Label("家族", systemImage: "person.3.fill")
                }
            
            SettingTab()
                .tabItem {
                    Label("設定", systemImage: "gearshape.fill")
                }
        }
    }
}

// ホームタブ
struct HomeTab: View {
    @StateObject private var viewModel = MealViewModel()
    @State private var showingTimePicker = false
    @State private var selectedTime: Date = Date()
    
    // 入力内容を一時的に保持（子ども側のみ）
    @State private var draftMealStatus: MealRequest.MealStatus?
    @State private var draftReturnTime: String?
    @State private var showSuccessMessage = false
    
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
                                
                                // 家族名を表示
                                if let familyName = viewModel.currentFamily?.familyName {
                                    Text(familyName)
                                        .font(.system(size: 20, weight: .medium))
                                        .foregroundColor(.secondary)
                                        .padding(.top, 5)
                                }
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
                            
                            // 家族グループ未設定の場合
                            if viewModel.currentUser?.familyId == nil {
                                VStack(spacing: 15) {
                                    Text("家族グループが設定されていません")
                                        .font(.system(size: 20, weight: .semibold))
                                        .foregroundColor(.secondary)
                                    
                                    Text("「設定」タブで家族グループを作成または参加してください")
                                        .font(.system(size: 16))
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                }
                                .padding()
                                .background(Color(.systemBackground))
                                .cornerRadius(20)
                                .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                            } else {
                                // メインカード（子ども側は編集可能、親側は表示のみ）
                                if viewModel.currentUser?.role == .child {
                                    // 子ども側：入力カード
                                    MealInputCard(
                                        currentMealRequest: viewModel.mealRequest,
                                        draftMealStatus: $draftMealStatus,
                                        draftReturnTime: $draftReturnTime,
                                        showingTimePicker: $showingTimePicker,
                                        selectedTime: $selectedTime,
                                        onSend: {
                                            Task {
                                                await sendMealRequest()
                                            }
                                        },
                                        isLoading: viewModel.isLoading
                                    )
                                } else if viewModel.currentUser?.role == .parent {
                                    // 親側：表示のみ
                                    if let mealRequest = viewModel.mealRequest {
                                        MealRequestDisplayCard(mealRequest: mealRequest)
                                    } else {
                                        Text("まだ情報がありません")
                                            .font(.system(size: 24))
                                            .foregroundColor(.secondary)
                                            .padding()
                                    }
                                }
                            }
                            
                            Spacer(minLength: 20)
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 100) // 送信ボタンのスペース
                    }
                }
            }
            .navigationTitle("ホーム")
            .navigationBarTitleDisplayMode(.inline)
            .overlay(alignment: .bottom) {
                // 送信ボタン（子ども側のみ、画面下部に固定）
                if viewModel.currentUser?.role == .child && viewModel.currentUser?.familyId != nil {
                    VStack {
                        if showSuccessMessage {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                Text("送信しました！")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.green)
                            }
                            .padding()
                            .background(Color.green.opacity(0.1))
                            .cornerRadius(10)
                            .padding(.horizontal, 20)
                            .padding(.bottom, 10)
                        }
                        
                        Button(action: {
                            Task {
                                await sendMealRequest()
                            }
                        }) {
                            HStack {
                                Image(systemName: "paperplane.fill")
                                    .font(.system(size: 20))
                                Text("家族に送信")
                                    .font(.system(size: 28, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                            .background(
                                (draftMealStatus != nil || draftReturnTime != nil || viewModel.mealRequest != nil) 
                                ? Color.blue 
                                : Color.gray
                            )
                            .cornerRadius(20)
                        }
                        .disabled(
                            viewModel.isLoading || 
                            (draftMealStatus == nil && draftReturnTime == nil && viewModel.mealRequest == nil)
                        )
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                    }
                    .background(
                        Color(.systemGroupedBackground)
                            .shadow(color: Color.black.opacity(0.1), radius: 10, y: -5)
                    )
                }
            }
            .sheet(isPresented: $showingTimePicker) {
                TimePickerView(
                    selectedTime: $selectedTime,
                    onSave: { timeString in
                        draftReturnTime = timeString
                    }
                )
            }
            .task {
                if let userId = Auth.auth().currentUser?.uid {
                    await viewModel.loadUserData(userId: userId)
                    await viewModel.startObserving()
                }
            }
            .onChange(of: viewModel.mealRequest?.id) { oldValue, newValue in
                // 既存のデータがある場合は、ドラフトを初期化
                if viewModel.mealRequest != nil {
                    draftMealStatus = nil
                    draftReturnTime = nil
                }
            }
        }
    }
    
    private func sendMealRequest() async {
        // ドラフトまたは既存のデータを使用
        let mealStatus = draftMealStatus ?? viewModel.mealRequest?.mealStatus ?? .need
        let returnTime = draftReturnTime ?? viewModel.mealRequest?.returnTime
        
        await viewModel.updateMealRequest(
            mealStatus: mealStatus,
            returnTime: returnTime
        )
        
        // 送信成功時にメッセージを表示
        if viewModel.errorMessage == nil {
            showSuccessMessage = true
            draftMealStatus = nil
            draftReturnTime = nil
            
            // 3秒後にメッセージを消す
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                showSuccessMessage = false
            }
        }
    }
}

// 家族タブ
struct FamilyTab: View {
    @StateObject private var mealViewModel = MealViewModel()
    
    var body: some View {
        FamilyView(mealViewModel: mealViewModel)
            .onAppear {
                // タブが表示されるたびにユーザー情報を再読み込み
                Task {
                    if let userId = Auth.auth().currentUser?.uid {
                        await mealViewModel.loadUserData(userId: userId)
                        await mealViewModel.startObserving()
                    }
                }
            }
    }
}

// 設定タブ
struct SettingTab: View {
    @StateObject private var mealViewModel = MealViewModel()
    
    var body: some View {
        NavigationView {
            FamilySettingView(mealViewModel: mealViewModel)
        }
        .onAppear {
            // タブが表示されるたびにユーザー情報を再読み込み
            Task {
                if let userId = Auth.auth().currentUser?.uid {
                    await mealViewModel.loadUserData(userId: userId)
                    await mealViewModel.startObserving()
                }
            }
        }
    }
}

// 入力カード（子ども側用）
struct MealInputCard: View {
    let currentMealRequest: MealRequest?
    @Binding var draftMealStatus: MealRequest.MealStatus?
    @Binding var draftReturnTime: String?
    @Binding var showingTimePicker: Bool
    @Binding var selectedTime: Date
    let onSend: () -> Void
    let isLoading: Bool
    
    // 表示用のステータス（ドラフト優先、なければ既存データ）
    private var displayMealStatus: MealRequest.MealStatus {
        draftMealStatus ?? currentMealRequest?.mealStatus ?? .need
    }
    
    private var displayReturnTime: String? {
        draftReturnTime ?? currentMealRequest?.returnTime
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // 夕食の有無
            VStack(spacing: 15) {
                Text("夕食")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.secondary)
                
                HStack(spacing: 30) {
                    MealStatusSelectButton(
                        status: .need,
                        isSelected: displayMealStatus == .need,
                        action: {
                            draftMealStatus = .need
                        }
                    )
                    
                    MealStatusSelectButton(
                        status: .noNeed,
                        isSelected: displayMealStatus == .noNeed,
                        action: {
                            draftMealStatus = .noNeed
                        }
                    )
                }
            }
            
            // 帰宅時間
            VStack(spacing: 10) {
                Text("帰宅予定")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.secondary)
                
                if let returnTime = displayReturnTime {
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
                    Button(action: {
                        showingTimePicker = true
                    }) {
                        Text("タップして設定")
                            .font(.system(size: 32, weight: .medium))
                            .foregroundColor(.blue)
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

// 表示カード（親側用）
struct MealRequestDisplayCard: View {
    let mealRequest: MealRequest
    
    var body: some View {
        VStack(spacing: 20) {
            // 夕食の有無
            VStack(spacing: 15) {
                Text("夕食")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.secondary)
                
                HStack(spacing: 30) {
                    MealStatusDisplay(status: mealRequest.mealStatus)
                }
            }
            
            // 帰宅時間
            VStack(spacing: 10) {
                Text("帰宅予定")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.secondary)
                
                if let returnTime = mealRequest.returnTime {
                    Text(returnTime)
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundColor(.blue)
                } else {
                    Text("未設定")
                        .font(.system(size: 32, weight: .medium))
                        .foregroundColor(.gray)
                }
            }
        }
        .padding(25)
        .background(Color(.systemBackground))
        .cornerRadius(25)
        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
    }
}

// 夕食ステータス選択ボタン（入力用、送信前はローカル状態のみ更新）
struct MealStatusSelectButton: View {
    let status: MealRequest.MealStatus
    let isSelected: Bool
    let action: () -> Void
    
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
    MainTabView()
}
