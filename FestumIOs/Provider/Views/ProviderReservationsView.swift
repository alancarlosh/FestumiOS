import SwiftUI

struct ProviderReservationsView: View {
    @StateObject private var viewModel = ProviderReservationsViewModel()
    @State private var selectedTab = 0
    @State private var productPendingDeletion: ProviderProductReservationSummary?

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.requests.isEmpty && viewModel.products.isEmpty {
                ProgressView()
            } else if let errorMessage = viewModel.errorMessage, viewModel.requests.isEmpty && viewModel.products.isEmpty {
                ContentUnavailableView {
                    Label("Reservas", systemImage: "calendar.badge.exclamationmark")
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
                        Picker("Vista", selection: $selectedTab) {
                            Text("Solicitudes").tag(0)
                            Text("Reservas").tag(1)
                        }
                        .pickerStyle(.segmented)
                    }

                    if selectedTab == 0 {
                        requestsSection
                    } else {
                        upcomingSection
                        productsSection
                    }
                }
                .listStyle(.insetGrouped)
                .refreshable {
                    await viewModel.load()
                }
            }
        }
        .navigationTitle("Reservas")
        .task {
            if viewModel.requests.isEmpty && viewModel.products.isEmpty {
                await viewModel.load()
            }
        }
        .alert("Reservas", isPresented: Binding(
            get: { viewModel.errorMessage != nil && (!viewModel.requests.isEmpty || !viewModel.products.isEmpty) },
            set: { newValue in
                if !newValue { viewModel.errorMessage = nil }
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
                    if !newValue { productPendingDeletion = nil }
                }
            ),
            titleVisibility: .visible
        ) {
            if let product = productPendingDeletion {
                Button("Eliminar \(product.resolvedProductName)", role: .destructive) {
                    Task { await viewModel.delete(product) }
                }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Esta accion no se puede deshacer.")
        }
    }

    @ViewBuilder
    private var requestsSection: some View {
        Section("Solicitudes pendientes") {
            if viewModel.requests.isEmpty {
                ContentUnavailableView("Sin solicitudes", systemImage: "tray", description: Text("Cuando un cliente solicite una reserva aparecera aqui."))
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            } else {
                ForEach(viewModel.requests) { request in
                    ProviderOrderRequestRow(
                        request: request,
                        isBusy: viewModel.isDeciding(request),
                        onAccept: { Task { await viewModel.decide(request, accept: true) } },
                        onReject: { Task { await viewModel.decide(request, accept: false) } }
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var upcomingSection: some View {
        if !viewModel.upcomingBookings.isEmpty {
            Section("Proximas reservas") {
                ForEach(viewModel.upcomingBookings, id: \.booking.id) { entry in
                    NavigationLink {
                        ProviderBookingDetailView(booking: entry.booking) { _ in
                            Task { await viewModel.load() }
                        }
                    } label: {
                        ProviderUpcomingBookingRow(product: entry.product, booking: entry.booking)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var productsSection: some View {
        Section("Productos con reservas") {
            if viewModel.products.isEmpty {
                ContentUnavailableView("Sin reservas", systemImage: "calendar", description: Text("Todavia no tienes productos con reservaciones."))
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            } else {
                ForEach(viewModel.products) { product in
                    NavigationLink {
                        ProviderAvailabilityCalendarView(productId: product.id, productName: product.resolvedProductName)
                    } label: {
                        ProviderProductReservationRow(product: product, isDeleting: viewModel.isDeleting(product))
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
}

private struct ProviderOrderRequestRow: View {
    let request: ProviderOrderRequestItem
    let isBusy: Bool
    let onAccept: () -> Void
    let onReject: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(request.resolvedServiceName)
                        .font(.headline)
                        .lineLimit(2)
                    Text(request.resolvedProductName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(request.resolvedTotalLabel)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(FestumColor.primary)
            }

            HStack(spacing: 8) {
                Label(request.resolvedClientName, systemImage: "person")
                Label(request.eventDateLabel, systemImage: "calendar")
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            if !request.notes.isEmpty {
                Text(request.notes)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }

            HStack(spacing: 10) {
                Button(role: .destructive, action: onReject) {
                    Label("Rechazar", systemImage: "xmark")
                }
                .buttonStyle(.bordered)
                .disabled(isBusy)

                Button(action: onAccept) {
                    if isBusy {
                        ProgressView()
                    } else {
                        Label("Aceptar", systemImage: "checkmark")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isBusy)
            }
            .labelStyle(.titleAndIcon)
        }
        .padding(.vertical, 6)
    }
}

private struct ProviderUpcomingBookingRow: View {
    let product: ProviderProductReservationSummary
    let booking: ProviderBookingSummary

    var body: some View {
        HStack(spacing: 12) {
            FestumRemoteImage(urlString: booking.customerImageURL, systemImage: "person")
                .frame(width: 48, height: 48)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(booking.resolvedCustomerName)
                    .font(.headline)
                    .lineLimit(1)
                Text(product.resolvedProductName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                HStack(spacing: 8) {
                    Text(booking.dateLabel)
                    if !booking.time.isEmpty {
                        Text(booking.time)
                    }
                }
                .font(.caption)
                .foregroundStyle(FestumColor.primary)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct ProviderProductReservationRow: View {
    let product: ProviderProductReservationSummary
    let isDeleting: Bool

    var body: some View {
        HStack(spacing: 12) {
            FestumRemoteImage(urlString: product.imageURL, systemImage: "shippingbox")
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(product.resolvedProductName)
                        .font(.headline)
                        .lineLimit(2)
                    if isDeleting {
                        ProgressView()
                            .controlSize(.mini)
                    }
                }
                Text(product.resolvedServiceName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                HStack(spacing: 8) {
                    FestumBadge(text: "\(product.reservationsCount) reservas")
                    if let booking = product.nextBooking {
                        Text("Proxima: \(booking.dateLabel)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}
