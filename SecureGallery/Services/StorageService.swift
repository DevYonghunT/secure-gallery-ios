import Foundation
import UIKit

/// 암호화된 파일 저장 및 관리 서비스
final class StorageService {
    /// 싱글톤 인스턴스
    static let shared = StorageService()

    /// 암호화 서비스
    private let crypto = CryptoService.shared

    /// 암호화 파일 저장 디렉토리
    private var encryptedDirectory: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("encrypted", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// 썸네일 저장 디렉토리
    private var thumbnailDirectory: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("thumbnails", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private init() {}

    // MARK: - 사진 저장

    /// 이미지를 암호화하여 저장하고 Photo 모델 반환
    /// - Parameters:
    ///   - image: 원본 UIImage
    ///   - originalFileName: 원본 파일명
    ///   - albumId: 소속 앨범 ID
    /// - Returns: 저장된 Photo 모델
    func savePhoto(image: UIImage, originalFileName: String, albumId: UUID? = nil) throws -> Photo {
        let photoId = UUID()

        // 원본 이미지를 JPEG 데이터로 변환
        guard let imageData = image.jpegData(compressionQuality: 0.9) else {
            throw StorageError.imageConversionFailed
        }

        // 원본 암호화 저장
        let encryptedData = try crypto.encrypt(imageData)
        let encryptedFileName = "\(photoId.uuidString).enc"
        let encryptedPath = encryptedDirectory.appendingPathComponent(encryptedFileName)
        try encryptedData.write(to: encryptedPath)

        // 썸네일 생성 및 암호화 저장
        let thumbnailImage = generateThumbnail(from: image, targetSize: CGSize(width: 300, height: 300))
        guard let thumbnailData = thumbnailImage.jpegData(compressionQuality: 0.7) else {
            throw StorageError.thumbnailGenerationFailed
        }
        let encryptedThumbnail = try crypto.encrypt(thumbnailData)
        let thumbnailFileName = "\(photoId.uuidString)_thumb.enc"
        let thumbnailPath = thumbnailDirectory.appendingPathComponent(thumbnailFileName)
        try encryptedThumbnail.write(to: thumbnailPath)

        return Photo(
            id: photoId,
            encryptedFileName: encryptedFileName,
            thumbnailFileName: thumbnailFileName,
            originalFileName: originalFileName,
            albumId: albumId,
            fileSize: Int64(imageData.count)
        )
    }

    // MARK: - 사진 불러오기

    /// 암호화된 원본 사진 복호화
    func loadFullImage(for photo: Photo) throws -> UIImage {
        let path = encryptedDirectory.appendingPathComponent(photo.encryptedFileName)
        let encryptedData = try Data(contentsOf: path)
        let decryptedData = try crypto.decrypt(encryptedData)
        guard let image = UIImage(data: decryptedData) else {
            throw StorageError.imageConversionFailed
        }
        return image
    }

    /// 암호화된 썸네일 복호화
    func loadThumbnail(for photo: Photo) throws -> UIImage {
        let path = thumbnailDirectory.appendingPathComponent(photo.thumbnailFileName)
        let encryptedData = try Data(contentsOf: path)
        let decryptedData = try crypto.decrypt(encryptedData)
        guard let image = UIImage(data: decryptedData) else {
            throw StorageError.thumbnailGenerationFailed
        }
        return image
    }

    // MARK: - 사진 삭제

    /// 사진 파일 삭제 (암호화 원본 + 썸네일)
    func deletePhoto(_ photo: Photo) throws {
        let encryptedPath = encryptedDirectory.appendingPathComponent(photo.encryptedFileName)
        let thumbnailPath = thumbnailDirectory.appendingPathComponent(photo.thumbnailFileName)

        // 암호화 원본 삭제
        do {
            try FileManager.default.removeItem(at: encryptedPath)
        } catch {
            print("⚠️ 암호화 원본 삭제 실패 [\(photo.encryptedFileName)]: \(error.localizedDescription)")
        }

        // 썸네일 삭제
        do {
            try FileManager.default.removeItem(at: thumbnailPath)
        } catch {
            print("⚠️ 썸네일 삭제 실패 [\(photo.thumbnailFileName)]: \(error.localizedDescription)")
        }
    }

    // MARK: - 매니페스트 (사진 목록 메타데이터)

    /// 매니페스트 백업 키 접미사
    private let backupSuffix = ".backup"

    /// 사진 목록 저장 (자동 백업 포함)
    func savePhotoManifest(_ photos: [Photo]) throws {
        let data = try JSONEncoder().encode(photos)

        // 기존 데이터가 유효하면 백업으로 보관
        let key = Constants.StorageKey.photoManifest
        if let existingData = UserDefaults.standard.data(forKey: key),
           (try? JSONDecoder().decode([Photo].self, from: existingData)) != nil {
            UserDefaults.standard.set(existingData, forKey: key + backupSuffix)
        }

        UserDefaults.standard.set(data, forKey: key)
    }

    /// 사진 목록 로드 (손상 시 백업에서 복구)
    func loadPhotoManifest() -> [Photo] {
        let key = Constants.StorageKey.photoManifest

        // 1차: 메인 매니페스트 로드 시도
        if let data = UserDefaults.standard.data(forKey: key),
           let photos = try? JSONDecoder().decode([Photo].self, from: data) {
            return photos
        }

        // 2차: 메인 매니페스트 손상 — 백업에서 복구 시도
        if let backupData = UserDefaults.standard.data(forKey: key + backupSuffix),
           let photos = try? JSONDecoder().decode([Photo].self, from: backupData) {
            // 백업 데이터를 메인으로 복원
            UserDefaults.standard.set(backupData, forKey: key)
            debugPrint("[StorageService] 매니페스트 손상 감지 — 백업에서 복구 완료 (\(photos.count)장)")
            return photos
        }

        // 메인/백업 모두 실패
        return []
    }

    /// 앨범 목록 저장 (자동 백업 포함)
    func saveAlbumManifest(_ albums: [Album]) throws {
        let data = try JSONEncoder().encode(albums)

        // 기존 데이터가 유효하면 백업으로 보관
        let key = Constants.StorageKey.albumManifest
        if let existingData = UserDefaults.standard.data(forKey: key),
           (try? JSONDecoder().decode([Album].self, from: existingData)) != nil {
            UserDefaults.standard.set(existingData, forKey: key + backupSuffix)
        }

        UserDefaults.standard.set(data, forKey: key)
    }

    /// 앨범 목록 로드 (손상 시 백업에서 복구)
    func loadAlbumManifest() -> [Album] {
        let key = Constants.StorageKey.albumManifest

        // 1차: 메인 매니페스트 로드 시도
        if let data = UserDefaults.standard.data(forKey: key),
           let albums = try? JSONDecoder().decode([Album].self, from: data) {
            return albums
        }

        // 2차: 메인 매니페스트 손상 — 백업에서 복구 시도
        if let backupData = UserDefaults.standard.data(forKey: key + backupSuffix),
           let albums = try? JSONDecoder().decode([Album].self, from: backupData) {
            UserDefaults.standard.set(backupData, forKey: key)
            debugPrint("[StorageService] 앨범 매니페스트 손상 감지 — 백업에서 복구 완료 (\(albums.count)개)")
            return albums
        }

        return []
    }

    // MARK: - 유틸리티

    /// 썸네일 생성
    private func generateThumbnail(from image: UIImage, targetSize: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }

    /// 전체 저장 용량 계산 (바이트)
    func calculateTotalStorage() -> Int64 {
        let photos = loadPhotoManifest()
        return photos.reduce(0) { $0 + $1.fileSize }
    }
}

// MARK: - 에러 타입

/// 스토리지 관련 에러
enum StorageError: LocalizedError {
    case imageConversionFailed
    case thumbnailGenerationFailed
    case fileNotFound
    case storageFull

    var errorDescription: String? {
        switch self {
        case .imageConversionFailed:
            return "이미지 변환에 실패했습니다"
        case .thumbnailGenerationFailed:
            return "썸네일 생성에 실패했습니다"
        case .fileNotFound:
            return "파일을 찾을 수 없습니다"
        case .storageFull:
            return "저장 공간이 부족합니다"
        }
    }
}
