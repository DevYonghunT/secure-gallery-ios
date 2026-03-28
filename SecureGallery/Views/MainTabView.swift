import SwiftUI

/// 메인 탭 뷰 (갤러리 / 앨범 / 설정)
struct MainTabView: View {
    @ObservedObject var authService: AuthService

    var body: some View {
        TabView {
            GalleryGridView()
                .tabItem {
                    Label("갤러리", systemImage: "photo.on.rectangle")
                }

            AlbumListView()
                .tabItem {
                    Label("앨범", systemImage: "folder.fill")
                }

            SettingsView(authService: authService)
                .tabItem {
                    Label("설정", systemImage: "gearshape.fill")
                }
        }
        .tint(Constants.Design.accentColor)
    }
}
