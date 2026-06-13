import SwiftUI

struct RegistrationTypeView: View {
    private let dependencies: AppDependencies

    init(dependencies: AppDependencies = .live) {
        self.dependencies = dependencies
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Festum")
                        .font(.largeTitle.weight(.bold))
                    Text("Servicios para eventos, reservas y gestion en un solo lugar.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 14) {
                    NavigationLink {
                        RegistrationView(
                            role: .client,
                            registerAccountUseCase: dependencies.registerAccountUseCase
                        )
                    } label: {
                        RoleOptionRow(title: "Busco servicios", subtitle: "Explora proveedores y arma tu evento.")
                    }

                    NavigationLink {
                        RegistrationView(
                            role: .provider,
                            registerAccountUseCase: dependencies.registerAccountUseCase
                        )
                    } label: {
                        RoleOptionRow(title: "Ofrezco servicios", subtitle: "Administra servicios, productos y reservas.")
                    }
                }

                NavigationLink("Ya tengo cuenta") {
                    LoginView(loginUseCase: dependencies.loginUseCase)
                }
                .buttonStyle(.bordered)

                Spacer()
            }
            .padding(24)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct RoleOptionRow: View {
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "sparkles")
                .font(.title2)
                .foregroundStyle(FestumColor.primary)
                .frame(width: 40, height: 40)
                .background(FestumColor.primary.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 10))
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .stroke(.quaternary)
        }
    }
}
