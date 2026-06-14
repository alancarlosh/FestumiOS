import SwiftUI

@MainActor
final class ProviderAvailabilityCalendarViewModel: ObservableObject {
    @Published var focusedMonth: Date
    @Published var days: [Date: ProviderAvailabilityDay] = [:]
    @Published var isLoading = false
    @Published var errorMessage: String?

    let productId: String
    let productName: String
    private let service: ProviderBookingsService

    init(productId: String, productName: String, service: ProviderBookingsService = ProviderBookingsService()) {
        self.productId = productId
        self.productName = productName
        self.service = service
        self.focusedMonth = ProviderBookingMapper.dateOnly(Date())
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        let components = Calendar.current.dateComponents([.year, .month], from: focusedMonth)
        do {
            let response = try await service.availability(productId: productId, year: components.year ?? 0, month: components.month ?? 0)
            days = Dictionary(uniqueKeysWithValues: response.days.map { (ProviderBookingMapper.dateOnly($0.date), $0) })
            if response.year > 0, response.month > 0 {
                focusedMonth = Calendar.current.date(from: DateComponents(year: response.year, month: response.month, day: 1)) ?? focusedMonth
            }
        } catch {
            errorMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudo cargar la disponibilidad.")
        }
    }

    func moveMonth(_ offset: Int) {
        focusedMonth = Calendar.current.date(byAdding: .month, value: offset, to: focusedMonth) ?? focusedMonth
        Task { await load() }
    }

    func status(for date: Date) -> ProviderAvailabilityStatus {
        days[ProviderBookingMapper.dateOnly(date)]?.status ?? .available
    }

    func booking(for date: Date) -> ProviderBookingSummary? {
        days[ProviderBookingMapper.dateOnly(date)]?.booking
    }

    func toggleBlock(date: Date) async {
        let clean = ProviderBookingMapper.dateOnly(date)
        guard status(for: clean) != .reserved else { return }
        do {
            if status(for: clean) == .blocked {
                try await service.unblock(productId: productId, date: clean)
                days.removeValue(forKey: clean)
            } else {
                try await service.block(productId: productId, date: clean)
                days[clean] = ProviderAvailabilityDay(date: clean, status: .blocked, booking: nil)
            }
        } catch {
            errorMessage = APIErrorMessageMapper.message(from: error, fallback: "No se pudo actualizar la fecha.")
        }
    }
}

private struct ProviderManualBookingDraft: Identifiable {
    let date: Date
    var id: Date { date }
}

private struct ProviderSelectedCalendarDay: Identifiable {
    let date: Date
    var id: Date { date }
}

struct ProviderAvailabilityCalendarView: View {
    @StateObject private var viewModel: ProviderAvailabilityCalendarViewModel
    @State private var selectedDay: ProviderSelectedCalendarDay?
    @State private var manualDraft: ProviderManualBookingDraft?

    init(productId: String, productName: String) {
        _viewModel = StateObject(wrappedValue: ProviderAvailabilityCalendarViewModel(productId: productId, productName: productName))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                monthSummary
                weekdayHeader
                calendarGrid
                legend
            }
            .padding()
        }
        .navigationTitle(viewModel.productName)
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
        .overlay {
            if viewModel.isLoading && viewModel.days.isEmpty {
                ProgressView()
            }
        }
        .task {
            if viewModel.days.isEmpty {
                await viewModel.load()
            }
        }
        .refreshable {
            await viewModel.load()
        }
        .sheet(item: $selectedDay) { selected in
            NavigationStack {
                ProviderCalendarDaySheet(
                    date: selected.date,
                    status: viewModel.status(for: selected.date),
                    booking: viewModel.booking(for: selected.date),
                    onCreateManual: {
                        selectedDay = nil
                        manualDraft = ProviderManualBookingDraft(date: selected.date)
                    },
                    onToggleBlock: {
                        Task {
                            await viewModel.toggleBlock(date: selected.date)
                            selectedDay = nil
                        }
                    },
                    onChanged: {
                        Task { await viewModel.load() }
                    }
                )
            }
            .presentationDetents([.medium, .large])
        }
        .sheet(item: $manualDraft) { draft in
            NavigationStack {
                ProviderManualBookingFormView(productId: viewModel.productId, initialDate: draft.date) { _ in
                    manualDraft = nil
                    Task { await viewModel.load() }
                }
            }
        }
        .alert("Disponibilidad", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var header: some View {
        HStack {
            Button {
                viewModel.moveMonth(-1)
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(.bordered)

            Spacer()

            Text(monthTitle)
                .font(.headline)

            Spacer()

            Button {
                viewModel.moveMonth(1)
            } label: {
                Image(systemName: "chevron.right")
            }
            .buttonStyle(.bordered)
        }
    }

    private var monthSummary: some View {
        HStack(spacing: 10) {
            summaryPill(title: "Reservadas", value: count(.reserved), color: .red)
            summaryPill(title: "Bloqueadas", value: count(.blocked), color: .black)
            summaryPill(title: "Disponibles", value: availableCount, color: .green)
        }
    }

    private var weekdayHeader: some View {
        let days = ["L", "M", "M", "J", "V", "S", "D"]
        return Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            GridRow {
                ForEach(days, id: \.self) { day in
                    Text(day)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private var calendarGrid: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            ForEach(calendarRows.indices, id: \.self) { rowIndex in
                GridRow {
                    ForEach(calendarRows[rowIndex].indices, id: \.self) { columnIndex in
                        if let date = calendarRows[rowIndex][columnIndex] {
                            dayCell(date)
                        } else {
                            Color.clear
                                .frame(height: 56)
                        }
                    }
                }
            }
        }
    }

    private var legend: some View {
        HStack(spacing: 16) {
            legendItem(.green, "Disponible")
            legendItem(.red, "Reservado")
            legendItem(.black, "Bloqueado")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity)
    }

    private func dayCell(_ date: Date) -> some View {
        let status = viewModel.status(for: date)
        let isToday = Calendar.current.isDateInToday(date)
        return Button {
            selectedDay = ProviderSelectedCalendarDay(date: date)
        } label: {
            VStack(spacing: 6) {
                Text("\(Calendar.current.component(.day, from: date))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Circle()
                    .fill(color(for: status))
                    .frame(width: 8, height: 8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(color(for: status).opacity(status == .available ? 0.06 : 0.12), in: RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isToday ? FestumColor.primary : .black.opacity(0.08), lineWidth: isToday ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(ProviderBookingMapper.displayDate(date)), \(statusLabel(status))")
    }

    private func summaryPill(title: String, value: Int, color: Color) -> some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.headline)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }

    private func legendItem(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
        }
    }

    private func color(for status: ProviderAvailabilityStatus) -> Color {
        switch status {
        case .available:
            return .green
        case .reserved:
            return .red
        case .blocked:
            return .black
        }
    }

    private func statusLabel(_ status: ProviderAvailabilityStatus) -> String {
        switch status {
        case .available:
            return "Disponible"
        case .reserved:
            return "Reservado"
        case .blocked:
            return "Bloqueado"
        }
    }

    private func count(_ status: ProviderAvailabilityStatus) -> Int {
        daysInFocusedMonth.filter { viewModel.status(for: $0) == status }.count
    }

    private var availableCount: Int {
        daysInFocusedMonth.count - count(.reserved) - count(.blocked)
    }

    private var monthTitle: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "LLLL yyyy"
        return formatter.string(from: viewModel.focusedMonth).capitalized
    }

    private var daysInFocusedMonth: [Date] {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: viewModel.focusedMonth)
        guard
            let first = calendar.date(from: DateComponents(year: components.year, month: components.month, day: 1)),
            let range = calendar.range(of: .day, in: .month, for: first)
        else { return [] }
        return range.compactMap { calendar.date(from: DateComponents(year: components.year, month: components.month, day: $0)) }
    }

    private var calendarRows: [[Date?]] {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: viewModel.focusedMonth)
        guard
            let first = calendar.date(from: DateComponents(year: components.year, month: components.month, day: 1)),
            let range = calendar.range(of: .day, in: .month, for: first)
        else { return [] }

        let leading = (calendar.component(.weekday, from: first) + 5) % 7
        var items: [Date?] = Array(repeating: nil, count: leading)
        items.append(contentsOf: range.compactMap { calendar.date(from: DateComponents(year: components.year, month: components.month, day: $0)) })
        while items.count % 7 != 0 {
            items.append(nil)
        }
        return stride(from: 0, to: items.count, by: 7).map { Array(items[$0..<min($0 + 7, items.count)]) }
    }
}

private struct ProviderCalendarDaySheet: View {
    @Environment(\.dismiss) private var dismiss
    let date: Date
    let status: ProviderAvailabilityStatus
    let booking: ProviderBookingSummary?
    let onCreateManual: () -> Void
    let onToggleBlock: () -> Void
    let onChanged: () -> Void

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Text(ProviderBookingMapper.displayDate(date))
                        .font(.title3.weight(.semibold))
                    FestumBadge(text: statusTitle)
                    Text(statusDescription)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }

            if let booking {
                Section("Reserva") {
                    HStack(spacing: 12) {
                        FestumRemoteImage(urlString: booking.customerImageURL, systemImage: "person")
                            .frame(width: 48, height: 48)
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 4) {
                            Text(booking.resolvedCustomerName)
                                .font(.headline)
                            Text(booking.eventType.isEmpty ? "Evento por confirmar" : booking.eventType)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if !booking.time.isEmpty {
                                Text(booking.time)
                                    .font(.caption)
                                    .foregroundStyle(FestumColor.primary)
                            }
                        }
                    }

                    NavigationLink {
                        ProviderBookingDetailView(booking: booking) { _ in
                            onChanged()
                        }
                    } label: {
                        Label("Ver detalle", systemImage: "doc.text.magnifyingglass")
                    }
                }
            } else {
                Section("Acciones") {
                    Button {
                        dismiss()
                        onCreateManual()
                    } label: {
                        Label("Crear reserva manual", systemImage: "calendar.badge.plus")
                    }

                    Button(role: status == .blocked ? .none : .destructive) {
                        dismiss()
                        onToggleBlock()
                    } label: {
                        Label(status == .blocked ? "Desbloquear fecha" : "Bloquear fecha", systemImage: status == .blocked ? "lock.open" : "lock")
                    }
                }
            }
        }
        .navigationTitle("Dia")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cerrar") { dismiss() }
            }
        }
    }

    private var statusTitle: String {
        switch status {
        case .available:
            return "Disponible"
        case .reserved:
            return "Reservado"
        case .blocked:
            return "Bloqueado"
        }
    }

    private var statusDescription: String {
        switch status {
        case .available:
            return "Puedes crear una reserva manual o bloquear esta fecha."
        case .reserved:
            return "Esta fecha ya tiene una reserva asociada."
        case .blocked:
            return "Esta fecha no aparece disponible para nuevas reservas."
        }
    }
}
