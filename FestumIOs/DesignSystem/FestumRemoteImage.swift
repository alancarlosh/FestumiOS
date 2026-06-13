import SwiftUI

struct FestumIconPlaceholder: View {
    let systemImage: String

    var body: some View {
        Rectangle()
            .fill(FestumColor.primary.opacity(0.12))
            .overlay {
                Image(systemName: systemImage)
                    .font(.largeTitle)
                    .foregroundStyle(FestumColor.primary)
            }
    }
}

struct FestumRemoteImage: View {
    let urlString: String
    let systemImage: String
    var contentMode: ContentMode = .fill
    @StateObject private var loader = FestumImageLoader()

    var body: some View {
        Group {
            if let image = loader.image {
                resized(image)
                    .transition(.opacity)
            } else if loader.isLoading {
                Rectangle()
                    .fill(.quaternary)
                    .overlay { ProgressView() }
            } else {
                FestumIconPlaceholder(systemImage: systemImage)
            }
        }
        .task(id: urlString) {
            loader.load(urlString: urlString)
        }
        .animation(.snappy, value: loader.image != nil)
    }

    @ViewBuilder
    private func resized(_ image: Image) -> some View {
        if contentMode == .fit {
            image
                .resizable()
                .scaledToFit()
        } else {
            image
                .resizable()
                .scaledToFill()
        }
    }
}
