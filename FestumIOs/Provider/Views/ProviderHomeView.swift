import SwiftUI

struct ProviderHomeView: View {
    @EnvironmentObject private var sessionStore: AuthSessionStore
    @StateObject private var viewModel = ProviderHomeViewModel()

    var body: some View {
        TabView {
            NavigationStack {
                ProviderDashboardView(viewModel: viewModel)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Salir") {
                                sessionStore.signOut()
                            }
                        }
                    }
            }
            .tabItem {
                Label("Inicio", systemImage: "house")
            }
            .badge(viewModel.unreadCount > 0 ? "\(viewModel.unreadCount)" : nil)

            NavigationStack {
                ProviderServicesView()
            }
            .tabItem {
                Label("Servicios", systemImage: "briefcase")
            }

            NavigationStack {
                ProviderReservationsView()
            }
            .tabItem {
                Label("Reservas", systemImage: "calendar")
            }
        }
        .task {
            await viewModel.load()
        }
    }
}

private struct ProviderDashboardView: View {
    @ObservedObject var viewModel: ProviderHomeViewModel
    @State private var showingNotifications = false

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.home == nil {
                ProgressView()
            } else if let errorMessage = viewModel.errorMessage, viewModel.home == nil {
                ContentUnavailableView {
                    Label("Panel proveedor", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button("Reintentar") {
                        Task { await viewModel.load() }
                    }
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        header
                        quickStats
                        featuredServices
                    }
                    .padding(20)
                }
                .refreshable {
                    await viewModel.load()
                }
            }
        }
        .navigationTitle("Inicio")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    showingNotifications = true
                } label: {
                    Image(systemName: viewModel.unreadCount > 0 ? "bell.badge" : "bell")
                }
                .disabled(viewModel.home == nil && viewModel.notifications.isEmpty)
            }
        }
        .sheet(isPresented: $showingNotifications) {
            ProviderNotificationsSheet(viewModel: viewModel)
        }
        .alert("Proveedor", isPresented: Binding(
            get: { viewModel.errorMessage != nil && viewModel.home != nil },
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
    }

    private var header: some View {
        HStack(spacing: 14) {
            ProviderAvatar(urlString: viewModel.home?.avatarURL ?? "")

            VStack(alignment: .leading, spacing: 4) {
                Text("Hola, \(viewModel.home?.headerName ?? "Proveedor")")
                    .font(.title2.weight(.bold))
                    .lineLimit(2)

                Text(viewModel.home?.subtitle ?? "Administra tu negocio")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer()
        }
    }

    private var quickStats: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Estadisticas rapidas")
                .font(.headline)

            HStack(spacing: 12) {
                ProviderStatCard(
                    title: "Reservas",
                    value: "\(viewModel.home?.quickStats.reservationsThisMonth ?? 0)",
                    subtitle: "este mes",
                    systemImage: "calendar"
                )

                ProviderStatCard(
                    title: "Servicios activos",
                    value: "\(viewModel.home?.quickStats.activeServices ?? 0)",
                    subtitle: "activos",
                    systemImage: "briefcase"
                )
            }
        }
    }

    private var featuredServices: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Mis servicios destacados")
                .font(.headline)

            let services = viewModel.home?.featuredServices ?? []
            if services.isEmpty {
                ContentUnavailableView("Sin servicios destacados", systemImage: "briefcase", description: Text("Cuando publiques servicios apareceran aqui."))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(services) { service in
                        ProviderFeaturedServiceRow(service: service)
                    }
                }
            }
        }
    }
}

private struct ProviderAvatar: View {
    let urlString: String

    var body: some View {
        FestumRemoteImage(urlString: urlString, systemImage: "person")
            .frame(width: 54, height: 54)
            .clipShape(Circle())
            .overlay {
                Circle().stroke(Color.secondary.opacity(0.18))
            }
    }
}

private struct ProviderStatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(FestumColor.primary)
                .frame(width: 30, height: 30)
                .background(FestumColor.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 7))

            Text(value)
                .font(.title2.weight(.bold))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.secondary.opacity(0.14))
        }
    }
}

private struct ProviderFeaturedServiceRow: View {
    let service: ProviderFeaturedService

    var body: some View {
        HStack(spacing: 12) {
            FestumRemoteImage(urlString: service.imageURL, systemImage: "photo")
                .frame(width: 72, height: 72)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 5) {
                Text(service.resolvedTitle)
                    .font(.headline)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    FestumBadge(text: service.statusLabel)
                    if !service.category.isEmpty {
                        Text(service.category)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                HStack(spacing: 8) {
                    Text(service.resolvedPriceLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(FestumColor.primary)
                        .lineLimit(1)

                    if service.reservations > 0 {
                        Text("\(service.reservations) reservas")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()
        }
        .padding(12)
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.secondary.opacity(0.14))
        }
    }
}

private struct ProviderNotificationsSheet: View {
    @ObservedObject var viewModel: ProviderHomeViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.notifications.isEmpty {
                    ContentUnavailableView("Sin notificaciones", systemImage: "bell", description: Text("Cuando haya actividad en tu negocio aparecera aqui."))
                } else {
                    List {
                        Section {
                            ForEach(viewModel.notifications) { item in
                                Button {
                                    Task { await viewModel.markAsRead(item) }
                                } label: {
                                    ProviderNotificationRow(item: item)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Notificaciones")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
                ToolbarItemGroup(placement: .primaryAction) {
                    if !viewModel.notifications.isEmpty {
                        Button("Leidas") {
                            Task { await viewModel.markAllAsRead() }
                        }
                        Button(role: .destructive) {
                            Task { await viewModel.clearNotifications() }
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
            }
        }
    }
}

private struct ProviderNotificationRow: View {
    let item: ProviderNotification

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(item.isUnread ? FestumColor.primary : Color.secondary.opacity(0.28))
                .frame(width: 9, height: 9)
                .padding(.top, 6)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(item.resolvedTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    Spacer()
                    Text(item.timeLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if !item.subtitle.isEmpty {
                    Text(item.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }
        }
        .padding(.vertical, 5)
    }
}
