import Foundation

/// 앨범 (폴더) 모델
struct Album: Identifiable, Codable, Hashable {
    let id: UUID
    /// 앨범 이름
    var name: String
    /// 앨범 생성 날짜
    let createdAt: Date
    /// 커버 사진 ID
    var coverPhotoId: UUID?

    init(
        id: UUID = UUID(),
        name: String,
        createdAt: Date = Date(),
        coverPhotoId: UUID? = nil
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.coverPhotoId = coverPhotoId
    }
}
