import SwiftUI

/// 설정 뷰 (세 번째 탭)
struct SettingsView: View {
    @ObservedObject var authService: AuthService
    @StateObject private var viewModel: SettingsViewModel
    @EnvironmentObject var storeService: StoreService

    init(authService: AuthService) {
        self.authService = authService
        _viewModel = StateObject(wrappedValue: SettingsViewModel(authService: authService))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Constants.Design.backgroundColor
                    .ignoresSafeArea()

                List {
                    // MARK: - 보안 섹션
                    Section {
                        // Face ID / Touch ID 토글
                        if viewModel.canUseBiometrics {
                            Toggle(isOn: $viewModel.isBiometricEnabled) {
                                Label(viewModel.biometricLabel, systemImage: biometricIcon)
                                    .foregroundStyle(.white)
                            }
                            .tint(Constants.Design.accentColor)
                            .listRowBackground(Constants.Design.surfaceColor)
                        }

                        // 자동 잠금
                        Picker(selection: $viewModel.autoLockInterval) {
                            Text("즉시").tag(Constants.AutoLock.immediate)
                            Text("30초").tag(Constants.AutoLock.thirtySeconds)
                            Text("1분").tag(Constants.AutoLock.oneMinute)
                            Text("5분").tag(Constants.AutoLock.fiveMinutes)
                            Text("사용 안 함").tag(Constants.AutoLock.never)
                        } label: {
                            Label("자동 잠금", systemImage: "lock.fill")
                                .foregroundStyle(.white)
                        }
                        .listRowBackground(Constants.Design.surfaceColor)

                        // 앱 잠금
                        Button {
                            authService.lock()
                        } label: {
                            Label("지금 잠금", systemImage: "lock.shield")
                                .foregroundStyle(Constants.Design.accentColor)
                        }
                        .listRowBackground(Constants.Design.surfaceColor)
                    } header: {
                        Text("보안")
                            .foregroundStyle(Constants.Design.accentColor)
                    }

                    // MARK: - 저장소 섹션
                    Section {
                        HStack {
                            Label("사진 수", systemImage: "photo.stack")
                                .foregroundStyle(.white)
                            Spacer()
                            Text("\(viewModel.photoCount)")
                                .foregroundStyle(.gray)
                        }
                        .listRowBackground(Constants.Design.surfaceColor)

                        HStack {
                            Label("사용 용량", systemImage: "internaldrive")
                                .foregroundStyle(.white)
                            Spacer()
                            Text(viewModel.formattedStorageUsage)
                                .foregroundStyle(.gray)
                        }
                        .listRowBackground(Constants.Design.surfaceColor)

                        HStack {
                            Label("남은 저장", systemImage: "chart.bar")
                                .foregroundStyle(.white)
                            Spacer()
                            Text(viewModel.remainingFreeSlots)
                                .foregroundStyle(.gray)
                        }
                        .listRowBackground(Constants.Design.surfaceColor)
                    } header: {
                        Text("저장소")
                            .foregroundStyle(Constants.Design.accentColor)
                    }

                    // MARK: - 프리미엄 섹션
                    Section {
                        if viewModel.isPremium {
                            HStack {
                                Label("프리미엄 활성", systemImage: "crown.fill")
                                    .foregroundStyle(Constants.Design.secondaryAccent)
                                Spacer()
                                Text("활성")
                                    .foregroundStyle(Constants.Design.secondaryAccent)
                            }
                            .listRowBackground(Constants.Design.surfaceColor)
                        } else {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("프리미엄 업그레이드", systemImage: "crown")
                                    .foregroundStyle(Constants.Design.secondaryAccent)
                                    .font(.headline)

                                Text("무제한 저장 · 클라우드 백업 · 커스텀 테마")
                                    .font(.caption)
                                    .foregroundStyle(.gray)

                                // 구매 버튼
                                Button {
                                    Task {
                                        await storeService.purchasePremium()
                                    }
                                } label: {
                                    HStack {
                                        if storeService.isPurchasing {
                                            ProgressView()
                                                .tint(.white)
                                        } else {
                                            let priceText = storeService.premiumProduct?.displayPrice
                                                ?? Constants.Subscription.premiumMonthlyPrice
                                            Text("\(priceText)/월 구독하기")
                                                .fontWeight(.bold)
                                        }
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Constants.Design.secondaryAccent)
                                    .foregroundColor(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                                .buttonStyle(.plain)
                                .disabled(storeService.isPurchasing || storeService.premiumProduct == nil)

                                // 구매 복원
                                Button {
                                    Task {
                                        await storeService.restorePurchases()
                                    }
                                } label: {
                                    Text("이전 구매 복원")
                                        .font(.caption)
                                        .foregroundStyle(.gray)
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 8)
                            .listRowBackground(Constants.Design.surfaceColor)
                        }
                    } header: {
                        Text("구독")
                            .foregroundStyle(Constants.Design.accentColor)
                    }

                    // MARK: - 앱 정보 섹션
                    Section {
                        HStack {
                            Label("버전", systemImage: "info.circle")
                                .foregroundStyle(.white)
                            Spacer()
                            Text(Constants.App.version)
                                .foregroundStyle(.gray)
                        }
                        .listRowBackground(Constants.Design.surfaceColor)
                    } header: {
                        Text("앱 정보")
                            .foregroundStyle(Constants.Design.accentColor)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("설정")
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    /// 생체 인증 아이콘
    private var biometricIcon: String {
        switch viewModel.biometricLabel {
        case "Face ID": return "faceid"
        case "Touch ID": return "touchid"
        default: return "lock.fill"
        }
    }
}
