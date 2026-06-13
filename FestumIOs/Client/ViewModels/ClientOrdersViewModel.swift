import Foundation

@MainActor
final class ClientOrdersViewModel: ObservableObject {
    @Published private(set) var orders: [ClientOrderItem] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let loadOrdersUseCase: LoadOrdersUseCase

    init(loadOrdersUseCase: LoadOrdersUseCase = LoadOrdersUseCase(repository: ClientOrdersService())) {
        self.loadOrdersUseCase = loadOrdersUseCase
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            orders = try await loadOrdersUseCase.execute(includeItems: true)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? L10n.Error.ordersLoadFailed
        }
    }
}
