import SwiftUI
import PhotosUI

/// 갤러리 그리드 뷰 (메인 탭)
struct GalleryGridView: View {
    @StateObject private var viewModel = GalleryViewModel()
    @State private var showPhotoPicker = false

    /// 그리드 컬럼 정의
    private let columns = [
        GridItem(.adaptive(minimum: Constants.Design.gridItemMinWidth), spacing: Constants.Design.gridSpacing)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                Constants.Design.backgroundColor
                    .ignoresSafeArea()

                if viewModel.photos.isEmpty {
                    emptyStateView
                } else {
                    photoGridView
                }
            }
            .navigationTitle("갤러리")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    PhotosPicker(
                        selection: $viewModel.selectedItems,
                        maxSelectionCount: viewModel.isFreeUser ? viewModel.remainingFreeSlots : 50,
                        matching: .images
                    ) {
                        Image(systemName: "plus")
                            .foregroundStyle(Constants.Design.accentColor)
                    }
                }

                ToolbarItem(placement: .topBarLeading) {
                    if viewModel.isFreeUser {
                        Text("\(viewModel.remainingFreeSlots)장 남음")
                            .font(.caption)
                            .foregroundStyle(.gray)
                    }
                }
            }
            .onChange(of: viewModel.selectedItems) {
                Task {
                    await viewModel.importSelectedPhotos()
                }
            }
            .overlay {
                if viewModel.isImporting {
                    importingOverlay
                }
            }
            .alert("오류", isPresented: .init(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("확인", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    // MARK: - 빈 상태 뷰

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 60))
                .foregroundStyle(Constants.Design.accentColor.opacity(0.5))

            Text("사진이 없습니다")
                .font(.title3)
                .foregroundStyle(.gray)

            Text("+ 버튼을 눌러 사진을 추가하세요")
                .font(.subheadline)
                .foregroundStyle(.gray.opacity(0.7))
        }
    }

    // MARK: - 사진 그리드

    private var photoGridView: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: Constants.Design.gridSpacing) {
                ForEach(viewModel.photos) { photo in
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
            PhotoDetailView(
                photo: photo,
                viewModel: viewModel
            )
        }
    }

    // MARK: - 가져오기 오버레이

    private var importingOverlay: some View {
        ZStack {
            Color.black.opacity(0.6)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                ProgressView()
                    .tint(Constants.Design.accentColor)
                    .scaleEffect(1.5)

                Text("사진 암호화 중...")
                    .foregroundStyle(.white)
                    .font(.headline)
            }
            .padding(40)
            .background(Constants.Design.surfaceColor)
            .clipShape(RoundedRectangle(cornerRadius: Constants.Design.cornerRadius))
        }
    }
}
