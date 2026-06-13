import Foundation

@MainActor
final class ClientTabStateStore: ObservableObject {
    @Published private(set) var cartCount = 0
    @Published private(set) var ordersCount = 0
    @Published private(set) var cartRevision = 0
    @Published private(set) var ordersRevision = 0

    private let cartService: any ClientCartServicing
    private let ordersService: any ClientOrdersServicing

    init(
        cartService: any ClientCartServicing = ClientCartService(),
        ordersService: any ClientOrdersServicing = ClientOrdersService()
    ) {
        self.cartService = cartService
        self.ordersService = ordersService
    }

    func setCartCount(_ value: Int) {
        cartCount = max(0, value)
    }

    func setOrdersCount(_ value: Int) {
        ordersCount = max(0, value)
    }

    func markCartChanged() {
        cartRevision += 1
    }

    func markOrdersChanged() {
        ordersRevision += 1
    }

    func refreshCartCount() async {
        do {
            let items = try await cartService.getItems()
            setCartCount(items.count)
        } catch {
            // Keep the current badge if a refresh fails; the visible screen will show the error.
        }
    }

    func refreshOrdersCount() async {
        do {
            let orders = try await ordersService.getOrders(includeItems: false)
            setOrdersCount(orders.count)
        } catch {
            // Keep the current badge if a refresh fails; the visible screen will show the error.
        }
    }

    func refreshAll() async {
        await refreshCartCount()
        await refreshOrdersCount()
    }
}
