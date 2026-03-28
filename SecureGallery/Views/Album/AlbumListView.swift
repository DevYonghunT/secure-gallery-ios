import SwiftUI

/// 앨범 목록 뷰 (두 번째 탭)
struct AlbumListView: View {
    @StateObject private var viewModel = AlbumViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                Constants.Design.backgroundColor
                    .ignoresSafeArea()

                if viewModel.albums.isEmpty {
                    emptyStateView
                } else {
                    albumListContent
                }
            }
            .navigationTitle("앨범")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.isShowingCreateSheet = true
                    } label: {
                        Image(systemName: "folder.badge.plus")
                            .foregroundStyle(Constants.Design.accentColor)
                    }
                }
            }
            .sheet(isPresented: $viewModel.isShowingCreateSheet) {
                createAlbumSheet
            }
        }
    }

    // MARK: - 빈 상태

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "folder")
                .font(.system(size: 60))
                .foregroundStyle(Constants.Design.accentColor.opacity(0.5))

            Text("앨범이 없습니다")
                .font(.title3)
                .foregroundStyle(.gray)

            Text("폴더를 만들어 사진을 정리하세요")
                .font(.subheadline)
                .foregroundStyle(.gray.opacity(0.7))
        }
    }

    // MARK: - 앨범 리스트

    private var albumListContent: some View {
        List {
            ForEach(viewModel.albums) { album in
                NavigationLink(value: album) {
                    HStack(spacing: 16) {
                        Image(systemName: "folder.fill")
                            .font(.title2)
                            .foregroundStyle(Constants.Design.accentColor)
                            .frame(width: 44, height: 44)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(album.name)
                                .font(.body)
                                .foregroundStyle(.white)

                            Text("\(viewModel.photoCount(for: album))장")
                                .font(.caption)
                                .foregroundStyle(.gray)
                        }

                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Constants.Design.surfaceColor)
            }
            .onDelete { indexSet in
                for index in indexSet {
                    viewModel.deleteAlbum(viewModel.albums[index])
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .navigationDestination(for: Album.self) { album in
            AlbumDetailView(album: album)
        }
    }

    // MARK: - 앨범 생성 시트

    private var createAlbumSheet: some View {
        NavigationStack {
            ZStack {
                Constants.Design.backgroundColor
                    .ignoresSafeArea()

                VStack(spacing: 24) {
                    TextField("앨범 이름", text: $viewModel.newAlbumName)
                        .textFieldStyle(.plain)
                        .font(.title3)
                        .foregroundStyle(.white)
                        .padding()
                        .background(Constants.Design.surfaceColor)
                        .clipShape(RoundedRectangle(cornerRadius: Constants.Design.cornerRadius))

                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    Spacer()
                }
                .padding()
            }
            .navigationTitle("새 앨범")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        viewModel.isShowingCreateSheet = false
                        viewModel.newAlbumName = ""
                        viewModel.errorMessage = nil
                    }
                    .foregroundStyle(.gray)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("생성") {
                        viewModel.createAlbum()
                    }
                    .foregroundStyle(Constants.Design.accentColor)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
