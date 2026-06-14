import SwiftUI
import UIKit

@MainActor
final class ProviderBookingDetailViewModel: ObservableObject {
    @Published var booking: ProviderBookingSummary
    @Published var isLoading = false
    @Published var isSaving = false
    @Published var errorMessage: String?

    private let service: ProviderBookingsService

    init(booking: ProviderBookingSummary, service: ProviderBookingsService = ProviderBookingsService()) {
        self.booking = booking
        self.service = service
    }

    func load() async {
        guard !booking.id.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            booking = try await service.bookingDetail(bookingId: booking.id)
        } catch {
            errorMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudo cargar el detalle de la reserva.")
        }
    }

    func cancelBooking() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            booking = try await service.updateBookingStatus(bookingId: booking.id, status: "cancelled")
        } catch {
            errorMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudo cancelar la reserva.")
        }
    }
}

struct ProviderBookingDetailView: View {
    @StateObject private var viewModel: ProviderBookingDetailViewModel
    @State private var showsEditForm = false
    @State private var confirmsCancel = false
    let onChanged: ((ProviderBookingSummary) -> Void)?

    init(booking: ProviderBookingSummary, onChanged: ((ProviderBookingSummary) -> Void)? = nil) {
        _viewModel = StateObject(wrappedValue: ProviderBookingDetailViewModel(booking: booking))
        self.onChanged = onChanged
    }

    var body: some View {
        List {
            if viewModel.isLoading {
                ProgressView()
            }

            Section {
                HStack(spacing: 14) {
                    FestumRemoteImage(urlString: viewModel.booking.customerImageURL, systemImage: "person")
                        .frame(width: 58, height: 58)
                        .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 6) {
                        Text(viewModel.booking.resolvedCustomerName)
                            .font(.title3.weight(.semibold))
                            .lineLimit(2)
                        FestumBadge(text: viewModel.booking.statusLabel.isEmpty ? "Reserva" : viewModel.booking.statusLabel)
                    }
                }
                .padding(.vertical, 6)
            }

            Section("Informacion del evento") {
                bookingRow("Fecha", value: viewModel.booking.dateLabel, icon: "calendar")
                bookingRow("Hora", value: viewModel.booking.time.isEmpty ? "Sin horario especifico" : viewModel.booking.time, icon: "clock")
                bookingRow("Evento", value: valueOrDash(viewModel.booking.eventType), icon: "sparkles")
                bookingRow("Invitados", value: viewModel.booking.guests > 0 ? "\(viewModel.booking.guests) personas" : "-", icon: "person.2")
                if !viewModel.booking.eventLocation.isEmpty {
                    bookingRow("Ubicacion", value: viewModel.booking.eventLocation, icon: "mappin.and.ellipse")
                }
            }

            Section("Pago") {
                bookingRow("Total", value: ProviderBookingMapper.money(viewModel.booking.totalAmount), icon: "creditcard")
                bookingRow("Pagado", value: ProviderBookingMapper.money(viewModel.booking.paidAmount), icon: "checkmark.circle")
                bookingRow("Pendiente", value: ProviderBookingMapper.money(max(viewModel.booking.pendingAmount, 0)), icon: "hourglass")
            }

            if !viewModel.booking.customerPhone.isEmpty || !viewModel.booking.contactEmail.isEmpty {
                Section("Contacto") {
                    if !viewModel.booking.customerPhone.isEmpty {
                        Button {
                            openPhone(viewModel.booking.customerPhone)
                        } label: {
                            Label(viewModel.booking.customerPhone, systemImage: "phone")
                        }
                    }
                    if !viewModel.booking.contactEmail.isEmpty {
                        Label(viewModel.booking.contactEmail, systemImage: "envelope")
                    }
                }
            }

            if !viewModel.booking.notes.isEmpty {
                Section("Notas") {
                    Text(viewModel.booking.notes)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                Button {
                    showsEditForm = true
                } label: {
                    Label("Modificar reserva", systemImage: "pencil")
                }

                Button(role: .destructive) {
                    confirmsCancel = true
                } label: {
                    if viewModel.isSaving {
                        ProgressView()
                    } else {
                        Label("Cancelar reserva", systemImage: "xmark.circle")
                    }
                }
                .disabled(viewModel.isSaving)
            }
        }
        .navigationTitle("Detalle")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await viewModel.load() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(viewModel.isLoading)
            }
        }
        .task { await viewModel.load() }
        .sheet(isPresented: $showsEditForm) {
            NavigationStack {
                ProviderManualBookingFormView(productId: viewModel.booking.productId, initialDate: viewModel.booking.date, initialBooking: viewModel.booking) { updated in
                    viewModel.booking = updated
                    onChanged?(updated)
                    showsEditForm = false
                }
            }
        }
        .confirmationDialog("Cancelar reserva", isPresented: $confirmsCancel, titleVisibility: .visible) {
            Button("Cancelar reserva", role: .destructive) {
                Task {
                    await viewModel.cancelBooking()
                    onChanged?(viewModel.booking)
                }
            }
            Button("Volver", role: .cancel) {}
        } message: {
            Text("La reserva quedara marcada como cancelada.")
        }
        .alert("Reserva", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private func bookingRow(_ title: String, value: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 22)
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
        }
    }

    private func valueOrDash(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "-" : trimmed
    }

    private func openPhone(_ phone: String) {
        let digits = phone.filter { $0.isNumber || $0 == "+" }
        guard let url = URL(string: "tel://\(digits)") else { return }
        UIApplication.shared.open(url)
    }
}
