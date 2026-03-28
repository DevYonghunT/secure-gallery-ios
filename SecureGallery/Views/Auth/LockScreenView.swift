import SwiftUI

/// 앱 잠금 화면 (Face ID / PIN 인증)
struct LockScreenView: View {
    @ObservedObject var authService: AuthService
    @State private var pinInput = ""
    @State private var showPinField = false
    @State private var errorText = ""
    @State private var isAuthenticating = false
    @State private var settings = AppSettings.load()

    var body: some View {
        ZStack {
            Constants.Design.backgroundColor
                .ignoresSafeArea()

            VStack(spacing: 40) {
                Spacer()

                // 로고 영역
                VStack(spacing: 16) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(Constants.Design.accentColor)

                    Text("SecureGallery")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)

                    Text("안전한 사진 보관함")
                        .font(.subheadline)
                        .foregroundStyle(.gray)
                }

                Spacer()

                // 인증 버튼 영역
                if showPinField {
                    pinInputSection
                } else {
                    biometricSection
                }

                Spacer()
            }
            .padding()
        }
        .onAppear {
            // PIN 변경 후 재진입 시 최신 설정 반영
            settings = AppSettings.load()
            attemptBiometricAuth()
        }
    }

    // MARK: - 생체 인증 섹션

    private var biometricSection: some View {
        VStack(spacing: 20) {
            if settings.isBiometricEnabled && authService.canUseBiometrics {
                Button {
                    attemptBiometricAuth()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: biometricIconName)
                            .font(.title2)
                        Text("\(authService.biometricTypeLabel)로 잠금 해제")
                            .fontWeight(.semibold)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Constants.Design.accentColor)
                    .clipShape(RoundedRectangle(cornerRadius: Constants.Design.cornerRadius))
                }
                .disabled(isAuthenticating)
            }

            if settings.realPin != nil {
                Button {
                    showPinField = true
                } label: {
                    Text("PIN으로 잠금 해제")
                        .fontWeight(.medium)
                        .foregroundStyle(Constants.Design.accentColor)
                }
            }

            if !errorText.isEmpty {
                Text(errorText)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }

    // MARK: - PIN 입력 섹션

    private var pinInputSection: some View {
        VStack(spacing: 20) {
            SecureField("PIN 입력", text: $pinInput)
                .textFieldStyle(.plain)
                .keyboardType(.numberPad)
                .font(.title3)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .padding()
                .background(Constants.Design.surfaceColor)
                .clipShape(RoundedRectangle(cornerRadius: Constants.Design.cornerRadius))

            Button {
                authenticateWithPin()
            } label: {
                Text("확인")
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Constants.Design.accentColor)
                    .clipShape(RoundedRectangle(cornerRadius: Constants.Design.cornerRadius))
            }

            Button {
                showPinField = false
                pinInput = ""
                errorText = ""
            } label: {
                Text("뒤로")
                    .foregroundStyle(.gray)
            }

            if !errorText.isEmpty {
                Text(errorText)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .frame(maxWidth: 280)
    }

    // MARK: - 인증 로직

    /// 생체 인증 시도
    private func attemptBiometricAuth() {
        guard settings.isBiometricEnabled else { return }
        guard authService.canUseBiometrics else { return }
        isAuthenticating = true

        Task {
            let success = await authService.authenticateWithBiometrics()
            isAuthenticating = false
            if !success {
                errorText = "인증에 실패했습니다"
            }
        }
    }

    /// PIN 인증 시도
    private func authenticateWithPin() {
        let success = authService.authenticateWithPin(pinInput, settings: settings)
        if !success {
            errorText = "PIN이 올바르지 않습니다"
            pinInput = ""
        }
    }

    /// 생체 인증 아이콘
    private var biometricIconName: String {
        switch authService.biometricTypeLabel {
        case "Face ID":
            return "faceid"
        case "Touch ID":
            return "touchid"
        default:
            return "lock.fill"
        }
    }
}
