import SwiftUI

struct ClientHomeView: View {
    @EnvironmentObject private var sessionStore: AuthSessionStore
    @EnvironmentObject private var tabState: ClientTabStateStore
    @StateObject private var viewModel: ClientHomeViewModel

    private let dependencies: AppDependencies

    init(dependencies: AppDependencies = .live) {
        self.dependencies = dependencies
        _viewModel = StateObject(
            wrappedValue: ClientHomeViewModel(
                loadHomeSectionsUseCase: dependencies.loadClientHomeSectionsUseCase
            )
        )
    }

    var body: some View {
        TabView {
            NavigationStack {
                Group {
                    if viewModel.isLoading && viewModel.sections.isEmpty {
                        FestumScreenStateView(kind: .loading("Cargando servicios"))
                    } else if let errorMessage = viewModel.errorMessage, viewModel.sections.isEmpty {
                        FestumScreenStateView(
                            kind: .error(
                                title: "No pudimos cargar servicios",
                                message: errorMessage,
                                systemImage: "wifi.exclamationmark"
                            ),
                            actionTitle: "Reintentar"
                        ) {
                            Task { await viewModel.load() }
                        }
                    } else if viewModel.sections.isEmpty {
                        FestumScreenStateView(
                            kind: .empty(
                                title: "Servicios",
                                message: "Aun no hay servicios disponibles.",
                                systemImage: "square.grid.2x2"
                            )
                        )
                    } else {
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 26) {
                                ForEach(viewModel.sections, id: \.category.id) { section in
                                    ServiceSectionView(
                                        category: section.category,
                                        items: section.items,
                                        dependencies: dependencies
                                    )
                                }
                            }
                            .padding(.vertical, 18)
                        }
                        .refreshable {
                            await viewModel.load()
                        }
                    }
                }
                .navigationTitle("Servicios")
                .toolbar {
                    Button("Salir") {
                        sessionStore.signOut()
                    }
                }
                .task {
                    await viewModel.load()
                }
            }
            .tabItem {
                Label("Servicios", systemImage: "square.grid.2x2")
            }

            NavigationStack {
                ClientCartView(dependencies: dependencies)
            }
            .tabItem {
                Label("Carrito", systemImage: "cart")
            }
            .badge(tabState.cartCount > 0 ? "\(tabState.cartCount)" : nil)

            NavigationStack {
                ClientOrdersView(dependencies: dependencies)
            }
            .tabItem {
                Label("Pedidos", systemImage: "list.bullet.rectangle")
            }
            .badge(tabState.ordersCount > 0 ? "\(tabState.ordersCount)" : nil)
        }
        .task {
            await tabState.refreshAll()
        }
    }
}

private struct ServiceSectionView: View {
    let category: ClientServiceCategory
    let items: [ClientServiceItem]
    let dependencies: AppDependencies

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: category.systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(FestumColor.primary)
                    .frame(width: 26, height: 26)
                    .background(FestumColor.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 6))

                Text(category.title)
                    .font(.headline)

                Spacer()
            }
            .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 12) {
                    ForEach(items) { item in
                        NavigationLink {
                            ClientServiceDetailView(category: category, service: item, dependencies: dependencies)
                        } label: {
                            ServiceCardView(item: item)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }
}

private struct ServiceCardView: View {
    let item: ClientServiceItem

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            FestumRemoteImage(urlString: item.imageURL, systemImage: "photo")
                .frame(height: 112)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 5) {
                Text(item.cardName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .frame(minHeight: 36, alignment: .topLeading)

                Text(item.cardSubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .frame(minHeight: 32, alignment: .topLeading)

                HStack(alignment: .center) {
                    Text(item.resolvedPriceLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(FestumColor.primary)
                        .lineLimit(1)

                    Spacer(minLength: 8)

                    Image(systemName: "chevron.right.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(FestumColor.primary.opacity(0.85))
                }
            }
        }
        .frame(width: 196, alignment: .leading)
        .padding(10)
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.secondary.opacity(0.16))
        }
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}

#if DEBUG
#Preview("Client Home") {
    ClientHomeView(dependencies: .preview)
        .environmentObject(AuthSessionStore())
        .environmentObject(
            ClientTabStateStore(
                cartService: AppDependencies.preview.clientCartService,
                ordersService: AppDependencies.preview.clientOrdersService
            )
        )
}
#endif
