import Foundation
import Security

/// Keychain을 통한 민감 데이터 저장 서비스
/// PIN 등 보안 민감 정보를 안전하게 저장/로드/삭제
final class KeychainService {
    /// 싱글톤 인스턴스
    static let shared = KeychainService()

    /// Keychain 서비스 식별자
    private let serviceName = "com.entangle.securegallery"

    /// Keychain 계정 키
    private enum AccountKey {
        static let realPin = "realPin"
        static let decoyPin = "decoyPin"
    }

    private init() {}

    // MARK: - PIN 저장

    /// 실제 PIN 저장
    /// - Parameter pin: 저장할 PIN 문자열 (nil이면 삭제)
    func saveRealPin(_ pin: String?) {
        if let pin = pin {
            save(value: pin, forAccount: AccountKey.realPin)
        } else {
            delete(forAccount: AccountKey.realPin)
        }
    }

    /// 디코이 PIN 저장
    /// - Parameter pin: 저장할 디코이 PIN 문자열 (nil이면 삭제)
    func saveDecoyPin(_ pin: String?) {
        if let pin = pin {
            save(value: pin, forAccount: AccountKey.decoyPin)
        } else {
            delete(forAccount: AccountKey.decoyPin)
        }
    }

    /// 실제 PIN 로드
    /// - Returns: 저장된 PIN 문자열 또는 nil
    func loadRealPin() -> String? {
        load(forAccount: AccountKey.realPin)
    }

    /// 디코이 PIN 로드
    /// - Returns: 저장된 디코이 PIN 문자열 또는 nil
    func loadDecoyPin() -> String? {
        load(forAccount: AccountKey.decoyPin)
    }

    // MARK: - Keychain 기본 연산

    /// Keychain에 문자열 값 저장
    private func save(value: String, forAccount account: String) {
        guard let data = value.data(using: .utf8) else { return }

        // 기존 항목 삭제 후 새로 저장
        delete(forAccount: account)

        let query: [String: AnyObject] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName as AnyObject,
            kSecAttrAccount as String: account as AnyObject,
            kSecValueData as String: data as AnyObject,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        if status != errSecSuccess {
            // 저장 실패 로깅 (프로덕션에서는 적절한 로거 사용)
            debugPrint("[KeychainService] 저장 실패: \(status)")
        }
    }

    /// Keychain에서 문자열 값 로드
    private func load(forAccount account: String) -> String? {
        let query: [String: AnyObject] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName as AnyObject,
            kSecAttrAccount as String: account as AnyObject,
            kSecReturnData as String: kCFBooleanTrue,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }
        return value
    }

    /// Keychain에서 항목 삭제
    @discardableResult
    private func delete(forAccount account: String) -> Bool {
        let query: [String: AnyObject] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName as AnyObject,
            kSecAttrAccount as String: account as AnyObject
        ]

        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    // MARK: - 마이그레이션

    /// UserDefaults에 평문 저장된 PIN을 Keychain으로 마이그레이션
    /// 기존 AppSettings에 PIN이 있으면 Keychain으로 이동하고 UserDefaults에서 제거
    func migrateFromUserDefaultsIfNeeded() {
        let settingsKey = "com.securegallery.settings"
        guard let data = UserDefaults.standard.data(forKey: settingsKey),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return
        }

        var needsMigration = false

        // 실제 PIN 마이그레이션
        if let realPin = json["realPin"] as? String, loadRealPin() == nil {
            saveRealPin(realPin)
            needsMigration = true
        }

        // 디코이 PIN 마이그레이션
        if let decoyPin = json["decoyPin"] as? String, loadDecoyPin() == nil {
            saveDecoyPin(decoyPin)
            needsMigration = true
        }

        // UserDefaults에서 PIN 필드 제거 (설정 재저장)
        if needsMigration {
            var mutableJson = json
            mutableJson.removeValue(forKey: "realPin")
            mutableJson.removeValue(forKey: "decoyPin")
            if let updatedData = try? JSONSerialization.data(withJSONObject: mutableJson) {
                UserDefaults.standard.set(updatedData, forKey: settingsKey)
            }
        }
    }
}
