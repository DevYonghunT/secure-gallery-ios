import Foundation
import SwiftUI

/// 암호화된 사진 모델
struct Photo: Identifiable, Codable, Hashable {
    let id: UUID
    /// 암호화된 파일이 저장된 상대 경로
    let encryptedFileName: String
    /// 썸네일 파일 상대 경로
    let thumbnailFileName: String
    /// 원본 파일명 (표시용)
    let originalFileName: String
    /// 사진 추가 날짜
    let createdAt: Date
    /// 소속 앨범 ID (nil이면 미분류)
    let albumId: UUID?
    /// 미디어 타입
    let mediaType: MediaType
    /// 파일 크기 (바이트)
    let fileSize: Int64

    enum MediaType: String, Codable {
        case photo
        case video
    }

    init(
        id: UUID = UUID(),
        encryptedFileName: String,
        thumbnailFileName: String,
        originalFileName: String,
        createdAt: Date = Date(),
        albumId: UUID? = nil,
        mediaType: MediaType = .photo,
        fileSize: Int64 = 0
    ) {
        self.id = id
        self.encryptedFileName = encryptedFileName
        self.thumbnailFileName = thumbnailFileName
        self.originalFileName = originalFileName
        self.createdAt = createdAt
        self.albumId = albumId
        self.mediaType = mediaType
        self.fileSize = fileSize
    }
}
