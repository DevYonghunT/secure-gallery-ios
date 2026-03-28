import Foundation
import CryptoKit

/// AES-GCM 암호화/복호화 서비스
final class CryptoService {
    /// 싱글톤 인스턴스
    static let shared = CryptoService()

    /// 암호화 키 저장용 Keychain 식별자
    private let keychainAccount = "com.securegallery.encryptionKey"

    private init() {}

    // MARK: - 키 관리

    /// 암호화 키를 가져오거나 새로 생성
    func getOrCreateKey() throws -> SymmetricKey {
        if let existingKeyData = loadKeyFromKeychain() {
            return SymmetricKey(data: existingKeyData)
        }
        let newKey = SymmetricKey(size: .bits256)
        try saveKeyToKeychain(newKey)
        return newKey
    }

    /// Keychain에서 키 로드
    private func loadKeyFromKeychain() -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess else { return nil }
        return result as? Data
    }

    /// Keychain에 키 저장
    private func saveKeyToKeychain(_ key: SymmetricKey) throws {
        let keyData = key.withUnsafeBytes { Data($0) }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: keychainAccount,
            kSecValueData as String: keyData,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        // 기존 키가 있으면 삭제 후 재저장
        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw CryptoError.keychainSaveFailed
        }
    }

    // MARK: - 암호화 / 복호화

    /// 데이터를 AES-GCM으로 암호화
    /// - Parameter data: 원본 데이터
    /// - Returns: nonce(12) + ciphertext + tag(16) 결합 데이터
    func encrypt(_ data: Data) throws -> Data {
        let key = try getOrCreateKey()
        let sealedBox = try AES.GCM.seal(data, using: key)
        guard let combined = sealedBox.combined else {
            throw CryptoError.encryptionFailed
        }
        return combined
    }

    /// AES-GCM 암호화 데이터를 복호화
    /// - Parameter encryptedData: nonce + ciphertext + tag 결합 데이터
    /// - Returns: 원본 데이터
    func decrypt(_ encryptedData: Data) throws -> Data {
        let key = try getOrCreateKey()
        let sealedBox = try AES.GCM.SealedBox(combined: encryptedData)
        let decryptedData = try AES.GCM.open(sealedBox, using: key)
        return decryptedData
    }
}

// MARK: - 에러 타입

/// 암호화 관련 에러
enum CryptoError: LocalizedError {
    case keychainSaveFailed
    case encryptionFailed
    case decryptionFailed
    case keyNotFound

    var errorDescription: String? {
        switch self {
        case .keychainSaveFailed:
            return "암호화 키 저장에 실패했습니다"
        case .encryptionFailed:
            return "파일 암호화에 실패했습니다"
        case .decryptionFailed:
            return "파일 복호화에 실패했습니다"
        case .keyNotFound:
            return "암호화 키를 찾을 수 없습니다"
        }
    }
}
