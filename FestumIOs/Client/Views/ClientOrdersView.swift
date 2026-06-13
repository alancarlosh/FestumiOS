import SwiftUI

struct ClientOrdersView: View {
    @EnvironmentObject private var tabState: ClientTabStateStore
    @StateObject private var viewModel: ClientOrdersViewModel
    @State private var showingHistory = false

    private let dependencies: AppDependencies

    init(dependencies: AppDependencies = .live) {
        self.dependencies = dependencies
        _viewModel = StateObject(
            wrappedValue: ClientOrdersViewModel(loadOrdersUseCase: dependencies.loadOrdersUseCase)
        )
    }

    private var visibleOrders: [ClientOrderItem] {
        viewModel.orders.filter { order in
            if showingHistory {
                return order.status == .cancelled || order.status == .completed
            }
            return order.status != .cancelled && order.status != .completed
        }
    }

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.orders.isEmpty {
                FestumScreenStateView(kind: .loading("Cargando pedidos"))
            } else if viewModel.orders.isEmpty {
                let isError = viewModel.errorMessage != nil
                FestumScreenStateView(
                    kind: isError
                    ? .error(
                        title: "No pudimos cargar tus pedidos",
                        message: viewModel.errorMessage ?? "",
                        systemImage: "wifi.exclamationmark"
                    )
                    : .empty(
                        title: "Pedidos",
                        message: "Cuando confirmes un carrito, tus pedidos apareceran aqui.",
                        systemImage: "list.bullet.rectangle"
                    ),
                    actionTitle: "Actualizar"
                ) {
                    Task {
                        await viewModel.load()
                        tabState.setOrdersCount(viewModel.orders.count)
                    }
                }
            } else {
                List {
                    Section {
                        Picker("Vista", selection: $showingHistory) {
                            Text("Activos").tag(false)
                            Text("Historial").tag(true)
                        }
                        .pickerStyle(.segmented)
                    }
                    .listRowBackground(Color.clear)

                    if visibleOrders.isEmpty {
                        Section {
                            ContentUnavailableView(
                                showingHistory ? "Sin historial" : "Sin pedidos activos",
                                systemImage: showingHistory ? "clock" : "checkmark.seal",
                                description: Text(showingHistory ? "Los pedidos completados o cancelados apareceran aqui." : "Tus pedidos en curso apareceran aqui.")
                            )
                            .listRowInsets(EdgeInsets())
                        }
                    } else {
                        Section {
                            ForEach(visibleOrders) { order in
                                NavigationLink {
                                    ClientOrderDetailView(
                                        order: order,
                                        loadOrderDetailUseCase: dependencies.loadOrderDetailUseCase,
                                        cancelOrderUseCase: dependencies.cancelOrderUseCase
                                    )
                                } label: {
                                    OrderRow(order: order)
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .refreshable {
                    await viewModel.load()
                    tabState.setOrdersCount(viewModel.orders.count)
                }
            }
        }
        .navigationTitle("Pedidos")
        .toolbar {
            Button {
                Task {
                    await viewModel.load()
                    tabState.setOrdersCount(viewModel.orders.count)
                }
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .disabled(viewModel.isLoading)
        }
        .task {
            await viewModel.load()
            tabState.setOrdersCount(viewModel.orders.count)
        }
        .onChange(of: tabState.ordersRevision) { _, _ in
            Task {
                await viewModel.load()
                tabState.setOrdersCount(viewModel.orders.count)
            }
        }
    }
}

#if DEBUG
#Preview("Orders") {
    NavigationStack {
        ClientOrdersView(dependencies: .preview)
    }
}
#endif

private struct OrderRow: View {
    let order: ClientOrderItem

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Text(order.resolvedTitle)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                Spacer(minLength: 12)
                Text(order.resolvedTotalLabel)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(FestumColor.primary)
                    .lineLimit(1)
            }

            HStack(spacing: 8) {
                FestumBadge(text: order.status.label)

                if !order.items.isEmpty {
                    Label("\(order.items.count) servicios", systemImage: "square.stack.3d.up")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .labelStyle(.titleAndIcon)
                }
            }

            ForEach(order.items.prefix(2)) { item in
                Text(item.serviceName.isEmpty ? "Servicio" : item.serviceName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 8)
    }
}
