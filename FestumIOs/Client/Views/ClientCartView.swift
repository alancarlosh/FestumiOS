import SwiftUI

struct ClientCartView: View {
    @EnvironmentObject private var tabState: ClientTabStateStore
    @StateObject private var viewModel: ClientCartViewModel
    @State private var showingCheckout = false
    @State private var createdOrder: ClientOrderItem?

    init(dependencies: AppDependencies = .live) {
        _viewModel = StateObject(
            wrappedValue: ClientCartViewModel(
                loadCartItemsUseCase: dependencies.loadCartItemsUseCase,
                removeCartItemUseCase: dependencies.removeCartItemUseCase,
                submitCheckoutUseCase: dependencies.submitCheckoutUseCase
            )
        )
    }

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.items.isEmpty {
                FestumScreenStateView(kind: .loading("Cargando carrito"))
            } else if viewModel.items.isEmpty {
                let isError = viewModel.errorMessage != nil
                FestumScreenStateView(
                    kind: isError
                    ? .error(
                        title: "No pudimos cargar tu carrito",
                        message: viewModel.errorMessage ?? "",
                        systemImage: "wifi.exclamationmark"
                    )
                    : .empty(
                        title: "Tu carrito esta vacio",
                        message: "Agrega servicios para preparar tu evento.",
                        systemImage: "cart"
                    ),
                    actionTitle: "Actualizar"
                ) {
                    Task { await viewModel.load() }
                }
            } else {
                List {
                    Section {
                        ForEach(viewModel.items) { item in
                            CartItemRow(item: item) {
                                Task {
                                    await viewModel.remove(item)
                                    tabState.setCartCount(viewModel.items.count)
                                    tabState.markCartChanged()
                                }
                            }
                            .disabled(viewModel.isMutating)
                        }
                    }

                    Section {
                        HStack {
                            Text("Subtotal")
                            Spacer()
                            Text(viewModel.subtotalLabel)
                                .fontWeight(.semibold)
                        }

                        Button {
                            showingCheckout = true
                        } label: {
                            Label("Continuar con pedido", systemImage: "checkmark.circle.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(viewModel.isMutating)
                    }
                }
                .listStyle(.insetGrouped)
                .refreshable {
                    await viewModel.load()
                    tabState.setCartCount(viewModel.items.count)
                }
            }
        }
        .navigationTitle("Carrito")
        .toolbar {
            Button {
                Task { await viewModel.load() }
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .disabled(viewModel.isLoading)
        }
        .task {
            await viewModel.load()
            tabState.setCartCount(viewModel.items.count)
        }
        .onChange(of: tabState.cartRevision) { _, _ in
            Task {
                await viewModel.load()
                tabState.setCartCount(viewModel.items.count)
            }
        }
        .sheet(isPresented: $showingCheckout) {
            CheckoutSheet(viewModel: viewModel) {
                showingCheckout = false
                createdOrder = viewModel.consumeCreatedOrder()
                tabState.setCartCount(viewModel.items.count)
                tabState.markCartChanged()
                tabState.markOrdersChanged()
                Task { await tabState.refreshOrdersCount() }
            }
        }
        .alert("Pedido enviado", isPresented: Binding(
            get: { createdOrder != nil },
            set: { newValue in
                if !newValue {
                    createdOrder = nil
                }
            }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(createdOrder?.resolvedTitle ?? "Tu pedido fue enviado.")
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
}

#if DEBUG
#Preview("Cart") {
    NavigationStack {
        ClientCartView(dependencies: .preview)
    }
    .environmentObject(
        ClientTabStateStore(
            cartService: AppDependencies.preview.clientCartService,
            ordersService: AppDependencies.preview.clientOrdersService
        )
    )
}
#endif

private struct CheckoutSheet: View {
    @ObservedObject var viewModel: ClientCartViewModel
    let onComplete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var eventDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker(
                        "Fecha del evento",
                        selection: $eventDate,
                        in: Date()...,
                        displayedComponents: .date
                    )
                    TextField("Notas para el proveedor", text: $notes, axis: .vertical)
                        .lineLimit(3...5)
                }

                Section {
                    HStack {
                        Text("Servicios")
                        Spacer()
                        Text("\(viewModel.items.count)")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Subtotal")
                        Spacer()
                        Text(viewModel.subtotalLabel)
                            .fontWeight(.semibold)
                    }
                }

                Section {
                    Button {
                        Task {
                            if await viewModel.checkout(eventDate: eventDate, notes: notes) {
                                dismiss()
                                onComplete()
                            }
                        }
                    } label: {
                        HStack {
                            if viewModel.isMutating {
                                ProgressView()
                            }
                            Text("Enviar pedido")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .disabled(viewModel.isMutating || viewModel.items.isEmpty)
                }
            }
            .navigationTitle("Confirmar pedido")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct CartItemRow: View {
    let item: ClientCartItem
    let onRemove: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "sparkles.rectangle.stack")
                .font(.title2)
                .foregroundStyle(FestumColor.primary)
                .frame(width: 42, height: 42)
                .background(FestumColor.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 5) {
                Text(item.resolvedServiceName)
                    .font(.headline)
                    .lineLimit(2)

                if let productName = item.resolvedProductName {
                    Text(productName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                if !item.selectedProductIds.isEmpty {
                    Text("\(item.selectedProductIds.count) productos seleccionados")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Text(item.priceLabel)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(FestumColor.primary)
            }

            Spacer()

            Button(role: .destructive, action: onRemove) {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 6)
    }
}
