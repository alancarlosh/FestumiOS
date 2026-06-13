import Foundation

protocol ClientServicesServicing {
    func getHomeSections() async throws -> [(category: ClientServiceCategory, items: [ClientServiceItem])]
    func getServices(category: ClientServiceCategory) async throws -> [ClientServiceItem]
    func getService(category: ClientServiceCategory, serviceId: String) async throws -> ClientServiceItem?
}

final class ClientServicesService: ClientServicesServicing {
    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    func getHomeSections() async throws -> [(category: ClientServiceCategory, items: [ClientServiceItem])] {
        let payload = try await apiClient.getJSON("/api/v1/client/services/home")
        guard let map = payload as? [String: Any] else {
            throw APIError.invalidResponse
        }

        var sections: [(ClientServiceCategory, [ClientServiceItem])] = []
        var uncategorized: [ClientServiceItem] = []

        for (key, value) in map where ClientServiceCategory(slug: key) == nil {
            let mapped = ClientServiceMapper.extractList(value).map {
                ClientServiceMapper.mapService($0, imageUseCase: .list, productImageUseCase: .list)
            }
            uncategorized.append(contentsOf: mapped)
        }

        for category in ClientServiceCategory.allCases {
            var items = ClientServiceMapper.extractList(map[category.slug]).map {
                ClientServiceMapper.mapService($0, imageUseCase: .list, productImageUseCase: .list)
            }
            if category == .uncategorized {
                items.append(contentsOf: uncategorized)
            }
            if !items.isEmpty {
                sections.append((category, items))
            }
        }

        return sections
    }

    func getServices(category: ClientServiceCategory) async throws -> [ClientServiceItem] {
        let payload = try await apiClient.getJSON(
            "/api/v1/client/services",
            query: [URLQueryItem(name: "category", value: category.slug)]
        )
        return ClientServiceMapper.extractList(payload).map {
            ClientServiceMapper.mapService($0, imageUseCase: .list, productImageUseCase: .list)
        }
    }

    func getService(category: ClientServiceCategory, serviceId: String) async throws -> ClientServiceItem? {
        let payload = try await apiClient.getJSON(
            "/api/v1/client/services/\(serviceId)",
            query: [URLQueryItem(name: "category", value: category.slug)]
        )
        guard let map = payload as? [String: Any] else {
            return nil
        }
        return ClientServiceMapper.mapService(map, imageUseCase: .detail, productImageUseCase: .list)
    }
}
