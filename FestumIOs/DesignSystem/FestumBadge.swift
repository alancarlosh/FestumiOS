import SwiftUI

struct FestumBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(FestumColor.primary)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(FestumColor.primary.opacity(0.12), in: Capsule())
    }
}
