// ConstantsTests.swift
// Constants, AppSettings 테스트 — 상수값 검증, 설정 저장/로드

import XCTest
@testable import SecureGallery

final class ConstantsTests: XCTestCase {

    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: "com.securegallery.settings")
        KeychainService.shared.saveRealPin(nil)
        KeychainService.shared.saveDecoyPin(nil)
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: "com.securegallery.settings")
        KeychainService.shared.saveRealPin(nil)
        KeychainService.shared.saveDecoyPin(nil)
        super.tearDown()
    }

    // MARK: - νₑ 정상 경로 — Constants

    func test_subscription_freePhotoLimit_is50() {
        XCTAssertEqual(Constants.Subscription.freePhotoLimit, 50)
    }

    func test_subscription_premiumPrice_notEmpty() {
        XCTAssertFalse(Constants.Subscription.premiumMonthlyPrice.isEmpty)
    }

    func test_autoLock_values_correct() {
        XCTAssertEqual(Constants.AutoLock.immediate, 0)
        XCTAssertEqual(Constants.AutoLock.thirtySeconds, 30)
        XCTAssertEqual(Constants.AutoLock.oneMinute, 60)
        XCTAssertEqual(Constants.AutoLock.fiveMinutes, 300)
        XCTAssertEqual(Constants.AutoLock.never, -1)
    }

    func test_storageKeys_notEmpty() {
        XCTAssertFalse(Constants.StorageKey.settings.isEmpty)
        XCTAssertFalse(Constants.StorageKey.photoManifest.isEmpty)
        XCTAssertFalse(Constants.StorageKey.albumManifest.isEmpty)
    }

    // MARK: - νₑ 정상 경로 — AppSettings

    func test_defaultSettings_correctValues() {
        let settings = AppSettings.defaultSettings

        XCTAssertFalse(settings.isPremium)
        XCTAssertTrue(settings.isBiometricEnabled)
        XCTAssertEqual(settings.freePhotoLimit, 50)
    }

    func test_settingsSaveAndLoad_roundTrip() {
        var settings = AppSettings.defaultSettings
        settings.isPremium = true
        settings.isBiometricEnabled = false
        settings.save()

        let loaded = AppSettings.load()

        XCTAssertTrue(loaded.isPremium)
        XCTAssertFalse(loaded.isBiometricEnabled)
    }

    func test_settingsPinFromKeychain_loaded() {
        KeychainService.shared.saveRealPin("9876")
        KeychainService.shared.saveDecoyPin("1111")

        let settings = AppSettings.load()

        XCTAssertEqual(settings.realPin, "9876")
        XCTAssertEqual(settings.decoyPin, "1111")
    }

    func test_settingsSaveRealPin_savesToKeychain() {
        let settings = AppSettings.defaultSettings
        settings.saveRealPin("4321")

        XCTAssertEqual(KeychainService.shared.loadRealPin(), "4321")
    }

    func test_settingsSaveDecoyPin_savesToKeychain() {
        let settings = AppSettings.defaultSettings
        settings.saveDecoyPin("0000")

        XCTAssertEqual(KeychainService.shared.loadDecoyPin(), "0000")
    }

    // MARK: - νμ 예외 경로

    func test_settingsLoad_noSavedData_returnsDefault() {
        let settings = AppSettings.load()

        XCTAssertFalse(settings.isPremium)
        XCTAssertTrue(settings.isBiometricEnabled)
    }

    func test_settingsPins_notSet_returnNil() {
        let settings = AppSettings.load()

        XCTAssertNil(settings.realPin)
        XCTAssertNil(settings.decoyPin)
    }

    // MARK: - ντ 경계 경로

    func test_settingsCodable_pinNotIncluded() throws {
        // PIN은 Keychain에 저장되므로 Codable에 포함되지 않아야 함
        KeychainService.shared.saveRealPin("secret")
        var settings = AppSettings.defaultSettings
        settings.save()

        let data = UserDefaults.standard.data(forKey: "com.securegallery.settings")!
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]

        XCTAssertNil(json["realPin"]) // Codable에 포함 안 됨
        XCTAssertNil(json["decoyPin"])
    }

    func test_settingsSaveMultipleTimes_lastWins() {
        var s1 = AppSettings.defaultSettings
        s1.isPremium = false
        s1.save()

        var s2 = AppSettings.defaultSettings
        s2.isPremium = true
        s2.save()

        let loaded = AppSettings.load()
        XCTAssertTrue(loaded.isPremium)
    }
}
