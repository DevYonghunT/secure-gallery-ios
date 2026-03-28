import SwiftUI

/// 개별 사진 썸네일 셀
struct PhotoThumbnailView: View {
    /// 썸네일 이미지 (nil이면 placeholder)
    let thumbnail: UIImage?

    var body: some View {
        GeometryReader { geometry in
            if let thumbnail = thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.width)
                    .clipped()
            } else {
                Rectangle()
                    .fill(Constants.Design.surfaceColor)
                    .frame(width: geometry.size.width, height: geometry.size.width)
                    .overlay {
                        Image(systemName: "photo")
                            .foregroundStyle(.gray)
                    }
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}
