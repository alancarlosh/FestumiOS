import Foundation

@MainActor
final class ClientOrderDetailViewModel: ObservableObject {
    @Published private(set) var order: ClientOrderItem
    @Published private(set) var isLoading = false
    @Published private(set) var isMutating = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let loadOrderDetailUseCase: LoadOrderDetailUseCase
    private let cancelOrderUseCase: CancelOrderUseCase

    init(
        order: ClientOrderItem,
        loadOrderDetailUseCase: LoadOrderDetailUseCase = LoadOrderDetailUseCase(repository: ClientOrdersService()),
        cancelOrderUseCase: CancelOrderUseCase = CancelOrderUseCase(repository: ClientOrdersService())
    ) {
        self.order = order
        self.loadOrderDetailUseCase = loadOrderDetailUseCase
        self.cancelOrderUseCase = cancelOrderUseCase
    }

    var canCancel: Bool {
        order.status.canTransition(to: .cancelled)
    }

    var totalLabel: String {
        if let totalCents = order.totalCents, totalCents > 0 {
            return FestumPriceFormatter.currency(cents: totalCents)
        }
        return order.resolvedTotalLabel
    }

    var subtotalLabel: String? {
        guard let subtotalCents = order.subtotalCents else { return nil }
        return FestumPriceFormatter.currency(cents: subtotalCents)
    }

    var serviceFeeLabel: String? {
        guard let serviceFeeCents = order.serviceFeeCents else { return nil }
        return FestumPriceFormatter.currency(cents: serviceFeeCents)
    }

    var taxLabel: String? {
        guard let taxCents = order.taxCents else { return nil }
        return FestumPriceFormatter.currency(cents: taxCents)
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            if let detailed = try await loadOrderDetailUseCase.execute(id: order.id) {
                order = detailed
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? L10n.Error.orderDetailLoadFailed
        }
    }

    func cancel() async -> Bool {
        guard canCancel, !isMutating else { return false }
        isMutating = true
        errorMessage = nil
        successMessage = nil
        defer { isMutating = false }

        do {
            order = try await cancelOrderUseCase.execute(order: order)
            successMessage = L10n.Success.orderCancelled
            return true
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? L10n.Error.orderCancelFailed
            return false
        }
    }

}
