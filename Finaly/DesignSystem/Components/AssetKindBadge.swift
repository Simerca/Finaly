import SwiftUI

struct AssetKindBadge: View {
    let kind: AssetKind
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: kind.symbolName)
            .font(.system(size: size * 0.44, weight: .semibold))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(kind.accentColor)
            .frame(width: size, height: size)
            .background(kind.accentColor.opacity(0.14), in: .circle)
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: 16) {
        ForEach(AssetKind.allCases) {
            AssetKindBadge(kind: $0)
        }
    }
    .padding()
}
