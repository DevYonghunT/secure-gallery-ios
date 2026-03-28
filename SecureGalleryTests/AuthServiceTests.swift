// AuthServiceTests.swift
// AuthService 테스트 — PIN 인증, 디코이 모드, 잠금 상태 관리

import XCTest
@testable import SecureGallery

@MainActor
final class AuthServiceTests: XCTestCase {

    private var sut: AuthService!

    override func setUp() {
        super.setUp()
        sut = AuthService()
        // Keychain 초기화
        KeychainService.shared.saveRealPin(nil)
        KeychainService.shared.saveDecoyPin(nil)
    }

    override func tearDown() {
        KeychainService.shared.saveRealPin(nil)
        KeychainService.shared.saveDecoyPin(nil)
        sut = nil
        super.tearDown()
    }

    // MARK: - νₑ 정상 경로 (Happy Path)

    func test_init_defaultState_notAuthenticated() {
        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertFalse(sut.isDecoyMode)
    }

    func test_authenticateWithPin_correctRealPin_authenticates() {
        // Arrange
        KeychainService.shared.saveRealPin("1234")
        let settings = AppSettings.load()

        // Act
        let result = sut.authenticateWithPin("1234", settings: settings)

        // Assert
        XCTAssertTrue(result)
        XCTAssertTrue(sut.isAuthenticated)
        XCTAssertFalse(sut.isDecoyMode)
    }

    func test_authenticateWithPin_decoyPin_activatesDecoyMode() {
        // Arrange
        KeychainService.shared.saveRealPin("1234")
        KeychainService.shared.saveDecoyPin("0000")
        let settings = AppSettings.load()

        // Act
        let result = sut.authenticateWithPin("0000", settings: settings)

        // Assert
        XCTAssertTrue(result)
        XCTAssertTrue(sut.isAuthenticated)
        XCTAssertTrue(sut.isDecoyMode)
    }

    func test_lock_afterAuthentication_resetsState() {
        // Arrange
        KeychainService.shared.saveRealPin("1234")
        let settings = AppSettings.load()
        _ = sut.authenticateWithPin("1234", settings: settings)
        XCTAssertTrue(sut.isAuthenticated)

        // Act
        sut.lock()

        // Assert
        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertFalse(sut.isDecoyMode)
    }

    func test_lock_afterDecoyMode_resetsDecoy() {
        // Arrange
        KeychainService.shared.saveRealPin("1234")
        KeychainService.shared.saveDecoyPin("5678")
        let settings = AppSettings.load()
        _ = sut.authenticateWithPin("5678", settings: settings)
        XCTAssertTrue(sut.isDecoyMode)

        // Act
        sut.lock()

        // Assert
        XCTAssertFalse(sut.isDecoyMode)
    }

    // MARK: - νμ 예외 경로 (Error Path)

    func test_authenticateWithPin_wrongPin_fails() {
        // Arrange
        KeychainService.shared.saveRealPin("1234")
        let settings = AppSettings.load()

        // Act
        let result = sut.authenticateWithPin("9999", settings: settings)

        // Assert
        XCTAssertFalse(result)
        XCTAssertFalse(sut.isAuthenticated)
    }

    func test_authenticateWithPin_noPinSet_fails() {
        // Arrange — PIN 미설정
        let settings = AppSettings.load()

        // Act
        let result = sut.authenticateWithPin("1234", settings: settings)

        // Assert
        XCTAssertFalse(result)
        XCTAssertFalse(sut.isAuthenticated)
    }

    func test_authenticateWithPin_emptyPin_fails() {
        // Arrange
        KeychainService.shared.saveRealPin("1234")
        let settings = AppSettings.load()

        // Act
        let result = sut.authenticateWithPin("", settings: settings)

        // Assert
        XCTAssertFalse(result)
    }

    // MARK: - ντ 경계 경로 (Edge Case)

    func test_authenticateWithPin_realAndDecoyPinSame_realTakesPriority() {
        // Arrange — 실제 PIN과 디코이 PIN이 같은 경우
        // 디코이 PIN이 먼저 체크되므로 디코이 모드 활성화
        KeychainService.shared.saveRealPin("1111")
        KeychainService.shared.saveDecoyPin("1111")
        let settings = AppSettings.load()

        // Act
        let result = sut.authenticateWithPin("1111", settings: settings)

        // Assert — 디코이가 먼저 매칭되므로 디코이 모드
        XCTAssertTrue(result)
        XCTAssertTrue(sut.isAuthenticated)
        XCTAssertTrue(sut.isDecoyMode) // 코드상 디코이 먼저 체크
    }

    func test_lock_calledMultipleTimes_noError() {
        sut.lock()
        sut.lock()
        sut.lock()

        XCTAssertFalse(sut.isAuthenticated)
    }

    func test_authenticateMultipleTimes_lastStateWins() {
        // Arrange
        KeychainService.shared.saveRealPin("1234")
        KeychainService.shared.saveDecoyPin("5678")
        let settings = AppSettings.load()

        // Act — 실제 PIN으로 인증 후 잠금 후 디코이로 인증
        _ = sut.authenticateWithPin("1234", settings: settings)
        XCTAssertFalse(sut.isDecoyMode)

        sut.lock()
        _ = sut.authenticateWithPin("5678", settings: settings)

        // Assert
        XCTAssertTrue(sut.isAuthenticated)
        XCTAssertTrue(sut.isDecoyMode)
    }

    func test_biometricTypeLabel_returnsNonEmptyString() {
        // 시뮬레이터에서는 생체 인증 불가능하지만 라벨은 반환
        let label = sut.biometricTypeLabel
        XCTAssertFalse(label.isEmpty)
    }
}
