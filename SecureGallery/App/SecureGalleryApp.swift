import SwiftUI

/// SecureGallery 앱 진입점
@main
struct SecureGalleryApp: App {
    /// 인증 서비스 (앱 생명주기 동안 유지)
    @StateObject private var authService = AuthService()
    /// 인앱결제 서비스
    private let storeService = StoreService.shared
    /// 앱이 백그라운드로 갈 때 잠금 처리
    @Environment(\.scenePhase) private var scenePhase

    /// 자동 잠금 시간 (초)
    private var autoLockInterval: Int {
        UserDefaults.standard.integer(forKey: "com.securegallery.autoLockInterval")
    }

    /// 마지막 백그라운드 진입 시간
    @State private var backgroundEnteredAt: Date?

    var body: some Scene {
        WindowGroup {
            rootView
                .environmentObject(storeService)
                .preferredColorScheme(.dark)
                .onChange(of: scenePhase) { oldPhase, newPhase in
                    handleScenePhaseChange(from: oldPhase, to: newPhase)
                }
        }
    }

    /// 인증 상태에 따라 잠금 화면 또는 메인 뷰 표시
    @ViewBuilder
    private var rootView: some View {
        if authService.isAuthenticated {
            MainTabView(authService: authService)
        } else {
            LockScreenView(authService: authService)
        }
    }

    /// 씬 상태 변경 처리 (백그라운드 → 포그라운드 시 자동 잠금)
    private func handleScenePhaseChange(from oldPhase: ScenePhase, to newPhase: ScenePhase) {
        switch newPhase {
        case .background:
            backgroundEnteredAt = Date()
        case .active:
            if let bgTime = backgroundEnteredAt {
                let elapsed = Date().timeIntervalSince(bgTime)
                let lockInterval = autoLockInterval

                // 자동 잠금 (-1이면 잠금 안 함)
                if lockInterval >= 0 && Int(elapsed) >= lockInterval {
                    authService.lock()
                }
            }
            backgroundEnteredAt = nil
        case .inactive:
            break
        @unknown default:
            break
        }
    }
}
