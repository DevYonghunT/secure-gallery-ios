// AlbumViewModelTests.swift
// AlbumViewModel 테스트 — 앨범 CRUD, 중복 검사, 사진 수 계산

import XCTest
@testable import SecureGallery

@MainActor
final class AlbumViewModelTests: XCTestCase {

    private var sut: AlbumViewModel!

    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.albumManifest)
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.albumManifest + ".backup")
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.photoManifest)
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.photoManifest + ".backup")
        sut = AlbumViewModel()
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.albumManifest)
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.albumManifest + ".backup")
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.photoManifest)
        UserDefaults.standard.removeObject(forKey: Constants.StorageKey.photoManifest + ".backup")
        sut = nil
        super.tearDown()
    }

    // MARK: - νₑ 정상 경로 (Happy Path)

    func test_init_emptyAlbums() {
        XCTAssertTrue(sut.albums.isEmpty)
    }

    func test_createAlbum_validName_addsAlbum() {
        sut.newAlbumName = "여행"

        sut.createAlbum()

        XCTAssertEqual(sut.albums.count, 1)
        XCTAssertEqual(sut.albums.first?.name, "여행")
        XCTAssertEqual(sut.newAlbumName, "") // 입력 초기화
        XCTAssertFalse(sut.isShowingCreateSheet)
    }

    func test_createAlbum_multipleAlbums_allAdded() {
        sut.newAlbumName = "앨범1"
        sut.createAlbum()
        sut.newAlbumName = "앨범2"
        sut.createAlbum()
        sut.newAlbumName = "앨범3"
        sut.createAlbum()

        XCTAssertEqual(sut.albums.count, 3)
    }

    func test_renameAlbum_changesName() {
        sut.newAlbumName = "원래"
        sut.createAlbum()
        let album = sut.albums.first!

        sut.renameAlbum(album, to: "새이름")

        XCTAssertEqual(sut.albums.first?.name, "새이름")
    }

    func test_deleteAlbum_removesAlbum() {
        sut.newAlbumName = "삭제대상"
        sut.createAlbum()
        XCTAssertEqual(sut.albums.count, 1)

        let album = sut.albums.first!
        sut.deleteAlbum(album)

        XCTAssertTrue(sut.albums.isEmpty)
    }

    func test_photoCount_withMatchingPhotos_returnsCorrectCount() throws {
        // Arrange — 앨범 생성
        sut.newAlbumName = "테스트앨범"
        sut.createAlbum()
        let album = sut.albums.first!

        // 해당 앨범에 속하는 사진 저장
        let photos = [
            Photo(encryptedFileName: "a.enc", thumbnailFileName: "a.enc", originalFileName: "a.jpg", albumId: album.id),
            Photo(encryptedFileName: "b.enc", thumbnailFileName: "b.enc", originalFileName: "b.jpg", albumId: album.id),
            Photo(encryptedFileName: "c.enc", thumbnailFileName: "c.enc", originalFileName: "c.jpg", albumId: nil) // 미분류
        ]
        try StorageService.shared.savePhotoManifest(photos)

        // Act
        let count = sut.photoCount(for: album)

        // Assert
        XCTAssertEqual(count, 2)
    }

    func test_loadAlbums_persistedData_loadsCorrectly() {
        // Arrange
        sut.newAlbumName = "영속"
        sut.createAlbum()

        // Act — 새 ViewModel로 로드
        let sut2 = AlbumViewModel()

        // Assert
        XCTAssertEqual(sut2.albums.count, 1)
        XCTAssertEqual(sut2.albums.first?.name, "영속")
    }

    // MARK: - νμ 예외 경로 (Error Path)

    func test_createAlbum_emptyName_showsError() {
        sut.newAlbumName = ""

        sut.createAlbum()

        XCTAssertTrue(sut.albums.isEmpty)
        XCTAssertNotNil(sut.errorMessage)
    }

    func test_createAlbum_duplicateName_showsError() {
        sut.newAlbumName = "중복"
        sut.createAlbum()

        sut.newAlbumName = "중복"
        sut.createAlbum()

        XCTAssertEqual(sut.albums.count, 1)
        XCTAssertNotNil(sut.errorMessage)
    }

    func test_deleteAlbum_nonExistent_noError() {
        let fakeAlbum = Album(name: "없는앨범")
        sut.deleteAlbum(fakeAlbum) // 에러 없이 무시

        XCTAssertTrue(sut.albums.isEmpty)
    }

    func test_renameAlbum_nonExistent_noError() {
        let fakeAlbum = Album(name: "없음")
        sut.renameAlbum(fakeAlbum, to: "새이름") // 에러 없이 무시
    }

    // MARK: - ντ 경계 경로 (Edge Case)

    func test_createAlbum_whitespaceOnlyName_showsError() {
        sut.newAlbumName = "   "

        sut.createAlbum()

        XCTAssertTrue(sut.albums.isEmpty)
        XCTAssertNotNil(sut.errorMessage)
    }

    func test_createAlbum_nameWithLeadingTrailingSpaces_trimmed() {
        sut.newAlbumName = "  여행사진  "

        sut.createAlbum()

        XCTAssertEqual(sut.albums.first?.name, "여행사진")
    }

    func test_createManyAlbums_allPersisted() {
        for i in 0..<50 {
            sut.newAlbumName = "앨범_\(i)"
            sut.createAlbum()
        }

        XCTAssertEqual(sut.albums.count, 50)

        // 새 인스턴스에서도 로드
        let sut2 = AlbumViewModel()
        XCTAssertEqual(sut2.albums.count, 50)
    }

    func test_photoCount_noPhotos_returnsZero() {
        sut.newAlbumName = "빈앨범"
        sut.createAlbum()

        let count = sut.photoCount(for: sut.albums.first!)
        XCTAssertEqual(count, 0)
    }
}
