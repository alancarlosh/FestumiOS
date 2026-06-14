import SwiftUI

@MainActor
final class ProviderManualBookingFormViewModel: ObservableObject {
    @Published var customerName: String
    @Published var eventType: String
    @Published var guests: String
    @Published var contactPhone: String
    @Published var contactEmail: String
    @Published var eventLocation: String
    @Published var notes: String
    @Published var totalAmount: String
    @Published var paidAmount: String
    @Published var selectedDate: Date
    @Published var hasSpecificSchedule: Bool
    @Published var startTime: Date
    @Published var endTime: Date
    @Published var isSaving = false
    @Published var errorMessage: String?

    let productId: String
    let initialBooking: ProviderBookingSummary?
    private let service: ProviderBookingsService

    init(
        productId: String,
        initialDate: Date?,
        initialBooking: ProviderBookingSummary?,
        service: ProviderBookingsService = ProviderBookingsService()
    ) {
        self.productId = productId
        self.initialBooking = initialBooking
        self.service = service
        self.customerName = initialBooking?.customerName ?? ""
        self.eventType = initialBooking?.eventType ?? ""
        self.guests = initialBooking.map { $0.guests > 0 ? "\($0.guests)" : "" } ?? ""
        self.contactPhone = initialBooking?.customerPhone ?? ""
        self.contactEmail = initialBooking?.contactEmail ?? ""
        self.eventLocation = initialBooking?.eventLocation ?? ""
        self.notes = initialBooking?.notes ?? ""
        self.totalAmount = Self.amountText(initialBooking?.totalAmount)
        self.paidAmount = Self.amountText(initialBooking?.paidAmount)
        self.selectedDate = ProviderBookingMapper.dateOnly(initialBooking?.date ?? initialDate ?? Date())
        let parsedTimes = ProviderBookingMapper.parseTimeRange(initialBooking?.time ?? "")
        self.hasSpecificSchedule = parsedTimes.0 != nil && parsedTimes.1 != nil
        self.startTime = parsedTimes.0 ?? Date()
        self.endTime = parsedTimes.1 ?? Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date()
    }

    var isEditMode: Bool { initialBooking != nil }
    var title: String { isEditMode ? "Modificar reserva" : "Reserva manual" }
    var actionTitle: String { isEditMode ? "Guardar cambios" : "Confirmar reserva" }

    var pendingAmount: Double {
        max(parsedTotal - parsedPaid, 0)
    }

    var canSave: Bool {
        !customerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !eventType.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && parsedPaid <= parsedTotal
            && (!hasSpecificSchedule || endTime > startTime)
    }

    func save() async -> ProviderBookingSummary? {
        guard validate() else { return nil }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            if let initialBooking {
                return try await service.updateBooking(
                    bookingId: initialBooking.id,
                    payload: ProviderUpdateBookingPayload(
                        customerName: customerName.trimmingCharacters(in: .whitespacesAndNewlines),
                        eventDate: ProviderBookingMapper.apiDate(selectedDate),
                        hasSpecificSchedule: hasSpecificSchedule,
                        startTime: hasSpecificSchedule ? ProviderBookingMapper.apiTime(startTime) : nil,
                        endTime: hasSpecificSchedule ? ProviderBookingMapper.apiTime(endTime) : nil,
                        eventType: eventType.trimmingCharacters(in: .whitespacesAndNewlines),
                        guests: Int(guests.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
                        contactPhone: contactPhone.trimmingCharacters(in: .whitespacesAndNewlines),
                        contactEmail: contactEmail.trimmingCharacters(in: .whitespacesAndNewlines),
                        eventLocation: eventLocation.trimmingCharacters(in: .whitespacesAndNewlines),
                        paymentDetails: "",
                        totalAmount: parsedTotal,
                        paidAmount: parsedPaid,
                        notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                )
            }

            return try await service.createManualBooking(
                productId: productId,
                payload: ProviderManualBookingPayload(
                    customerName: customerName.trimmingCharacters(in: .whitespacesAndNewlines),
                    customerImageUrl: "",
                    eventDate: ProviderBookingMapper.apiDate(selectedDate),
                    hasSpecificSchedule: hasSpecificSchedule,
                    startTime: hasSpecificSchedule ? ProviderBookingMapper.apiTime(startTime) : nil,
                    endTime: hasSpecificSchedule ? ProviderBookingMapper.apiTime(endTime) : nil,
                    eventType: eventType.trimmingCharacters(in: .whitespacesAndNewlines),
                    guests: Int(guests.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
                    contactPhone: contactPhone.trimmingCharacters(in: .whitespacesAndNewlines),
                    contactEmail: contactEmail.trimmingCharacters(in: .whitespacesAndNewlines),
                    eventLocation: eventLocation.trimmingCharacters(in: .whitespacesAndNewlines),
                    paymentDetails: "",
                    totalAmount: parsedTotal,
                    paidAmount: parsedPaid,
                    notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            )
        } catch {
            errorMessage = APIErrorMessageMapper.message(from: error, fallback: isEditMode ? "No se pudo actualizar la reserva." : "No se pudo crear la reserva manual.")
            return nil
        }
    }

    private var parsedTotal: Double {
        Double(totalAmount.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
    }

    private var parsedPaid: Double {
        Double(paidAmount.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
    }

    private func validate() -> Bool {
        if customerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errorMessage = "Ingresa el nombre del cliente."
            return false
        }
        if eventType.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errorMessage = "Ingresa el tipo de evento."
            return false
        }
        if parsedPaid > parsedTotal {
            errorMessage = "El monto pagado no puede ser mayor al total."
            return false
        }
        if hasSpecificSchedule, endTime <= startTime {
            errorMessage = "La hora de fin debe ser mayor que la de inicio."
            return false
        }
        return true
    }

    private static func amountText(_ value: Double?) -> String {
        guard let value, value > 0 else { return "" }
        return value.rounded() == value ? String(format: "%.0f", value) : String(format: "%.2f", value)
    }
}

struct ProviderManualBookingFormView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: ProviderManualBookingFormViewModel
    let onSaved: (ProviderBookingSummary) -> Void

    init(
        productId: String,
        initialDate: Date?,
        initialBooking: ProviderBookingSummary? = nil,
        onSaved: @escaping (ProviderBookingSummary) -> Void
    ) {
        _viewModel = StateObject(wrappedValue: ProviderManualBookingFormViewModel(productId: productId, initialDate: initialDate, initialBooking: initialBooking))
        self.onSaved = onSaved
    }

    var body: some View {
        Form {
            Section("Datos principales") {
                TextField("Nombre del cliente", text: $viewModel.customerName)
                DatePicker("Fecha", selection: $viewModel.selectedDate, displayedComponents: .date)
                Toggle("Agregar horario especifico", isOn: $viewModel.hasSpecificSchedule)
                if viewModel.hasSpecificSchedule {
                    DatePicker("Hora de inicio", selection: $viewModel.startTime, displayedComponents: .hourAndMinute)
                    DatePicker("Hora de fin", selection: $viewModel.endTime, displayedComponents: .hourAndMinute)
                }
                TextField("Tipo de evento", text: $viewModel.eventType)
                TextField("Cantidad de personas", text: $viewModel.guests)
                    .keyboardType(.numberPad)
            }

            Section("Detalles opcionales") {
                TextField("Telefono / WhatsApp", text: $viewModel.contactPhone)
                    .keyboardType(.phonePad)
                TextField("Correo", text: $viewModel.contactEmail)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                TextField("Ubicacion", text: $viewModel.eventLocation, axis: .vertical)
                TextField("Notas / detalles extra", text: $viewModel.notes, axis: .vertical)
                    .lineLimit(3...5)
            }

            Section {
                TextField("Monto total", text: $viewModel.totalAmount)
                    .keyboardType(.decimalPad)
                TextField("Monto pagado", text: $viewModel.paidAmount)
                    .keyboardType(.decimalPad)
                HStack {
                    Text("Pendiente")
                    Spacer()
                    Text(ProviderBookingMapper.money(viewModel.pendingAmount))
                        .fontWeight(.semibold)
                        .foregroundStyle(FestumColor.primary)
                }
            } header: {
                Text("Pago")
            } footer: {
                Text("El saldo pendiente se calcula automaticamente con el total y el monto pagado.")
            }

            if let errorMessage = viewModel.errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cerrar") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    Task {
                        if let booking = await viewModel.save() {
                            onSaved(booking)
                        }
                    }
                } label: {
                    if viewModel.isSaving {
                        ProgressView()
                    } else {
                        Text(viewModel.actionTitle)
                    }
                }
                .disabled(viewModel.isSaving || !viewModel.canSave)
            }
        }
    }
}
