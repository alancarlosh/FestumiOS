import Foundation

@MainActor
final class ClientServiceDetailViewModel: ObservableObject {
    @Published private(set) var service: ClientServiceItem
    @Published private(set) var isLoading = false
    @Published private(set) var isAddingToCart = false
    @Published private(set) var isInCart = false
    @Published var errorMessage: String?
    @Published var selectedProductIds: Set<String> = []
    @Published var successMessage: String?

    private let category: ClientServiceCategory
    private let serviceId: String
    private let loadServiceDetailUseCase: LoadClientServiceDetailUseCase
    private let addServiceToCartUseCase: AddServiceToCartUseCase

    init(
        category: ClientServiceCategory,
        initialService: ClientServiceItem,
        loadServiceDetailUseCase: LoadClientServiceDetailUseCase = LoadClientServiceDetailUseCase(
            servicesRepository: ClientServicesService(),
            cartRepository: ClientCartService()
        ),
        addServiceToCartUseCase: AddServiceToCartUseCase = AddServiceToCartUseCase(repository: ClientCartService())
    ) {
        self.category = category
        self.service = initialService
        self.serviceId = initialService.id
        self.loadServiceDetailUseCase = loadServiceDetailUseCase
        self.addServiceToCartUseCase = addServiceToCartUseCase
    }

    var selectedProducts: [ClientServiceProduct] {
        guard !selectedProductIds.isEmpty else { return [] }
        return service.products.filter { selectedProductIds.contains($0.id) }
    }

    var callToActionTitle: String {
        if isInCart {
            return "Ver carrito"
        }
        if isAddingToCart {
            return "Agregando..."
        }
        if service.products.isEmpty {
            return "Agregar al carrito"
        }
        if selectedProductIds.isEmpty {
            return "Selecciona productos"
        }
        return "Agregar \(selectedProductIds.count) al carrito"
    }

    var canAddToCart: Bool {
        if isInCart {
            return true
        }
        return !isAddingToCart && (service.products.isEmpty || !selectedProductIds.isEmpty)
    }

    func loadDetail() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let detail = try await loadServiceDetailUseCase.execute(category: category, serviceId: serviceId)
            if let updated = detail.service {
                service = updated
            }
            isInCart = detail.isInCart
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? L10n.Error.serviceDetailLoadFailed
        }
    }

    func toggleProduct(_ product: ClientServiceProduct) {
        guard !isInCart else { return }
        if selectedProductIds.contains(product.id) {
            selectedProductIds.remove(product.id)
        } else {
            selectedProductIds.insert(product.id)
        }
    }

    func addToCart() async -> Bool {
        guard canAddToCart, !isInCart else { return isInCart }
        isAddingToCart = true
        errorMessage = nil
        successMessage = nil
        defer { isAddingToCart = false }

        do {
            let added = try await addServiceToCartUseCase.execute(
                service: service,
                selectedProducts: selectedProducts
            )

            isInCart = true
            successMessage = added ? L10n.Success.serviceAddedToCart : L10n.Success.serviceAlreadyInCart
            return true
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? L10n.Error.serviceAddFailed
            return false
        }
    }
}
