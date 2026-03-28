import SwiftUI

/// 앨범 내 사진 그리드 뷰
struct AlbumDetailView: View {
    let album: Album
    @StateObject private var viewModel = GalleryViewModel()

    /// 그리드 컬럼
    private let columns = [
        GridItem(.adaptive(minimum: Constants.Design.gridItemMinWidth), spacing: Constants.Design.gridSpacing)
    ]

    /// 이 앨범에 속한 사진들
    private var albumPhotos: [Photo] {
        viewModel.photos(forAlbum: album.id)
    }

    var body: some View {
        ZStack {
            Constants.Design.backgroundColor
                .ignoresSafeArea()

            if albumPhotos.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 48))
                        .foregroundStyle(.gray.opacity(0.5))

                    Text("앨범에 사진이 없습니다")
                        .font(.body)
                        .foregroundStyle(.gray)
                }
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: Constants.Design.gridSpacing) {
                        ForEach(albumPhotos) { photo in
                            NavigationLink(value: photo) {
                                PhotoThumbnailView(
                                    thumbnail: viewModel.thumbnailImage(for: photo.id)
                                )
                            }
                        }
                    }
                    .padding(.horizontal, Constants.Design.gridSpacing)
                }
                .navigationDestination(for: Photo.self) { photo in
                    PhotoDetailView(photo: photo, viewModel: viewModel)
                }
            }
        }
        .navigationTitle(album.name)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
