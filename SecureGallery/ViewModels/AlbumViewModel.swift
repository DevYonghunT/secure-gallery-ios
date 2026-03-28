import Foundation

/// 앨범 관리 뷰모델
@MainActor
final class AlbumViewModel: ObservableObject {
    /// 전체 앨범 목록
    @Published var albums: [Album] = []
    /// 새 앨범 이름 입력
    @Published var newAlbumName = ""
    /// 에러 메시지
    @Published var errorMessage: String?
    /// 앨범 생성 시트 표시 여부
    @Published var isShowingCreateSheet = false

    private let storage = StorageService.shared

    init() {
        loadAlbums()
    }

    /// 앨범 목록 로드
    func loadAlbums() {
        albums = storage.loadAlbumManifest()
    }

    /// 새 앨범 생성
    func createAlbum() {
        let trimmedName = newAlbumName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = "앨범 이름을 입력해주세요"
            return
        }

        // 중복 이름 확인
        guard !albums.contains(where: { $0.name == trimmedName }) else {
            errorMessage = "이미 같은 이름의 앨범이 있습니다"
            return
        }

        let album = Album(name: trimmedName)
        albums.append(album)
        try? storage.saveAlbumManifest(albums)
        newAlbumName = ""
        isShowingCreateSheet = false
        errorMessage = nil
    }

    /// 앨범 이름 변경
    func renameAlbum(_ album: Album, to newName: String) {
        guard let index = albums.firstIndex(where: { $0.id == album.id }) else { return }
        albums[index].name = newName
        try? storage.saveAlbumManifest(albums)
    }

    /// 앨범 삭제 (사진은 미분류로 이동)
    func deleteAlbum(_ album: Album) {
        albums.removeAll { $0.id == album.id }
        try? storage.saveAlbumManifest(albums)
    }

    /// 앨범의 사진 수 계산
    func photoCount(for album: Album) -> Int {
        let photos = storage.loadPhotoManifest()
        return photos.filter { $0.albumId == album.id }.count
    }
}
