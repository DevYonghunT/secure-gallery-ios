import SwiftUI

/// 사진 상세 보기 (전체 화면, 줌, 삭제)
struct PhotoDetailView: View {
    let photo: Photo
    @ObservedObject var viewModel: GalleryViewModel

    @State private var fullImage: UIImage?
    @State private var currentZoom: CGFloat = 1.0
    @State private var totalZoom: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var showDeleteConfirm = false
    /// 이미지 로드 Task 참조 (뷰 이탈 시 취소용)
    @State private var imageLoadTask: Task<Void, Never>?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let image = fullImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(currentZoom * totalZoom)
                    .offset(offset)
                    .gesture(zoomGesture)
                    .gesture(dragGesture)
                    .onTapGesture(count: 2) {
                        withAnimation {
                            if totalZoom > 1.0 {
                                totalZoom = 1.0
                                offset = .zero
                            } else {
                                totalZoom = 2.5
                            }
                        }
                    }
            } else {
                ProgressView()
                    .tint(Constants.Design.accentColor)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("삭제", systemImage: "trash")
                    }

                    Button {
                        sharePhoto()
                    } label: {
                        Label("공유", systemImage: "square.and.arrow.up")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundStyle(.white)
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .bottomBar) {
                HStack {
                    Text(photo.originalFileName)
                        .font(.caption)
                        .foregroundStyle(.gray)
                    Spacer()
                    Text(photo.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.gray)
                }
            }
        }
        .alert("사진 삭제", isPresented: $showDeleteConfirm) {
            Button("삭제", role: .destructive) {
                viewModel.deletePhoto(photo)
                dismiss()
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("이 사진을 영구적으로 삭제하시겠습니까?")
        }
        .onAppear {
            loadImage()
        }
        .onDisappear {
            // 뷰 이탈 시 진행 중인 이미지 로드 Task 취소하여 메모리 누수 방지
            imageLoadTask?.cancel()
            imageLoadTask = nil
        }
    }

    // MARK: - 제스처

    /// 핀치 줌 제스처
    private var zoomGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                currentZoom = value.magnification
            }
            .onEnded { value in
                totalZoom *= value.magnification
                currentZoom = 1.0
                // 최소/최대 줌 제한
                totalZoom = min(max(totalZoom, 1.0), 5.0)
                if totalZoom == 1.0 {
                    withAnimation { offset = .zero }
                }
            }
    }

    /// 드래그 제스처 (줌 상태에서 패닝)
    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                if totalZoom > 1.0 {
                    offset = value.translation
                }
            }
            .onEnded { _ in
                if totalZoom <= 1.0 {
                    withAnimation { offset = .zero }
                }
            }
    }

    // MARK: - 이미지 로드

    /// 원본 이미지 복호화 및 로드
    private func loadImage() {
        imageLoadTask = Task {
            let image = viewModel.loadFullImage(for: photo)
            // Task가 취소되었으면 UI 업데이트하지 않음
            guard !Task.isCancelled else { return }
            fullImage = image
        }
    }

    /// 사진 공유
    private func sharePhoto() {
        guard let image = fullImage else { return }
        let activityVC = UIActivityViewController(
            activityItems: [image],
            applicationActivities: nil
        )
        // 현재 윈도우의 루트 VC에서 표시
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootVC = windowScene.windows.first?.rootViewController {
            rootVC.present(activityVC, animated: true)
        }
    }
}
