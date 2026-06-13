import Foundation

@MainActor
final class ClientHomeViewModel: ObservableObject {
    @Published private(set) var sections: [(category: ClientServiceCategory, items: [ClientServiceItem])] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let loadHomeSectionsUseCase: LoadClientHomeSectionsUseCase

    init(loadHomeSectionsUseCase: LoadClientHomeSectionsUseCase = LoadClientHomeSectionsUseCase(repository: ClientServicesService())) {
        self.loadHomeSectionsUseCase = loadHomeSectionsUseCase
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            sections = try await loadHomeSectionsUseCase.execute()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? L10n.Error.servicesLoadFailed
        }
    }
}
