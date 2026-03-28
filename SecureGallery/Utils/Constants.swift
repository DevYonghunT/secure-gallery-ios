import SwiftUI

/// 앱 전역 상수
enum Constants {
    /// 앱 메타데이터
    enum App {
        static let name = "SecureGallery"
        static let bundleId = "com.entangle.securegallery"
        static let version = "1.0.0"
    }

    /// 무료/프리미엄 제한
    enum Subscription {
        static let freePhotoLimit = 50
        static let premiumMonthlyPrice = "$2.99"
        static let premiumProductId = "com.entangle.securegallery.premium.monthly"
    }

    /// 디자인 토큰
    enum Design {
        /// 네온 민트 포인트 컬러
        static let accentColor = Color(hex: "#00D4AA")
        /// 네온 퍼플 보조 컬러
        static let secondaryAccent = Color(hex: "#8B5CF6")
        /// 다크 배경
        static let backgroundColor = Color(hex: "#0A0A0F")
        /// 카드/서피스 배경
        static let surfaceColor = Color(hex: "#1A1A2E")
        /// 보조 서피스
        static let surfaceSecondary = Color(hex: "#16213E")
        /// 그리드 열 최소 너비
        static let gridItemMinWidth: CGFloat = 100
        /// 그리드 간격
        static let gridSpacing: CGFloat = 2
        /// 코너 라디우스
        static let cornerRadius: CGFloat = 12
    }

    /// 스토리지 키
    enum StorageKey {
        static let settings = "com.securegallery.settings"
        static let photoManifest = "com.securegallery.photos"
        static let albumManifest = "com.securegallery.albums"
    }

    /// 자동 잠금 시간 (초)
    enum AutoLock {
        static let immediate = 0
        static let thirtySeconds = 30
        static let oneMinute = 60
        static let fiveMinutes = 300
        static let never = -1
    }
}

// MARK: - Color Hex 확장

extension Color {
    /// 헥스 문자열로 Color 생성
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
