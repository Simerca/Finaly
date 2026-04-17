import SwiftUI

enum Typography {
    static func hero(_ size: CGFloat = 56) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }

    static var heroSuffix: Font {
        .system(size: 32, weight: .regular, design: .rounded)
    }

    static var rowAmount: Font {
        .body.monospacedDigit()
    }
}
