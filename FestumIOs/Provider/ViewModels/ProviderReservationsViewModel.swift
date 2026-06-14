import Foundation

@MainActor
final class ProviderReservationsViewModel: ObservableObject {
    @Published var requests: [ProviderOrderRequestItem] = []
    @Published var products: [ProviderProductReservationSummary] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var decidingRequestIds: Set<String> = []
    @Published var deletingProductIds: Set<String> = []

    private let service: ProviderReservationsService

    init(service: ProviderReservationsService = ProviderReservationsService()) {
        self.service = service
    }

    var upcomingBookings: [(product: ProviderProductReservationSummary, booking: ProviderBookingSummary)] {
        products
            .compactMap { product in
                product.nextBooking.map { (product: product, booking: $0) }
            }
            .sorted { lhs, rhs in
                (lhs.booking.date ?? .distantFuture) < (rhs.booking.date ?? .distantFuture)
            }
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let payload = try await service.load()
            requests = payload.requests
            products = payload.products
        } catch {
            errorMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudieron cargar las reservaciones.")
        }
    }

    func decide(_ request: ProviderOrderRequestItem, accept: Bool) async {
        guard !decidingRequestIds.contains(request.id) else { return }
        decidingRequestIds.insert(request.id)
        defer { decidingRequestIds.remove(request.id) }

        do {
            try await service.decideRequest(requestId: request.id, accept: accept)
            requests.removeAll { $0.id == request.id }
            await load()
        } catch {
            errorMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudo actualizar la solicitud.")
        }
    }

    func delete(_ product: ProviderProductReservationSummary) async {
        guard !deletingProductIds.contains(product.id) else { return }
        deletingProductIds.insert(product.id)
        defer { deletingProductIds.remove(product.id) }

        do {
            try await service.deleteProduct(productId: product.id)
            products.removeAll { $0.id == product.id }
        } catch {
            errorMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudo eliminar el producto.")
        }
    }

    func isDeciding(_ request: ProviderOrderRequestItem) -> Bool {
        decidingRequestIds.contains(request.id)
    }

    func isDeleting(_ product: ProviderProductReservationSummary) -> Bool {
        deletingProductIds.contains(product.id)
    }
}
