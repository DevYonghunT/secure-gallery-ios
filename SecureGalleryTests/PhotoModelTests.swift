// PhotoModelTests.swift
// Photo, Album 모델 테스트 — Codable, 초기화, 프로퍼티 검증

import XCTest
@testable import SecureGallery

final class PhotoModelTests: XCTestCase {

    // MARK: - νₑ 정상 경로 (Happy Path)

    func test_photoInit_defaultValues_createsValidPhoto() {
        let photo = Photo(
            encryptedFileName: "test.enc",
            thumbnailFileName: "test_thumb.enc",
            originalFileName: "photo.jpg"
        )

        XCTAssertFalse(photo.id.uuidString.isEmpty)
        XCTAssertEqual(photo.encryptedFileName, "test.enc")
        XCTAssertEqual(photo.thumbnailFileName, "test_thumb.enc")
        XCTAssertEqual(photo.originalFileName, "photo.jpg")
        XCTAssertNil(photo.albumId)
        XCTAssertEqual(photo.mediaType, .photo)
        XCTAssertEqual(photo.fileSize, 0)
    }

    func test_photoInit_withAllParameters_setsCorrectly() {
        let id = UUID()
        let albumId = UUID()
        let date = Date(timeIntervalSince1970: 1000)

        let photo = Photo(
            id: id,
            encryptedFileName: "file.enc",
            thumbnailFileName: "thumb.enc",
            originalFileName: "original.png",
            createdAt: date,
            albumId: albumId,
            mediaType: .video,
            fileSize: 5_000_000
        )

        XCTAssertEqual(photo.id, id)
        XCTAssertEqual(photo.albumId, albumId)
        XCTAssertEqual(photo.mediaType, .video)
        XCTAssertEqual(photo.fileSize, 5_000_000)
        XCTAssertEqual(photo.createdAt, date)
    }

    func test_photoCodable_roundTrip_preservesAllFields() throws {
        let photo = Photo(
            encryptedFileName: "a.enc",
            thumbnailFileName: "a_thumb.enc",
            originalFileName: "original.jpg",
            albumId: UUID(),
            mediaType: .photo,
            fileSize: 12345
        )

        let data = try JSONEncoder().encode(photo)
        let decoded = try JSONDecoder().decode(Photo.self, from: data)

        XCTAssertEqual(decoded.id, photo.id)
        XCTAssertEqual(decoded.encryptedFileName, photo.encryptedFileName)
        XCTAssertEqual(decoded.thumbnailFileName, photo.thumbnailFileName)
        XCTAssertEqual(decoded.originalFileName, photo.originalFileName)
        XCTAssertEqual(decoded.albumId, photo.albumId)
        XCTAssertEqual(decoded.mediaType, photo.mediaType)
        XCTAssertEqual(decoded.fileSize, photo.fileSize)
    }

    func test_photoCodable_arrayRoundTrip_preservesAll() throws {
        let photos = (0..<10).map { i in
            Photo(
                encryptedFileName: "file_\(i).enc",
                thumbnailFileName: "thumb_\(i).enc",
                originalFileName: "photo_\(i).jpg",
                fileSize: Int64(i * 1000)
            )
        }

        let data = try JSONEncoder().encode(photos)
        let decoded = try JSONDecoder().decode([Photo].self, from: data)

        XCTAssertEqual(decoded.count, 10)
        for i in 0..<10 {
            XCTAssertEqual(decoded[i].id, photos[i].id)
            XCTAssertEqual(decoded[i].fileSize, Int64(i * 1000))
        }
    }

    func test_photoIdentifiable_uniqueIds() {
        let photo1 = Photo(encryptedFileName: "a.enc", thumbnailFileName: "a.enc", originalFileName: "a.jpg")
        let photo2 = Photo(encryptedFileName: "b.enc", thumbnailFileName: "b.enc", originalFileName: "b.jpg")

        XCTAssertNotEqual(photo1.id, photo2.id)
    }

    func test_photoHashable_canBeUsedInSet() {
        let photo1 = Photo(encryptedFileName: "a.enc", thumbnailFileName: "a.enc", originalFileName: "a.jpg")
        let photo2 = Photo(encryptedFileName: "b.enc", thumbnailFileName: "b.enc", originalFileName: "b.jpg")

        var set = Set<Photo>()
        set.insert(photo1)
        set.insert(photo2)
        set.insert(photo1) // 중복

        XCTAssertEqual(set.count, 2)
    }

    func test_mediaType_rawValues_correct() {
        XCTAssertEqual(Photo.MediaType.photo.rawValue, "photo")
        XCTAssertEqual(Photo.MediaType.video.rawValue, "video")
    }

    // MARK: - Album 모델 테스트

    func test_albumInit_defaultValues_createsValidAlbum() {
        let album = Album(name: "여행")

        XCTAssertFalse(album.id.uuidString.isEmpty)
        XCTAssertEqual(album.name, "여행")
        XCTAssertNil(album.coverPhotoId)
    }

    func test_albumInit_withAllParameters_setsCorrectly() {
        let id = UUID()
        let coverId = UUID()
        let date = Date()

        let album = Album(id: id, name: "가족", createdAt: date, coverPhotoId: coverId)

        XCTAssertEqual(album.id, id)
        XCTAssertEqual(album.name, "가족")
        XCTAssertEqual(album.coverPhotoId, coverId)
    }

    func test_albumCodable_roundTrip_preservesAllFields() throws {
        let album = Album(name: "비밀", coverPhotoId: UUID())

        let data = try JSONEncoder().encode(album)
        let decoded = try JSONDecoder().decode(Album.self, from: data)

        XCTAssertEqual(decoded.id, album.id)
        XCTAssertEqual(decoded.name, album.name)
        XCTAssertEqual(decoded.coverPhotoId, album.coverPhotoId)
    }

    func test_albumNameMutable_canBeRenamed() {
        var album = Album(name: "원래이름")
        album.name = "새이름"

        XCTAssertEqual(album.name, "새이름")
    }

    // MARK: - νμ 예외 경로 (Error Path)

    func test_photoCodable_invalidJson_throwsError() {
        let invalidJson = "{ invalid }".data(using: .utf8)!

        XCTAssertThrowsError(try JSONDecoder().decode(Photo.self, from: invalidJson))
    }

    func test_albumCodable_invalidJson_throwsError() {
        let invalidJson = "not json".data(using: .utf8)!

        XCTAssertThrowsError(try JSONDecoder().decode(Album.self, from: invalidJson))
    }

    // MARK: - ντ 경계 경로 (Edge Case)

    func test_photoInit_emptyFileNames_allowed() {
        let photo = Photo(encryptedFileName: "", thumbnailFileName: "", originalFileName: "")

        XCTAssertEqual(photo.encryptedFileName, "")
        XCTAssertEqual(photo.thumbnailFileName, "")
        XCTAssertEqual(photo.originalFileName, "")
    }

    func test_photoInit_veryLargeFileSize_stored() {
        let photo = Photo(
            encryptedFileName: "big.enc",
            thumbnailFileName: "big_thumb.enc",
            originalFileName: "big.jpg",
            fileSize: Int64.max
        )

        XCTAssertEqual(photo.fileSize, Int64.max)
    }

    func test_photoCodable_manyPhotos_performsWell() throws {
        let photos = (0..<500).map { i in
            Photo(
                encryptedFileName: "f\(i).enc",
                thumbnailFileName: "t\(i).enc",
                originalFileName: "p\(i).jpg",
                fileSize: Int64(i)
            )
        }

        let start = CFAbsoluteTimeGetCurrent()
        let data = try JSONEncoder().encode(photos)
        let decoded = try JSONDecoder().decode([Photo].self, from: data)
        let elapsed = CFAbsoluteTimeGetCurrent() - start

        XCTAssertEqual(decoded.count, 500)
        XCTAssertLessThan(elapsed, 1.0)
    }

    func test_albumInit_specialCharacterName_allowed() {
        let album = Album(name: "📸 비밀/사진 <앨범>")
        XCTAssertEqual(album.name, "📸 비밀/사진 <앨범>")
    }
}
