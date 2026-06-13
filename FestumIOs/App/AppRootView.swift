import SwiftUI

struct AppRootView: View {
    @EnvironmentObject private var sessionStore: AuthSessionStore
    @StateObject private var clientTabState: ClientTabStateStore

    private let dependencies: AppDependencies

    init(dependencies: AppDependencies = .live) {
        self.dependencies = dependencies
        _clientTabState = StateObject(
            wrappedValue: ClientTabStateStore(
                cartService: dependencies.clientCartService,
                ordersService: dependencies.clientOrdersService
            )
        )
    }

    var body: some View {
        Group {
            if let role = sessionStore.role, sessionStore.isAuthenticated {
                switch role {
                case .client:
                    ClientHomeView(dependencies: dependencies)
                        .environmentObject(clientTabState)
                case .provider:
                    ProviderHomeView()
                }
            } else if sessionStore.hasCompletedRegistration {
                LoginView(loginUseCase: dependencies.loginUseCase)
            } else {
                RegistrationTypeView(dependencies: dependencies)
            }
        }
        .tint(FestumColor.primary)
        .task {
            await sessionStore.restore()
        }
    }
}
