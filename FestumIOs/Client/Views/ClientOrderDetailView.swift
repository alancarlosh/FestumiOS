import SwiftUI

struct ClientOrderDetailView: View {
    @EnvironmentObject private var tabState: ClientTabStateStore
    @StateObject private var viewModel: ClientOrderDetailViewModel
    @State private var showingCancelConfirmation = false

    init(
        order: ClientOrderItem,
        loadOrderDetailUseCase: LoadOrderDetailUseCase = LoadOrderDetailUseCase(repository: ClientOrdersService()),
        cancelOrderUseCase: CancelOrderUseCase = CancelOrderUseCase(repository: ClientOrdersService())
    ) {
        _viewModel = StateObject(
            wrappedValue: ClientOrderDetailViewModel(
                order: order,
                loadOrderDetailUseCase: loadOrderDetailUseCase,
                cancelOrderUseCase: cancelOrderUseCase
            )
        )
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Text(viewModel.order.resolvedTitle)
                        .font(.title3.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)

                    HStack {
                        FestumBadge(text: viewModel.order.status.label)
                        Spacer()
                        Text(viewModel.totalLabel)
                            .font(.headline)
                            .foregroundStyle(FestumColor.primary)
                    }
                }
                .padding(.vertical, 4)
            }

            Section("Resumen") {
                FestumDetailRow(label: "Estado", value: viewModel.order.status.label)
                FestumDetailRow(label: "Total estimado", value: viewModel.totalLabel)
                if let subtotalLabel = viewModel.subtotalLabel {
                    FestumDetailRow(label: "Subtotal", value: subtotalLabel)
                }
                if let serviceFeeLabel = viewModel.serviceFeeLabel {
                    FestumDetailRow(label: "Cargo de servicio", value: serviceFeeLabel)
                }
                if let taxLabel = viewModel.taxLabel {
                    FestumDetailRow(label: "Impuestos", value: taxLabel)
                }
            }

            Section("Servicios incluidos") {
                if viewModel.order.items.isEmpty {
                    Text(viewModel.order.resolvedTitle)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(viewModel.order.items) { item in
                        OrderLineRow(item: item, fallbackName: viewModel.order.resolvedTitle)
                    }
                }
            }

            Section("Timeline") {
                OrderTimeline(status: viewModel.order.status)
            }

            if viewModel.canCancel {
                Section {
                    Button(role: .destructive) {
                        showingCancelConfirmation = true
                    } label: {
                        Label("Cancelar pedido", systemImage: "xmark.circle")
                    }
                    .disabled(viewModel.isMutating)
                }
            }
        }
        .navigationTitle(viewModel.order.id.isEmpty ? "Pedido" : "Pedido #\(viewModel.order.id)")
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if viewModel.isLoading && viewModel.order.items.isEmpty {
                ProgressView()
            }
        }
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
        }
        .confirmationDialog(
            "Cancelar pedido",
            isPresented: $showingCancelConfirmation,
            titleVisibility: .visible
        ) {
            Button("Si, cancelar", role: .destructive) {
                Task {
                    if await viewModel.cancel() {
                        tabState.markOrdersChanged()
                        await tabState.refreshOrdersCount()
                    }
                }
            }
            Button("No", role: .cancel) {}
        } message: {
            Text("Esta accion no se puede deshacer.")
        }
        .alert("Pedido", isPresented: Binding(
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

private struct OrderLineRow: View {
    let item: ClientOrderLineItem
    let fallbackName: String

    private var serviceName: String {
        let value = item.serviceName.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? fallbackName : value
    }

    private var selectedNames: [String] {
        item.selectedProducts
            .map { $0.name.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(serviceName)
                .font(.headline)
                .lineLimit(2)

            if let productName = item.productName, !productName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("Producto: \(productName)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if !selectedNames.isEmpty {
                Text("Seleccionados: \(selectedNames.joined(separator: ", "))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            } else if !item.selectedProductIds.isEmpty {
                Text("\(item.selectedProductIds.count) productos seleccionados")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if let cents = item.totalItemCents ?? item.unitPriceCents, cents > 0 {
                Text(FestumPriceFormatter.currency(cents: cents))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(FestumColor.primary)
            }
        }
        .padding(.vertical, 5)
    }
}

private struct OrderTimeline: View {
    let status: ClientOrderStatus

    private var steps: [(String, Bool)] {
        if status == .cancelled {
            return [("Solicitud recibida", true), ("Pedido cancelado", true)]
        }

        let labels = [
            "Solicitud recibida",
            "Confirmacion de disponibilidad",
            "Pago inicial",
            "Evento completado"
        ]

        return labels.enumerated().map { index, label in
            (label, index < status.timelineCompletedSteps)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(steps.enumerated()), id: \.offset) { _, step in
                HStack(spacing: 10) {
                    Image(systemName: step.1 ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(step.1 ? FestumColor.primary : Color.secondary.opacity(0.45))
                    Text(step.0)
                        .foregroundStyle(step.1 ? .primary : .secondary)
                    Spacer()
                }
            }
        }
        .padding(.vertical, 4)
    }
}
