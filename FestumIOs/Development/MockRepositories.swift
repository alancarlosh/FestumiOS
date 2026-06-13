import Foundation

#if DEBUG

struct MockAuthRepository: AuthServicing {
    var session = AuthSession(accessToken: "preview-token", role: .client, displayName: "Cliente Demo")

    func login(email: String, password: String) async throws -> AuthSession {
        session
    }

    func register(
        firstName: String,
        lastName: String,
        email: String,
        password: String,
        role: AccountRole
    ) async throws -> AuthSession {
        AuthSession(accessToken: "preview-token", role: role, displayName: "\(firstName) \(lastName)")
    }
}

struct MockClientServicesRepository: ClientServicesServicing {
    var sections: [(category: ClientServiceCategory, items: [ClientServiceItem])] = [
        (.socialHalls, [.previewVenue]),
        (.dj, [.previewMusic])
    ]

    func getHomeSections() async throws -> [(category: ClientServiceCategory, items: [ClientServiceItem])] {
        sections
    }

    func getServices(category: ClientServiceCategory) async throws -> [ClientServiceItem] {
        sections.first { $0.category == category }?.items ?? []
    }

    func getService(category: ClientServiceCategory, serviceId: String) async throws -> ClientServiceItem? {
        sections.flatMap(\.items).first { $0.id == serviceId }
    }
}

struct MockClientCartRepository: ClientCartServicing {
    var items: [ClientCartItem] = [.preview]

    func getItems() async throws -> [ClientCartItem] {
        items
    }

    func containsService(_ serviceId: String) async throws -> Bool {
        items.contains { $0.serviceId == serviceId }
    }

    func addService(
        serviceId: String,
        name: String,
        unitPriceCents: Int,
        productId: String?,
        productName: String?,
        selectedProductIds: [String]
    ) async throws -> Bool {
        true
    }

    func removeItem(id: String) async throws -> ClientCartItem? {
        items.first { $0.id == id }
    }

    func restore(item: ClientCartItem, index: Int) async throws {}

    func clear() async throws {}
}

struct MockClientOrdersRepository: ClientOrdersServicing {
    var orders: [ClientOrderItem] = [.preview]

    func getOrders(includeItems: Bool) async throws -> [ClientOrderItem] {
        orders
    }

    func getOrder(id: String) async throws -> ClientOrderItem? {
        orders.first { $0.id == id }
    }

    func updateStatus(orderId: String, status: ClientOrderStatus) async throws {}

    func submitOrderRequest(items: [ClientCartItem], eventDate: Date, notes: String?) async throws -> ClientOrderItem {
        .preview
    }

    func checkoutCart() async throws -> ClientOrderItem {
        .preview
    }
}

extension ClientServiceItem {
    static let previewVenue = ClientServiceItem(
        id: "venue-1",
        name: "Jardin Vista Luna",
        subtitle: "Espacio para bodas y eventos sociales",
        description: "Jardin con terraza, mobiliario base y asistencia para montaje.",
        priceLabel: "",
        unitPriceCents: 1850000,
        badge: "Popular",
        products: [.previewBanquet],
        imageKey: "",
        imageURL: "",
        galleryImageURLs: [],
        imageExpiresAt: nil,
        displayNameShort: nil,
        displaySubtitleShort: nil
    )

    static let previewMusic = ClientServiceItem(
        id: "music-1",
        name: "DJ & Audio Premium",
        subtitle: "Musica, iluminacion y audio profesional",
        description: "Servicio de DJ con cabina, iluminacion ambiental y sonorizacion.",
        priceLabel: "",
        unitPriceCents: 620000,
        badge: "Nuevo",
        products: [],
        imageKey: "",
        imageURL: "",
        galleryImageURLs: [],
        imageExpiresAt: nil,
        displayNameShort: nil,
        displaySubtitleShort: nil
    )
}

extension ClientServiceProduct {
    static let previewBanquet = ClientServiceProduct(
        id: "banquet-1",
        serviceId: "venue-1",
        name: "Banquete 3 tiempos",
        description: "Menu personalizable para invitados.",
        priceLabel: "$850 por persona",
        unitPriceCents: 85000,
        category: "banquet",
        imageKey: "",
        imageURL: "",
        imageExpiresAt: nil
    )
}

extension ClientCartItem {
    static let preview = ClientCartItem(
        id: "cart-1",
        serviceId: "venue-1",
        name: "Jardin Vista Luna",
        quantity: 1,
        unitPriceCents: 1850000,
        serviceName: "Jardin Vista Luna",
        selectedProductIds: ["banquet-1"]
    )
}

extension ClientOrderItem {
    static let preview = ClientOrderItem(
        id: "ORD-1001",
        title: "Jardin Vista Luna",
        status: .confirmed,
        totalLabel: "$21,460 MXN",
        items: [.preview],
        totalCents: 2146000,
        subtotalCents: 1850000,
        serviceFeeCents: 92500,
        taxCents: 203500,
        currency: "MXN"
    )
}

extension ClientOrderLineItem {
    static let preview = ClientOrderLineItem(
        serviceId: "venue-1",
        serviceName: "Jardin Vista Luna",
        productId: nil,
        productName: nil,
        unitPriceCents: 1850000,
        totalItemCents: 1850000,
        selectedProductIds: ["banquet-1"],
        selectedProducts: [.preview]
    )
}

extension ClientOrderSelectedProduct {
    static let preview = ClientOrderSelectedProduct(
        id: "banquet-1",
        name: "Banquete 3 tiempos",
        unitPriceCents: 85000
    )
}

#endif
