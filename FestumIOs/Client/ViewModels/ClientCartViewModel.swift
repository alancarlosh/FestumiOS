import Foundation

@MainActor
final class ClientCartViewModel: ObservableObject {
    @Published private(set) var items: [ClientCartItem] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isMutating = false
    @Published private(set) var createdOrder: ClientOrderItem?
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let loadCartItemsUseCase: LoadCartItemsUseCase
    private let removeCartItemUseCase: RemoveCartItemUseCase
    private let submitCheckoutUseCase: SubmitCheckoutUseCase

    init(
        loadCartItemsUseCase: LoadCartItemsUseCase = LoadCartItemsUseCase(repository: ClientCartService()),
        removeCartItemUseCase: RemoveCartItemUseCase = RemoveCartItemUseCase(repository: ClientCartService()),
        submitCheckoutUseCase: SubmitCheckoutUseCase = SubmitCheckoutUseCase(
            cartRepository: ClientCartService(),
            ordersRepository: ClientOrdersService()
        )
    ) {
        self.loadCartItemsUseCase = loadCartItemsUseCase
        self.removeCartItemUseCase = removeCartItemUseCase
        self.submitCheckoutUseCase = submitCheckoutUseCase
    }

    var subtotalCents: Int {
        items.reduce(0) { $0 + $1.lineTotalCents }
    }

    var subtotalLabel: String {
        FestumPriceFormatter.currency(cents: subtotalCents)
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            items = try await loadCartItemsUseCase.execute()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? L10n.Error.cartLoadFailed
        }
    }

    func remove(_ item: ClientCartItem) async {
        guard !isMutating else { return }
        isMutating = true
        errorMessage = nil
        successMessage = nil
        defer { isMutating = false }

        do {
            try await removeCartItemUseCase.execute(id: item.id)
            items.removeAll { $0.id == item.id }
            successMessage = L10n.Success.cartRemoved
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? L10n.Error.cartRemoveFailed
        }
    }

    func checkout(eventDate: Date, notes: String) async -> Bool {
        guard !items.isEmpty, !isMutating else { return false }
        isMutating = true
        errorMessage = nil
        successMessage = nil
        defer { isMutating = false }

        do {
            let order = try await submitCheckoutUseCase.execute(
                items: items,
                eventDate: eventDate,
                notes: notes
            )
            items = []
            createdOrder = order
            successMessage = L10n.Success.checkoutSent
            return true
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? L10n.Error.checkoutFailed
            return false
        }
    }

    func consumeCreatedOrder() -> ClientOrderItem? {
        defer { createdOrder = nil }
        return createdOrder
    }

}
