import Foundation

/// 설정 뷰모델
@MainActor
final class SettingsViewModel: ObservableObject {
    /// 현재 앱 설정
    @Published var settings: AppSettings
    /// Face ID/Touch ID 토글
    @Published var isBiometricEnabled: Bool {
        didSet {
            settings.isBiometricEnabled = isBiometricEnabled
            settings.save()
        }
    }
    /// 자동 잠금 시간 (초)
    @Published var autoLockInterval: Int {
        didSet {
            UserDefaults.standard.set(autoLockInterval, forKey: autoLockKey)
        }
    }

    private let autoLockKey = "com.securegallery.autoLockInterval"
    private let authService: AuthService

    /// 저장된 사진 수
    var photoCount: Int {
        StorageService.shared.loadPhotoManifest().count
    }

    /// 전체 사용 용량 (포맷팅된 문자열)
    var formattedStorageUsage: String {
        let bytes = StorageService.shared.calculateTotalStorage()
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    /// 생체 인증 라벨
    var biometricLabel: String {
        authService.biometricTypeLabel
    }

    /// 생체 인증 사용 가능 여부
    var canUseBiometrics: Bool {
        authService.canUseBiometrics
    }

    init(authService: AuthService) {
        self.authService = authService
        let loaded = AppSettings.load()
        self.settings = loaded
        self.isBiometricEnabled = loaded.isBiometricEnabled
        self.autoLockInterval = UserDefaults.standard.integer(forKey: autoLockKey)
        if self.autoLockInterval == 0 {
            // 기본값: 즉시 잠금
            self.autoLockInterval = Constants.AutoLock.immediate
        }
    }

    /// 자동 잠금 간격 표시 문자열
    var autoLockLabel: String {
        switch autoLockInterval {
        case Constants.AutoLock.immediate:
            return "즉시"
        case Constants.AutoLock.thirtySeconds:
            return "30초"
        case Constants.AutoLock.oneMinute:
            return "1분"
        case Constants.AutoLock.fiveMinutes:
            return "5분"
        case Constants.AutoLock.never:
            return "사용 안 함"
        default:
            return "\(autoLockInterval)초"
        }
    }

    /// 프리미엄 상태
    var isPremium: Bool {
        settings.isPremium
    }

    /// 무료 사용자 남은 저장 수
    var remainingFreeSlots: String {
        if settings.isPremium {
            return "무제한"
        }
        let remaining = max(0, Constants.Subscription.freePhotoLimit - photoCount)
        return "\(remaining) / \(Constants.Subscription.freePhotoLimit)"
    }
}
