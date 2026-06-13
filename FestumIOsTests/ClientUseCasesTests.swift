import XCTest
@testable import FestumIOs

final class ClientUseCasesTests: XCTestCase {
    func testAddServiceToCartPassesServiceAndSelectedProducts() async throws {
        let cartRepository = CartRepositorySpy()
        let useCase = AddServiceToCartUseCase(repository: cartRepository)

        let didAdd = try await useCase.execute(
            service: .previewVenue,
            selectedProducts: [.previewBanquet]
        )

        XCTAssertTrue(didAdd)
        XCTAssertEqual(cartRepository.addedServiceId, "venue-1")
        XCTAssertEqual(cartRepository.addedName, "Jardin Vista Luna")
        XCTAssertEqual(cartRepository.addedProductId, "banquet-1")
        XCTAssertEqual(cartRepository.addedSelectedProductIds, ["banquet-1"])
    }

    func testSubmitCheckoutUsesFallbackTitleAndClearsCart() async throws {
        let cartRepository = CartRepositorySpy()
        let ordersRepository = OrdersRepositorySpy(
            submittedOrder: ClientOrderItem(
                id: "order-1",
                title: "",
                status: .pendingPayment,
                totalLabel: "",
                items: [],
                totalCents: nil,
                subtotalCents: nil,
                serviceFeeCents: nil,
                taxCents: nil,
                currency: "MXN"
            )
        )
        let useCase = SubmitCheckoutUseCase(
            cartRepository: cartRepository,
            ordersRepository: ordersRepository
        )

        let order = try await useCase.execute(
            items: [.preview],
            eventDate: Date(timeIntervalSince1970: 0),
            notes: "Mesa cerca del jardin"
        )

        XCTAssertEqual(order.title, "Jardin Vista Luna")
        XCTAssertEqual(order.totalLabel, ClientOrderMapper.estimatedTotalLabel(for: [.preview]))
        XCTAssertTrue(cartRepository.didClear)
        let submittedServiceIds = ordersRepository.submittedItems.map { $0.serviceId }
        XCTAssertEqual(submittedServiceIds, ["venue-1"])
    }

    func testCancelOrderFallsBackToCancelledStatusWhenRepositoryDoesNotReturnOrder() async throws {
        let ordersRepository = OrdersRepositorySpy(submittedOrder: .preview)
        ordersRepository.orderAfterStatusUpdate = nil
        let useCase = CancelOrderUseCase(repository: ordersRepository)

        let order = try await useCase.execute(order: .preview)

        XCTAssertEqual(order.status, .cancelled)
        XCTAssertEqual(ordersRepository.updatedStatus, .cancelled)
    }
}

private final class CartRepositorySpy: ClientCartServicing {
    var addedServiceId: String?
    var addedName: String?
    var addedProductId: String?
    var addedSelectedProductIds: [String] = []
    var didClear = false

    func getItems() async throws -> [ClientCartItem] {
        [.preview]
    }

    func containsService(_ serviceId: String) async throws -> Bool {
        false
    }

    func addService(
        serviceId: String,
        name: String,
        unitPriceCents: Int,
        productId: String?,
        productName: String?,
        selectedProductIds: [String]
    ) async throws -> Bool {
        addedServiceId = serviceId
        addedName = name
        addedProductId = productId
        addedSelectedProductIds = selectedProductIds
        return true
    }

    func removeItem(id: String) async throws -> ClientCartItem? {
        nil
    }

    func restore(item: ClientCartItem, index: Int) async throws {}

    func clear() async throws {
        didClear = true
    }
}

private final class OrdersRepositorySpy: ClientOrdersServicing {
    var submittedOrder: ClientOrderItem
    var submittedItems: [ClientCartItem] = []
    var updatedStatus: ClientOrderStatus?
    var orderAfterStatusUpdate: ClientOrderItem?

    init(submittedOrder: ClientOrderItem) {
        self.submittedOrder = submittedOrder
        self.orderAfterStatusUpdate = submittedOrder
    }

    func getOrders(includeItems: Bool) async throws -> [ClientOrderItem] {
        [.preview]
    }

    func getOrder(id: String) async throws -> ClientOrderItem? {
        orderAfterStatusUpdate
    }

    func updateStatus(orderId: String, status: ClientOrderStatus) async throws {
        updatedStatus = status
    }

    func submitOrderRequest(items: [ClientCartItem], eventDate: Date, notes: String?) async throws -> ClientOrderItem {
        submittedItems = items
        return submittedOrder
    }

    func checkoutCart() async throws -> ClientOrderItem {
        submittedOrder
    }
}
