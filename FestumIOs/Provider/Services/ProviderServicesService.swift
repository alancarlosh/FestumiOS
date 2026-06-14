import Foundation

final class ProviderServicesService {
    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    func getServices() async throws -> ProviderServicesResponse {
        let payload = try await apiClient.getJSON("/api/v1/providers/me/services")
        return try ProviderServiceMapper.mapServices(payload)
    }

    func createService(_ request: ProviderServiceUpsertRequest) async throws -> ProviderServiceItem {
        let payload = try await apiClient.postJSON("/api/v1/providers/me/services", body: request)
        guard let payload else { throw APIError.invalidResponse }
        return ProviderServiceMapper.mapServicePayload(try Self.object(payload))
    }

    func updateService(serviceId: String, request: ProviderServiceUpsertRequest) async throws -> ProviderServiceItem {
        let payload = try await apiClient.patchJSON("/api/v1/providers/me/services/\(serviceId)", body: request)
        guard let payload else { throw APIError.invalidResponse }
        return ProviderServiceMapper.mapServicePayload(try Self.object(payload))
    }

    func updateServiceStatus(serviceId: String, status: String) async throws -> ProviderServiceItem {
        let payload = try await apiClient.patchJSON(
            "/api/v1/providers/me/services/\(serviceId)/status",
            body: StatusRequest(status: status)
        )
        guard let payload else { throw APIError.invalidResponse }
        return ProviderServiceMapper.mapServicePayload(try Self.object(payload))
    }

    func deleteService(serviceId: String) async throws {
        _ = try await apiClient.deleteJSON("/api/v1/providers/me/services/\(serviceId)")
    }

    func uploadServiceImage(serviceId: String, imageData: Data, isMain: Bool) async throws -> ProviderServiceItem {
        _ = try await apiClient.uploadMultipart(
            "/api/v1/providers/me/services/\(serviceId)/images",
            fileData: imageData,
            fileName: "service-\(serviceId).jpg",
            mimeType: "image/jpeg",
            fields: ["is_main": isMain ? "true" : "false"]
        )
        return try await refreshedService(serviceId: serviceId)
    }

    func refreshedService(serviceId: String) async throws -> ProviderServiceItem {
        let services = try await getServices().items
        guard let item = services.first(where: { $0.id == serviceId }) else {
            throw APIError.invalidResponse
        }
        return item
    }

    func getProducts(serviceId: String) async throws -> ProviderProductsResponse {
        let payload = try await apiClient.getJSON("/api/v1/providers/me/services/\(serviceId)/products")
        return try ProviderServiceMapper.mapProducts(payload)
    }

    func createProduct(serviceId: String, request: ProviderProductUpsertRequest) async throws -> ProviderProductItem {
        let payload = try await apiClient.postJSON("/api/v1/providers/me/services/\(serviceId)/products", body: request)
        guard let payload else { throw APIError.invalidResponse }
        return ProviderServiceMapper.mapProductPayload(try Self.object(payload))
    }

    func getProduct(productId: String) async throws -> ProviderProductItem {
        let payload = try await apiClient.getJSON("/api/v1/providers/me/products/\(productId)")
        return ProviderServiceMapper.mapProductPayload(try Self.object(payload))
    }

    func updateProduct(productId: String, request: ProviderProductUpsertRequest) async throws -> ProviderProductItem {
        let payload = try await apiClient.patchJSON("/api/v1/providers/me/products/\(productId)", body: request)
        guard let payload else { throw APIError.invalidResponse }
        return ProviderServiceMapper.mapProductPayload(try Self.object(payload))
    }

    func updateProductStatus(productId: String, status: String) async throws -> ProviderProductItem {
        let payload = try await apiClient.patchJSON(
            "/api/v1/providers/me/products/\(productId)/status",
            body: StatusRequest(status: status)
        )
        guard let payload else { throw APIError.invalidResponse }
        return ProviderServiceMapper.mapProductPayload(try Self.object(payload))
    }

    func uploadProductImage(productId: String, imageData: Data, isMain: Bool) async throws -> ProviderProductItem {
        _ = try await apiClient.uploadMultipart(
            "/api/v1/providers/me/products/\(productId)/images",
            fileData: imageData,
            fileName: "product-\(productId).jpg",
            mimeType: "image/jpeg",
            fields: ["is_main": isMain ? "true" : "false"]
        )
        return try await getProduct(productId: productId)
    }

    func deleteProduct(productId: String) async throws {
        _ = try await apiClient.deleteJSON("/api/v1/providers/me/products/\(productId)")
    }

    private static func object(_ payload: Any) throws -> [String: Any] {
        guard let json = payload as? [String: Any] else {
            throw APIError.invalidResponse
        }
        return json
    }
}

private struct StatusRequest: Encodable {
    let status: String
}
