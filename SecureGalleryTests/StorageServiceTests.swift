// StorageServiceTests.swift
// StorageService 테스트 — 매니페스트 CRUD, 백업/복구, 용량 계산

import XCTest
@testable import SecureGallery

final class StorageServiceTests: XCTestCase {

    private let storage = StorageService.shared

    override func setUp() {
        super.setUp()
        // 매니페스트 초기화
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.photoManifest)
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.photoManifest + ".backup")
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.albumManifest)
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.albumManifest + ".backup")
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.photoManifest)
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.photoManifest + ".backup")
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.albumManifest)
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.albumManifest + ".backup")
        super.tearDown()
    }

    private func makePhoto(name: String = "test", fileSize: Int64 = 1000) -> Photo {
        Photo(
            encryptedFileName: "\(name).enc",
            thumbnailFileName: "\(name)_thumb.enc",
            originalFileName: "\(name).jpg",
            fileSize: fileSize
        )
    }

    // MARK: - νₑ 정상 경로 (Happy Path) — 사진 매니페스트

    func test_saveAndLoadPhotoManifest_roundTrip() throws {
        let photos = [makePhoto(name: "a"), makePhoto(name: "b")]

        try storage.savePhotoManifest(photos)
        let loaded = storage.loadPhotoManifest()

        XCTAssertEqual(loaded.count, 2)
        XCTAssertEqual(loaded[0].originalFileName, "a.jpg")
        XCTAssertEqual(loaded[1].originalFileName, "b.jpg")
    }

    func test_savePhotoManifest_createsBackup() throws {
        // 1차 저장
        let firstBatch = [makePhoto(name: "first")]
        try storage.savePhotoManifest(firstBatch)

        // 2차 저장 — 1차가 백업으로 이동
        let secondBatch = [makePhoto(name: "second1"), makePhoto(name: "second2")]
        try storage.savePhotoManifest(secondBatch)

        // 메인 매니페스트는 2차
        let loaded = storage.loadPhotoManifest()
        XCTAssertEqual(loaded.count, 2)

        // 백업은 1차 데이터
        let backupKey = Constants.StorageKey.photoManifest + ".backup"
        let backupData = UserDefaults.standard.data(forKey: backupKey)!
        let backupPhotos = try JSONDecoder().decode([Photo].self, from: backupData)
        XCTAssertEqual(backupPhotos.count, 1)
        XCTAssertEqual(backupPhotos[0].originalFileName, "first.jpg")
    }

    func test_loadPhotoManifest_corrupted_recoversFromBackup() throws {
        // 1차 저장 (백업 없음)
        let firstPhotos = [makePhoto(name: "first")]
        try storage.savePhotoManifest(firstPhotos)

        // 2차 저장 → 1차가 백업으로 이동
        let secondPhotos = [makePhoto(name: "recovered")]
        try storage.savePhotoManifest(secondPhotos)

        // 메인 매니페스트를 손상시킴
        UserDefaults.standard.set("corrupted data".data(using: .utf8), forKey: Constants.StorageKey.photoManifest)

        // 백업(1차 데이터)에서 복구
        let loaded = storage.loadPhotoManifest()
        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded[0].originalFileName, "first.jpg")
    }

    // MARK: - νₑ 정상 경로 — 앨범 매니페스트

    func test_saveAndLoadAlbumManifest_roundTrip() throws {
        let albums = [Album(name: "여행"), Album(name: "가족")]

        try storage.saveAlbumManifest(albums)
        let loaded = storage.loadAlbumManifest()

        XCTAssertEqual(loaded.count, 2)
        XCTAssertEqual(loaded[0].name, "여행")
        XCTAssertEqual(loaded[1].name, "가족")
    }

    func test_saveAlbumManifest_createsBackup() throws {
        let first = [Album(name: "첫번째")]
        try storage.saveAlbumManifest(first)

        let second = [Album(name: "두번째")]
        try storage.saveAlbumManifest(second)

        let loaded = storage.loadAlbumManifest()
        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded[0].name, "두번째")
    }

    func test_loadAlbumManifest_corrupted_recoversFromBackup() throws {
        // 1차 저장 (백업 없음)
        let firstAlbums = [Album(name: "첫번째")]
        try storage.saveAlbumManifest(firstAlbums)

        // 2차 저장 → 1차가 백업으로 이동
        let secondAlbums = [Album(name: "두번째")]
        try storage.saveAlbumManifest(secondAlbums)

        // 손상
        UserDefaults.standard.set("broken".data(using: .utf8), forKey: Constants.StorageKey.albumManifest)

        // 백업(1차)에서 복구
        let loaded = storage.loadAlbumManifest()
        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded[0].name, "첫번째")
    }

    // MARK: - νₑ 정상 경로 — 용량 계산

    func test_calculateTotalStorage_withPhotos_returnsSum() throws {
        let photos = [
            makePhoto(name: "a", fileSize: 1000),
            makePhoto(name: "b", fileSize: 2000),
            makePhoto(name: "c", fileSize: 3000)
        ]
        try storage.savePhotoManifest(photos)

        let total = storage.calculateTotalStorage()
        XCTAssertEqual(total, 6000)
    }

    // MARK: - νμ 예외 경로 (Error Path)

    func test_loadPhotoManifest_noData_returnsEmpty() {
        let loaded = storage.loadPhotoManifest()
        XCTAssertTrue(loaded.isEmpty)
    }

    func test_loadAlbumManifest_noData_returnsEmpty() {
        let loaded = storage.loadAlbumManifest()
        XCTAssertTrue(loaded.isEmpty)
    }

    func test_loadPhotoManifest_bothCorrupted_returnsEmpty() {
        // 메인과 백업 모두 손상
        UserDefaults.standard.set("bad".data(using: .utf8), forKey: Constants.StorageKey.photoManifest)
        UserDefaults.standard.set("bad".data(using: .utf8), forKey: Constants.StorageKey.photoManifest + ".backup")

        let loaded = storage.loadPhotoManifest()
        XCTAssertTrue(loaded.isEmpty)
    }

    func test_loadAlbumManifest_bothCorrupted_returnsEmpty() {
        UserDefaults.standard.set("bad".data(using: .utf8), forKey: Constants.StorageKey.albumManifest)
        UserDefaults.standard.set("bad".data(using: .utf8), forKey: Constants.StorageKey.albumManifest + ".backup")

        let loaded = storage.loadAlbumManifest()
        XCTAssertTrue(loaded.isEmpty)
    }

    func test_calculateTotalStorage_noPhotos_returnsZero() {
        let total = storage.calculateTotalStorage()
        XCTAssertEqual(total, 0)
    }

    // MARK: - ντ 경계 경로 (Edge Case)

    func test_savePhotoManifest_emptyArray_savesSuccessfully() throws {
        try storage.savePhotoManifest([])
        let loaded = storage.loadPhotoManifest()
        XCTAssertTrue(loaded.isEmpty)
    }

    func test_savePhotoManifest_manyPhotos_performsWell() throws {
        let photos = (0..<500).map { makePhoto(name: "p\($0)", fileSize: Int64($0 * 100)) }

        let start = CFAbsoluteTimeGetCurrent()
        try storage.savePhotoManifest(photos)
        let loaded = storage.loadPhotoManifest()
        let elapsed = CFAbsoluteTimeGetCurrent() - start

        XCTAssertEqual(loaded.count, 500)
        XCTAssertLessThan(elapsed, 1.0)
    }

    func test_storageError_descriptions_notEmpty() {
        XCTAssertFalse(StorageError.imageConversionFailed.errorDescription!.isEmpty)
        XCTAssertFalse(StorageError.thumbnailGenerationFailed.errorDescription!.isEmpty)
        XCTAssertFalse(StorageError.fileNotFound.errorDescription!.isEmpty)
        XCTAssertFalse(StorageError.storageFull.errorDescription!.isEmpty)
    }

    func test_savePhotoManifest_overwritesPrevious() throws {
        try storage.savePhotoManifest([makePhoto(name: "old")])
        try storage.savePhotoManifest([makePhoto(name: "new1"), makePhoto(name: "new2")])

        let loaded = storage.loadPhotoManifest()
        XCTAssertEqual(loaded.count, 2)
        XCTAssertEqual(loaded[0].originalFileName, "new1.jpg")
    }
}
