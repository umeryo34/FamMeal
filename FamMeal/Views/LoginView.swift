//
//  LoginView.swift
//  FamMeal
//
//  Created by 梅澤遼 on 2026/03/03.
//

import SwiftUI
import FirebaseAuth

struct LoginView: View {
    @StateObject private var authViewModel = AuthViewModel()
    @State private var email = ""
    @State private var password = ""
    @State private var name = ""
    @State private var isSignUp = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 30) {
                        // タイトル
                        VStack(spacing: 10) {
                            Image(systemName: "house.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.blue)
                            Text("FamMeal")
                                .font(.system(size: 32, weight: .bold))
                        }
                        .padding(.top, 40)
                        
                        // エラーメッセージ
                        if let errorMessage = authViewModel.errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 16))
                                .foregroundColor(.red)
                                .padding()
                                .background(Color.red.opacity(0.1))
                                .cornerRadius(10)
                        }
                        
                        // フォーム
                        VStack(spacing: 20) {
                            if isSignUp {
                                // 新規登録フォーム（名前のみ）
                                TextField("名前", text: $name)
                                    .textFieldStyle(.roundedBorder)
                                    .font(.system(size: 20))
                            }
                            
                            TextField("メールアドレス", text: $email)
                                .textFieldStyle(.roundedBorder)
                                .keyboardType(.emailAddress)
                                .autocapitalization(.none)
                                .font(.system(size: 20))
                            
                            SecureField("パスワード", text: $password)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(size: 20))
                            
                            // ログイン/登録ボタン
                            Button(action: {
                                Task {
                                    if isSignUp {
                                        await authViewModel.signUp(
                                            email: email,
                                            password: password,
                                            name: name
                                        )
                                    } else {
                                        await authViewModel.signIn(email: email, password: password)
                                    }
                                }
                            }) {
                                Text(isSignUp ? "新規登録" : "ログイン")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 15)
                                    .background(Color.blue)
                                    .cornerRadius(15)
                            }
                            .disabled(authViewModel.isLoading || email.isEmpty || password.isEmpty || (isSignUp && name.isEmpty))
                            
                            // 匿名ログイン（簡易版）
                            Button(action: {
                                Task {
                                    await authViewModel.signInAnonymously()
                                }
                            }) {
                                Text("簡単ログイン（匿名）")
                                    .font(.system(size: 18))
                                    .foregroundColor(.blue)
                            }
                            .disabled(authViewModel.isLoading)
                            
                            // 切り替えボタン
                            Button(action: {
                                isSignUp.toggle()
                            }) {
                                Text(isSignUp ? "既にアカウントをお持ちの方はこちら" : "新規登録はこちら")
                                    .font(.system(size: 16))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                }
            }
            .navigationTitle("ログイン")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#Preview {
    LoginView()
}
