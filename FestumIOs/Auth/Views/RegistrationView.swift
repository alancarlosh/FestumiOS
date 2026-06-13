import SwiftUI

struct RegistrationView: View {
    let role: AccountRole

    @EnvironmentObject private var sessionStore: AuthSessionStore
    @StateObject private var viewModel: RegistrationViewModel

    init(role: AccountRole, registerAccountUseCase: RegisterAccountUseCase = RegisterAccountUseCase(repository: AuthService())) {
        self.role = role
        _viewModel = StateObject(
            wrappedValue: RegistrationViewModel(registerAccountUseCase: registerAccountUseCase)
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(role == .client ? "Registro cliente" : "Registro proveedor")
                        .font(.largeTitle.weight(.bold))
                    Text("Completa tus datos para personalizar tu experiencia en Festum.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 14) {
                    TextField("Nombre", text: $viewModel.firstName)
                        .textContentType(.givenName)
                    TextField("Apellido", text: $viewModel.lastName)
                        .textContentType(.familyName)
                    TextField("Correo", text: $viewModel.email)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                    SecureField("Contrasena", text: $viewModel.password)
                        .textContentType(.newPassword)
                }
                .textFieldStyle(.plain)
                .padding(14)
                .background(.background, in: RoundedRectangle(cornerRadius: 8))

                if let errorMessage = viewModel.errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                Button {
                    Task { await viewModel.submit(role: role, sessionStore: sessionStore) }
                } label: {
                    HStack {
                        if viewModel.isLoading {
                            ProgressView()
                        }
                        Text("Crear cuenta")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(viewModel.isLoading)
            }
            .padding(24)
        }
        .navigationTitle(role == .client ? "Registro cliente" : "Registro proveedor")
        .background(Color(.systemGroupedBackground))
        .animation(.snappy, value: viewModel.errorMessage)
    }
}
