import Foundation

struct LoadClientHomeSectionsUseCase {
    private let repository: any ClientServicesServicing

    init(repository: any ClientServicesServicing) {
        self.repository = repository
    }

    func execute() async throws -> [(category: ClientServiceCategory, items: [ClientServiceItem])] {
        try await repository.getHomeSections()
    }
}

struct LoadClientServiceDetailUseCase {
    private let servicesRepository: any ClientServicesServicing
    private let cartRepository: any ClientCartServicing

    init(
        servicesRepository: any ClientServicesServicing,
        cartRepository: any ClientCartServicing
    ) {
        self.servicesRepository = servicesRepository
        self.cartRepository = cartRepository
    }

    func execute(category: ClientServiceCategory, serviceId: String) async throws -> (service: ClientServiceItem?, isInCart: Bool) {
        async let service = servicesRepository.getService(category: category, serviceId: serviceId)
        async let isInCart = cartRepository.containsService(serviceId)
        return try await (service, isInCart)
    }
}

struct AddServiceToCartUseCase {
    private let repository: any ClientCartServicing

    init(repository: any ClientCartServicing) {
        self.repository = repository
    }

    func execute(service: ClientServiceItem, selectedProducts: [ClientServiceProduct]) async throws -> Bool {
        let selectedIds = selectedProducts.map(\.id)
        let singleProduct = selectedProducts.count == 1 ? selectedProducts.first : nil

        return try await repository.addService(
            serviceId: service.id,
            name: service.resolvedName,
            unitPriceCents: service.unitPriceCents,
            productId: singleProduct?.id,
            productName: singleProduct?.name,
            selectedProductIds: selectedIds
        )
    }
}

struct LoadCartItemsUseCase {
    private let repository: any ClientCartServicing

    init(repository: any ClientCartServicing) {
        self.repository = repository
    }

    func execute() async throws -> [ClientCartItem] {
        try await repository.getItems()
    }
}

struct RemoveCartItemUseCase {
    private let repository: any ClientCartServicing

    init(repository: any ClientCartServicing) {
        self.repository = repository
    }

    func execute(id: String) async throws {
        _ = try await repository.removeItem(id: id)
    }
}

struct SubmitCheckoutUseCase {
    private let cartRepository: any ClientCartServicing
    private let ordersRepository: any ClientOrdersServicing

    init(
        cartRepository: any ClientCartServicing,
        ordersRepository: any ClientOrdersServicing
    ) {
        self.cartRepository = cartRepository
        self.ordersRepository = ordersRepository
    }

    func execute(items: [ClientCartItem], eventDate: Date, notes: String) async throws -> ClientOrderItem {
        var order = try await ordersRepository.submitOrderRequest(
            items: items,
            eventDate: eventDate,
            notes: notes
        )

        let fallbackTitle = ClientOrderMapper.fallbackTitle(for: items)
        let fallbackTotal = ClientOrderMapper.estimatedTotalLabel(for: items)
        order = ClientOrderItem(
            id: order.id,
            title: order.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallbackTitle : order.title,
            status: order.status,
            totalLabel: ClientOrderMapper.looksInvalidTotalLabel(order.totalLabel) ? fallbackTotal : order.totalLabel,
            items: order.items,
            totalCents: order.totalCents,
            subtotalCents: order.subtotalCents,
            serviceFeeCents: order.serviceFeeCents,
            taxCents: order.taxCents,
            currency: order.currency
        )

        try await cartRepository.clear()
        return order
    }
}

struct LoadOrdersUseCase {
    private let repository: any ClientOrdersServicing

    init(repository: any ClientOrdersServicing) {
        self.repository = repository
    }

    func execute(includeItems: Bool) async throws -> [ClientOrderItem] {
        try await repository.getOrders(includeItems: includeItems)
    }
}

struct LoadOrderDetailUseCase {
    private let repository: any ClientOrdersServicing

    init(repository: any ClientOrdersServicing) {
        self.repository = repository
    }

    func execute(id: String) async throws -> ClientOrderItem? {
        try await repository.getOrder(id: id)
    }
}

struct CancelOrderUseCase {
    private let repository: any ClientOrdersServicing

    init(repository: any ClientOrdersServicing) {
        self.repository = repository
    }

    func execute(order: ClientOrderItem) async throws -> ClientOrderItem {
        try await repository.updateStatus(orderId: order.id, status: .cancelled)
        if let updated = try await repository.getOrder(id: order.id) {
            return updated
        }

        return ClientOrderItem(
            id: order.id,
            title: order.title,
            status: .cancelled,
            totalLabel: order.totalLabel,
            items: order.items,
            totalCents: order.totalCents,
            subtotalCents: order.subtotalCents,
            serviceFeeCents: order.serviceFeeCents,
            taxCents: order.taxCents,
            currency: order.currency
        )
    }
}
