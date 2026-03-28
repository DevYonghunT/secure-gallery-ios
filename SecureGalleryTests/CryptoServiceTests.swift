// CryptoServiceTests.swift
// CryptoService 테스트 — AES-GCM 암호화/복호화, 키 관리

import XCTest
@testable import SecureGallery

final class CryptoServiceTests: XCTestCase {

    private let crypto = CryptoService.shared

    // MARK: - νₑ 정상 경로 (Happy Path)

    func test_encryptDecrypt_roundTrip_dataPreserved() throws {
        // Arrange
        let originalData = "Hello, SecureGallery!".data(using: .utf8)!

        // Act
        let encrypted = try crypto.encrypt(originalData)
        let decrypted = try crypto.decrypt(encrypted)

        // Assert
        XCTAssertEqual(decrypted, originalData)
        XCTAssertNotEqual(encrypted, originalData) // 암호화된 데이터는 원본과 달라야 함
    }

    func test_encryptDecrypt_imageData_roundTrip() throws {
        // Arrange — 실제 이미지 데이터 시뮬레이션 (1KB JPEG-like)
        let imageData = Data(repeating: 0xFF, count: 1024)

        // Act
        let encrypted = try crypto.encrypt(imageData)
        let decrypted = try crypto.decrypt(encrypted)

        // Assert
        XCTAssertEqual(decrypted, imageData)
    }

    func test_encrypt_producesLargerOutput() throws {
        // Arrange — AES-GCM은 nonce(12) + tag(16) 추가
        let data = Data(repeating: 0xAB, count: 100)

        // Act
        let encrypted = try crypto.encrypt(data)

        // Assert — 최소 28바이트(nonce+tag) 더 큼
        XCTAssertGreaterThan(encrypted.count, data.count)
        XCTAssertEqual(encrypted.count, data.count + 28) // nonce(12) + tag(16)
    }

    func test_encrypt_samePlaintext_differentCiphertext() throws {
        // Arrange
        let data = "same data".data(using: .utf8)!

        // Act — 같은 데이터를 두 번 암호화
        let encrypted1 = try crypto.encrypt(data)
        let encrypted2 = try crypto.encrypt(data)

        // Assert — AES-GCM은 랜덤 nonce → 매번 다른 결과
        XCTAssertNotEqual(encrypted1, encrypted2)

        // 둘 다 복호화하면 같은 원본
        let decrypted1 = try crypto.decrypt(encrypted1)
        let decrypted2 = try crypto.decrypt(encrypted2)
        XCTAssertEqual(decrypted1, decrypted2)
    }

    func test_getOrCreateKey_returnsKey() throws {
        let key = try crypto.getOrCreateKey()
        // SymmetricKey가 생성됨 (256비트 = 32바이트)
        key.withUnsafeBytes { bytes in
            XCTAssertEqual(bytes.count, 32)
        }
    }

    func test_getOrCreateKey_calledTwice_returnsSameKey() throws {
        let key1 = try crypto.getOrCreateKey()
        let key2 = try crypto.getOrCreateKey()

        // 같은 키가 반환되어야 함
        var data1 = Data()
        var data2 = Data()
        key1.withUnsafeBytes { data1 = Data($0) }
        key2.withUnsafeBytes { data2 = Data($0) }

        XCTAssertEqual(data1, data2)
    }

    // MARK: - νμ 예외 경로 (Error Path)

    func test_decrypt_corruptedData_throwsError() {
        // Arrange — 유효하지 않은 암호화 데이터
        let corruptedData = Data(repeating: 0x00, count: 50)

        // Assert
        XCTAssertThrowsError(try crypto.decrypt(corruptedData))
    }

    func test_decrypt_tooShortData_throwsError() {
        // Arrange — AES-GCM 최소 크기(nonce 12 + tag 16 = 28)보다 짧은 데이터
        let shortData = Data(repeating: 0x00, count: 10)

        // Assert
        XCTAssertThrowsError(try crypto.decrypt(shortData))
    }

    func test_decrypt_emptyData_throwsError() {
        // Arrange
        let emptyData = Data()

        // Assert
        XCTAssertThrowsError(try crypto.decrypt(emptyData))
    }

    // MARK: - ντ 경계 경로 (Edge Case)

    func test_encryptDecrypt_emptyData_roundTrip() throws {
        // Arrange
        let emptyData = Data()

        // Act
        let encrypted = try crypto.encrypt(emptyData)
        let decrypted = try crypto.decrypt(encrypted)

        // Assert
        XCTAssertEqual(decrypted, emptyData)
    }

    func test_encryptDecrypt_singleByte_roundTrip() throws {
        let singleByte = Data([0x42])

        let encrypted = try crypto.encrypt(singleByte)
        let decrypted = try crypto.decrypt(encrypted)

        XCTAssertEqual(decrypted, singleByte)
    }

    func test_encryptDecrypt_largeData_roundTrip() throws {
        // Arrange — 1MB 데이터
        let largeData = Data(repeating: 0xAB, count: 1_000_000)

        // Act
        let encrypted = try crypto.encrypt(largeData)
        let decrypted = try crypto.decrypt(encrypted)

        // Assert
        XCTAssertEqual(decrypted, largeData)
    }

    func test_encryptDecrypt_performance_1MBUnder1Second() throws {
        let data = Data(repeating: 0xCD, count: 1_000_000)

        let start = CFAbsoluteTimeGetCurrent()
        let encrypted = try crypto.encrypt(data)
        _ = try crypto.decrypt(encrypted)
        let elapsed = CFAbsoluteTimeGetCurrent() - start

        XCTAssertLessThan(elapsed, 1.0, "1MB 암호화/복호화가 1초를 초과함")
    }

    func test_cryptoError_descriptions_notEmpty() {
        XCTAssertFalse(CryptoError.keychainSaveFailed.errorDescription!.isEmpty)
        XCTAssertFalse(CryptoError.encryptionFailed.errorDescription!.isEmpty)
        XCTAssertFalse(CryptoError.decryptionFailed.errorDescription!.isEmpty)
        XCTAssertFalse(CryptoError.keyNotFound.errorDescription!.isEmpty)
    }
}
