import SwiftUI

struct ProviderHomeView: View {
    @EnvironmentObject private var sessionStore: AuthSessionStore

    var body: some View {
        TabView {
            NavigationStack {
                ContentUnavailableView("Panel proveedor", systemImage: "chart.bar", description: Text("Aqui migraremos dashboard, notificaciones y reservas."))
                    .toolbar {
                        Button("Salir") {
                            sessionStore.signOut()
                        }
                    }
            }
            .tabItem {
                Label("Inicio", systemImage: "house")
            }

            NavigationStack {
                ContentUnavailableView("Servicios", systemImage: "briefcase", description: Text("Pendiente de migrar desde Flutter."))
            }
            .tabItem {
                Label("Servicios", systemImage: "briefcase")
            }

            NavigationStack {
                ContentUnavailableView("Reservas", systemImage: "calendar", description: Text("Pendiente de migrar desde Flutter."))
            }
            .tabItem {
                Label("Reservas", systemImage: "calendar")
            }
        }
    }
}
