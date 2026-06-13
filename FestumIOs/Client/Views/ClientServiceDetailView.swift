import SwiftUI

struct ClientServiceDetailView: View {
    @EnvironmentObject private var tabState: ClientTabStateStore
    @StateObject private var viewModel: ClientServiceDetailViewModel
    private let dependencies: AppDependencies
    @State private var selectedGalleryIndex = 0
    @State private var navigateToCart = false

    init(category: ClientServiceCategory, service: ClientServiceItem, dependencies: AppDependencies = .live) {
        self.dependencies = dependencies
        _viewModel = StateObject(
            wrappedValue: ClientServiceDetailViewModel(
                category: category,
                initialService: service,
                loadServiceDetailUseCase: dependencies.loadClientServiceDetailUseCase,
                addServiceToCartUseCase: dependencies.addServiceToCartUseCase
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                gallery

                VStack(alignment: .leading, spacing: 18) {
                    header
                    description

                    if !viewModel.service.products.isEmpty {
                        products
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 100)
            }
        }
        .navigationTitle(viewModel.service.resolvedName)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            bottomBar
        }
        .task {
            await viewModel.loadDetail()
        }
        .navigationDestination(isPresented: $navigateToCart) {
            ClientCartView(dependencies: dependencies)
        }
        .alert("Carrito", isPresented: Binding(
            get: { viewModel.errorMessage != nil || viewModel.successMessage != nil },
            set: { newValue in
                if !newValue {
                    viewModel.errorMessage = nil
                    viewModel.successMessage = nil
                }
            }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? viewModel.successMessage ?? "")
        }
    }

    private var galleryURLs: [String] {
        let urls = [viewModel.service.imageURL].filter { !$0.isEmpty } + viewModel.service.galleryImageURLs
        return Array(NSOrderedSet(array: urls)) as? [String] ?? urls
    }

    private var gallery: some View {
        TabView(selection: $selectedGalleryIndex) {
            if galleryURLs.isEmpty {
                FestumIconPlaceholder(systemImage: "photo")
                    .tag(0)
            } else {
                ForEach(Array(galleryURLs.enumerated()), id: \.offset) { index, value in
                    FestumRemoteImage(urlString: value, systemImage: "photo")
                    .tag(index)
                }
            }
        }
        .tabViewStyle(.page)
        .frame(height: 280)
        .clipped()
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !viewModel.service.badge.isEmpty {
                FestumBadge(text: viewModel.service.badge)
            }

            Text(viewModel.service.resolvedName)
                .font(.title2.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)

            Text(viewModel.service.resolvedSubtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(viewModel.service.resolvedPriceLabel)
                .font(.headline)
                .foregroundStyle(FestumColor.primary)
        }
    }

    @ViewBuilder
    private var description: some View {
        let text = viewModel.service.description.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Descripcion")
                    .font(.headline)
                Text(text)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var products: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Productos disponibles")
                .font(.headline)

            ForEach(viewModel.service.products) { product in
                ProductRow(
                    product: product,
                    isSelected: viewModel.selectedProductIds.contains(product.id)
                ) {
                    viewModel.toggleProduct(product)
                }
            }
        }
    }

    private var bottomBar: some View {
        VStack(spacing: 10) {
            if viewModel.isLoading {
                ProgressView()
            }

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }

            Button {
                if viewModel.isInCart {
                    navigateToCart = true
                } else {
                    Task {
                        if await viewModel.addToCart() {
                            await tabState.refreshCartCount()
                            tabState.markCartChanged()
                            navigateToCart = true
                        }
                    }
                }
            } label: {
                HStack {
                    if viewModel.isAddingToCart {
                        ProgressView()
                    }
                    Text(viewModel.callToActionTitle)
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!viewModel.canAddToCart)
        }
        .padding(16)
        .background(.bar)
    }
}

#if DEBUG
#Preview("Service Detail") {
    NavigationStack {
        ClientServiceDetailView(
            category: .socialHalls,
            service: .previewVenue,
            dependencies: .preview
        )
    }
    .environmentObject(
        ClientTabStateStore(
            cartService: AppDependencies.preview.clientCartService,
            ordersService: AppDependencies.preview.clientOrdersService
        )
    )
}
#endif

private struct ProductRow: View {
    let product: ClientServiceProduct
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 12) {
                    FestumRemoteImage(urlString: product.imageURL, systemImage: "shippingbox")
                .frame(width: 58, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 4) {
                    Text(product.name.isEmpty ? "Producto sin nombre" : product.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    if !product.description.isEmpty {
                        Text(product.description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Text(product.priceLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(FestumColor.primary)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? FestumColor.primary : Color.secondary.opacity(0.45))
            }
            .padding(12)
            .background(.background, in: RoundedRectangle(cornerRadius: 8))
            .overlay(alignment: .center) {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? FestumColor.primary : Color.secondary.opacity(0.18))
            }
        }
        .buttonStyle(.plain)
    }
}
