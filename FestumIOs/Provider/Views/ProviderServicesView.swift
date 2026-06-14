import SwiftUI

struct ProviderServicesView: View {
    @StateObject private var viewModel = ProviderServicesViewModel()
    @State private var servicePendingDeletion: ProviderServiceItem?
    @State private var showingCreateService = false
    @State private var editingService: ProviderServiceItem?

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.services.isEmpty {
                ProgressView()
            } else if let errorMessage = viewModel.errorMessage, viewModel.services.isEmpty {
                ContentUnavailableView {
                    Label("Mis servicios", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button("Reintentar") {
                        Task { await viewModel.load() }
                    }
                }
            } else {
                List {
                    Section {
                        if viewModel.services.isEmpty {
                            ContentUnavailableView("Sin servicios", systemImage: "briefcase", description: Text("Cuando crees servicios apareceran aqui."))
                                .frame(maxWidth: .infinity)
                                .listRowBackground(Color.clear)
                        } else {
                            ForEach(viewModel.services) { service in
                                ProviderServiceListRow(
                                    service: service,
                                    isMutating: viewModel.isMutating(service),
                                    onToggle: {
                                        Task { await viewModel.toggleStatus(service) }
                                    },
                                    onDelete: {
                                        servicePendingDeletion = service
                                    },
                                    onEdit: {
                                        editingService = service
                                    }
                                )
                            }
                        }
                    } header: {
                        Text("Administra, publica e inactiva los servicios que ofreces.")
                    }
                }
                .listStyle(.insetGrouped)
                .refreshable {
                    await viewModel.load()
                }
            }
        }
        .navigationTitle("Servicios")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingCreateService = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .task {
            if viewModel.services.isEmpty {
                await viewModel.load()
            }
        }
        .alert("Servicios", isPresented: Binding(
            get: { viewModel.errorMessage != nil && !viewModel.services.isEmpty },
            set: { newValue in
                if !newValue {
                    viewModel.errorMessage = nil
                }
            }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .sheet(isPresented: $showingCreateService) {
            ProviderServiceFormView(mode: .create) { saved in
                viewModel.upsert(saved)
            }
        }
        .sheet(item: $editingService) { service in
            ProviderServiceFormView(mode: .edit(service)) { saved in
                viewModel.upsert(saved)
            }
        }
        .confirmationDialog(
            "Eliminar servicio",
            isPresented: Binding(
                get: { servicePendingDeletion != nil },
                set: { newValue in
                    if !newValue {
                        servicePendingDeletion = nil
                    }
                }
            ),
            titleVisibility: .visible
        ) {
            if let service = servicePendingDeletion {
                Button("Eliminar \(service.resolvedName)", role: .destructive) {
                    Task { await viewModel.delete(service) }
                }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Esta accion no se puede deshacer.")
        }
    }
}

private struct ProviderServiceListRow: View {
    let service: ProviderServiceItem
    let isMutating: Bool
    let onToggle: () -> Void
    let onDelete: () -> Void
    let onEdit: () -> Void

    var body: some View {
        NavigationLink {
            ProviderServiceProductsView(service: service)
        } label: {
            ProviderServiceCard(service: service, isMutating: isMutating)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive, action: onDelete) {
                Label("Eliminar", systemImage: "trash")
            }
            Button(action: onEdit) {
                Label("Editar", systemImage: "pencil")
            }
            .tint(.blue)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button(action: onToggle) {
                Label(statusActionTitle, systemImage: statusActionIcon)
            }
            .tint(service.isPublished ? .orange : .green)
        }
    }

    private var statusActionTitle: String {
        service.isPublished ? "Inactivar" : "Publicar"
    }

    private var statusActionIcon: String {
        service.isPublished ? "pause.circle" : "checkmark.circle"
    }
}

private struct ProviderServiceCard: View {
    let service: ProviderServiceItem
    let isMutating: Bool

    var body: some View {
        HStack(spacing: 12) {
            FestumRemoteImage(urlString: service.imageURL, systemImage: "briefcase")
                .frame(width: 74, height: 74)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(service.resolvedName)
                        .font(.headline)
                        .lineLimit(2)

                    if isMutating {
                        ProgressView()
                            .controlSize(.mini)
                    }
                }

                if !service.resolvedSubtitle.isEmpty {
                    Text(service.resolvedSubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                HStack(spacing: 8) {
                    FestumBadge(text: service.statusLabel)

                    if !service.category.isEmpty {
                        Text(service.category)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Text(service.resolvedPriceLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(FestumColor.primary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
    }
}

struct ProviderServiceProductsView: View {
    @StateObject private var viewModel: ProviderServiceProductsViewModel
    @State private var productPendingDeletion: ProviderProductItem?
    @State private var showingCreateProduct = false

    init(service: ProviderServiceItem) {
        _viewModel = StateObject(wrappedValue: ProviderServiceProductsViewModel(service: service))
    }

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.products.isEmpty {
                ProgressView()
            } else if let errorMessage = viewModel.errorMessage, viewModel.products.isEmpty {
                ContentUnavailableView {
                    Label(viewModel.service.resolvedName, systemImage: "wifi.exclamationmark")
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button("Reintentar") {
                        Task { await viewModel.load() }
                    }
                }
            } else {
                List {
                    Section {
                        ProviderServiceSummaryRow(service: viewModel.service)
                    }

                    Section("Productos") {
                        if viewModel.products.isEmpty {
                            ContentUnavailableView("Sin productos", systemImage: "shippingbox", description: Text("Los productos de este servicio apareceran aqui."))
                                .frame(maxWidth: .infinity)
                                .listRowBackground(Color.clear)
                        } else {
                            ForEach(viewModel.products) { product in
                                NavigationLink {
                                    ProviderProductFormView(mode: .edit(service: viewModel.service, product: product)) { saved in
                                        viewModel.upsert(saved)
                                    }
                                } label: {
                                    ProviderProductRow(
                                        product: product,
                                        isDeleting: viewModel.isDeleting(product)
                                    )
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        productPendingDeletion = product
                                    } label: {
                                        Label("Eliminar", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .refreshable {
                    await viewModel.load()
                }
            }
        }
        .navigationTitle(viewModel.service.resolvedName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingCreateProduct = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .task {
            if viewModel.products.isEmpty {
                await viewModel.load()
            }
        }
        .sheet(isPresented: $showingCreateProduct) {
            ProviderProductFormView(mode: .create(service: viewModel.service)) { saved in
                viewModel.upsert(saved)
            }
        }
        .alert("Productos", isPresented: Binding(
            get: { viewModel.errorMessage != nil && !viewModel.products.isEmpty },
            set: { newValue in
                if !newValue {
                    viewModel.errorMessage = nil
                }
            }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .confirmationDialog(
            "Eliminar producto",
            isPresented: Binding(
                get: { productPendingDeletion != nil },
                set: { newValue in
                    if !newValue {
                        productPendingDeletion = nil
                    }
                }
            ),
            titleVisibility: .visible
        ) {
            if let product = productPendingDeletion {
                Button("Eliminar \(product.resolvedName)", role: .destructive) {
                    Task { await viewModel.delete(product) }
                }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Esta accion no se puede deshacer.")
        }
    }
}

private struct ProviderServiceSummaryRow: View {
    let service: ProviderServiceItem

    var body: some View {
        HStack(spacing: 12) {
            FestumRemoteImage(urlString: service.imageURL, systemImage: "briefcase")
                .frame(width: 58, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 5) {
                Text(service.resolvedName)
                    .font(.headline)
                    .lineLimit(2)
                HStack(spacing: 8) {
                    FestumBadge(text: service.statusLabel)
                    Text(service.resolvedPriceLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(FestumColor.primary)
                }
            }
        }
        .padding(.vertical, 3)
    }
}

private struct ProviderProductRow: View {
    let product: ProviderProductItem
    let isDeleting: Bool

    var body: some View {
        HStack(spacing: 12) {
            FestumRemoteImage(urlString: product.imageURL, systemImage: "shippingbox")
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(product.resolvedName)
                        .font(.headline)
                        .lineLimit(2)
                    if isDeleting {
                        ProgressView()
                            .controlSize(.mini)
                    }
                }

                if !product.description.isEmpty {
                    Text(product.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                HStack(spacing: 8) {
                    FestumBadge(text: product.statusLabel)
                    Text(product.priceLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(FestumColor.primary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
