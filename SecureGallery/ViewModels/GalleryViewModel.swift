import Foundation
import SwiftUI
import PhotosUI

/// 갤러리 메인 뷰모델
@MainActor
final class GalleryViewModel: ObservableObject {
    /// 전체 사진 목록
    @Published var photos: [Photo] = []
    /// 썸네일 캐시 (photoId -> UIImage) — NSCache로 메모리 제한
    private let thumbnailCacheStorage: NSCache<NSUUID, UIImage> = {
        let cache = NSCache<NSUUID, UIImage>()
        // 최대 200개 썸네일로 제한하여 메모리 과다 사용 방지
        cache.countLimit = 200
        // 약 50MB 제한 (썸네일 1장 ~300KB 기준)
        cache.totalCostLimit = 50 * 1024 * 1024
        return cache
    }()
    /// 사진 가져오기 중 로딩 상태
    @Published var isImporting = false
    /// 에러 메시지
    @Published var errorMessage: String?
    /// 선택된 사진 (상세 보기용)
    @Published var selectedPhoto: Photo?
    /// PhotosPicker 선택 아이템
    @Published var selectedItems: [PhotosPickerItem] = []

    private let storage = StorageService.shared
    private var settings: AppSettings

    init() {
        self.settings = AppSettings.load()
        loadPhotos()
    }

    /// 설정 다시 로드 (화면 복귀 시 호출하여 프리미엄 상태 등 반영)
    func reloadSettings() {
        settings = AppSettings.load()
    }

    /// 저장된 사진 목록 로드
    func loadPhotos() {
        photos = storage.loadPhotoManifest()
        // 썸네일 백그라운드 로드
        Task {
            await loadAllThumbnails()
        }
    }

    /// 썸네일 캐시 조회 (NSCache 래퍼)
    func thumbnailImage(for photoId: UUID) -> UIImage? {
        thumbnailCacheStorage.object(forKey: photoId as NSUUID)
    }

    /// 썸네일 캐시에 저장 (NSCache 래퍼)
    private func cacheThumbnail(_ image: UIImage, for photoId: UUID) {
        let cost = image.jpegData(compressionQuality: 1.0)?.count ?? 0
        thumbnailCacheStorage.setObject(image, forKey: photoId as NSUUID, cost: cost)
    }

    /// 모든 썸네일 로드
    private func loadAllThumbnails() async {
        for photo in photos {
            guard thumbnailImage(for: photo.id) == nil else { continue }
            do {
                let thumbnail = try storage.loadThumbnail(for: photo)
                cacheThumbnail(thumbnail, for: photo.id)
            } catch {
                // 썸네일 로드 실패는 무시 (placeholder 표시)
            }
        }
    }

    /// PhotosPicker에서 선택한 이미지 가져오기
    func importSelectedPhotos() async {
        guard !selectedItems.isEmpty else { return }

        // 무료 사용자 제한 확인
        if !settings.isPremium {
            let remainingSlots = Constants.Subscription.freePhotoLimit - photos.count
            if remainingSlots <= 0 {
                errorMessage = "무료 버전은 최대 \(Constants.Subscription.freePhotoLimit)장까지 저장할 수 있습니다. 프리미엄으로 업그레이드하세요."
                selectedItems = []
                return
            }
        }

        isImporting = true
        errorMessage = nil

        for item in selectedItems {
            // 무료 제한 재확인
            if !settings.isPremium && photos.count >= Constants.Subscription.freePhotoLimit {
                errorMessage = "무료 저장 한도(\(Constants.Subscription.freePhotoLimit)장)에 도달했습니다."
                break
            }

            do {
                guard let data = try await item.loadTransferable(type: Data.self) else {
                    continue
                }
                guard let uiImage = UIImage(data: data) else {
                    continue
                }

                let fileName = item.itemIdentifier ?? "photo_\(UUID().uuidString)"
                let photo = try storage.savePhoto(
                    image: uiImage,
                    originalFileName: fileName
                )
                photos.append(photo)

                // 썸네일 캐시 업데이트
                if let thumbnail = try? storage.loadThumbnail(for: photo) {
                    cacheThumbnail(thumbnail, for: photo.id)
                }
            } catch {
                errorMessage = "사진 가져오기 실패: \(error.localizedDescription)"
            }
        }

        // 매니페스트 저장
        try? storage.savePhotoManifest(photos)
        selectedItems = []
        isImporting = false
    }

    /// 사진 삭제
    func deletePhoto(_ photo: Photo) {
        try? storage.deletePhoto(photo)
        photos.removeAll { $0.id == photo.id }
        thumbnailCacheStorage.removeObject(forKey: photo.id as NSUUID)
        try? storage.savePhotoManifest(photos)
    }

    /// 사진을 앨범으로 이동
    func movePhoto(_ photo: Photo, toAlbum albumId: UUID?) {
        guard let index = photos.firstIndex(where: { $0.id == photo.id }) else { return }
        let updated = Photo(
            id: photo.id,
            encryptedFileName: photo.encryptedFileName,
            thumbnailFileName: photo.thumbnailFileName,
            originalFileName: photo.originalFileName,
            createdAt: photo.createdAt,
            albumId: albumId,
            mediaType: photo.mediaType,
            fileSize: photo.fileSize
        )
        photos[index] = updated
        try? storage.savePhotoManifest(photos)
    }

    /// 특정 앨범의 사진 필터
    func photos(forAlbum albumId: UUID?) -> [Photo] {
        if let albumId = albumId {
            return photos.filter { $0.albumId == albumId }
        }
        return photos
    }

    /// 원본 이미지 로드 (상세 보기용)
    func loadFullImage(for photo: Photo) -> UIImage? {
        try? storage.loadFullImage(for: photo)
    }

    /// 남은 무료 슬롯 수
    var remainingFreeSlots: Int {
        max(0, Constants.Subscription.freePhotoLimit - photos.count)
    }

    /// 무료 사용자인지
    var isFreeUser: Bool {
        !settings.isPremium
    }
}
