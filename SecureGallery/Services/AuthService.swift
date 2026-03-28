import Foundation
import LocalAuthentication

/// 생체 인증 및 PIN 인증 서비스
@MainActor
final class AuthService: ObservableObject {
    @Published var isAuthenticated = false
    @Published var isDecoyMode = false

    private let context = LAContext()

    /// 생체 인증 가능 여부 확인
    var canUseBiometrics: Bool {
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    /// 생체 인증 타입 문자열
    var biometricTypeLabel: String {
        let ctx = LAContext()
        var error: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return "생체 인증"
        }
        switch ctx.biometryType {
        case .faceID:
            return "Face ID"
        case .touchID:
            return "Touch ID"
        case .opticID:
            return "Optic ID"
        @unknown default:
            return "생체 인증"
        }
    }

    /// Face ID / Touch ID 인증 실행
    @MainActor
    func authenticateWithBiometrics() async -> Bool {
        let ctx = LAContext()
        ctx.localizedCancelTitle = "PIN 입력"

        var error: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return false
        }

        do {
            let success = try await ctx.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "갤러리에 접근하려면 인증이 필요합니다"
            )
            if success {
                isAuthenticated = true
                isDecoyMode = false
            }
            return success
        } catch {
            return false
        }
    }

    /// PIN 인증 실행
    /// - Returns: `true`면 정상 인증, `false`면 실패. 디코이 PIN이면 isDecoyMode 활성화.
    @MainActor
    func authenticateWithPin(_ enteredPin: String, settings: AppSettings) -> Bool {
        // 디코이 PIN 확인
        if let decoyPin = settings.decoyPin, enteredPin == decoyPin {
            isAuthenticated = true
            isDecoyMode = true
            return true
        }

        // 실제 PIN 확인
        if let realPin = settings.realPin, enteredPin == realPin {
            isAuthenticated = true
            isDecoyMode = false
            return true
        }

        return false
    }

    /// 로그아웃 (앱 잠금)
    @MainActor
    func lock() {
        isAuthenticated = false
        isDecoyMode = false
    }
}
