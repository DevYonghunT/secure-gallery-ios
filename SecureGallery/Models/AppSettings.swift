import Foundation

/// 앱 설정 모델
/// PIN은 Keychain에 저장되므로 Codable에 포함하지 않음
struct AppSettings: Codable {
    /// 프리미엄 사용자 여부
    var isPremium: Bool
    /// Face ID / Touch ID 사용 여부
    var isBiometricEnabled: Bool
    /// 무료 사용자 최대 사진 수
    let freePhotoLimit: Int
    /// 프리미엄 월 구독 가격 (표시용)
    let premiumPrice: String

    /// 실제 접근 PIN (Keychain에서 로드)
    var realPin: String? {
        get { KeychainService.shared.loadRealPin() }
    }

    /// 디코이 PIN (Keychain에서 로드)
    var decoyPin: String? {
        get { KeychainService.shared.loadDecoyPin() }
    }

    /// 기본 설정
    static let defaultSettings = AppSettings(
        isPremium: false,
        isBiometricEnabled: true,
        freePhotoLimit: 50,
        premiumPrice: "$2.99/월"
    )

    /// UserDefaults 저장 키
    private static let storageKey = "com.securegallery.settings"

    /// Codable 인코딩 키 (PIN 제외)
    private enum CodingKeys: String, CodingKey {
        case isPremium
        case isBiometricEnabled
        case freePhotoLimit
        case premiumPrice
    }

    /// UserDefaults에서 설정 불러오기
    /// 최초 호출 시 UserDefaults에 남아있던 평문 PIN을 Keychain으로 마이그레이션
    static func load() -> AppSettings {
        // 평문 PIN 마이그레이션 (최초 1회)
        KeychainService.shared.migrateFromUserDefaultsIfNeeded()

        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let settings = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return .defaultSettings
        }
        return settings
    }

    /// UserDefaults에 설정 저장 (PIN은 Keychain에 별도 저장)
    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: AppSettings.storageKey)
    }

    /// 실제 PIN 설정 (Keychain 저장)
    func saveRealPin(_ pin: String?) {
        KeychainService.shared.saveRealPin(pin)
    }

    /// 디코이 PIN 설정 (Keychain 저장)
    func saveDecoyPin(_ pin: String?) {
        KeychainService.shared.saveDecoyPin(pin)
    }
}
