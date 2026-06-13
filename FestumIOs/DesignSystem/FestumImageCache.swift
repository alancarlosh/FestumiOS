import SwiftUI

@MainActor
final class FestumImageLoader: ObservableObject {
    @Published private(set) var image: Image?
    @Published private(set) var isLoading = false
    @Published private(set) var didFail = false

    private let cache: FestumImageCaching
    private var task: Task<Void, Never>?

    init(cache: FestumImageCaching? = nil) {
        self.cache = cache ?? FestumImageMemoryCache.shared
    }

    deinit {
        task?.cancel()
    }

    func load(urlString: String) {
        task?.cancel()
        image = nil
        didFail = false

        guard let url = URL(string: urlString), !urlString.isEmpty else {
            didFail = true
            isLoading = false
            return
        }

        if let cachedImage = cache.image(for: url) {
            image = cachedImage
            isLoading = false
            return
        }

        isLoading = true
        task = Task { [cache] in
            do {
                let (data, response) = try await URLSession.shared.data(from: url)
                guard
                    !Task.isCancelled,
                    let httpResponse = response as? HTTPURLResponse,
                    (200..<300).contains(httpResponse.statusCode),
                    let uiImage = UIImage(data: data)
                else {
                    throw URLError(.badServerResponse)
                }

                let loadedImage = Image(uiImage: uiImage)
                cache.insert(loadedImage, for: url)
                image = loadedImage
                isLoading = false
            } catch {
                guard !Task.isCancelled else { return }
                didFail = true
                isLoading = false
            }
        }
    }
}

@MainActor
protocol FestumImageCaching {
    func image(for url: URL) -> Image?
    func insert(_ image: Image, for url: URL)
}

@MainActor
final class FestumImageMemoryCache: FestumImageCaching {
    static let shared = FestumImageMemoryCache()

    private let cache = NSCache<NSURL, FestumCachedImage>()

    private init() {
        cache.countLimit = 120
    }

    func image(for url: URL) -> Image? {
        cache.object(forKey: url as NSURL)?.image
    }

    func insert(_ image: Image, for url: URL) {
        cache.setObject(FestumCachedImage(image), forKey: url as NSURL)
    }
}

private final class FestumCachedImage {
    let image: Image

    init(_ image: Image) {
        self.image = image
    }
}
