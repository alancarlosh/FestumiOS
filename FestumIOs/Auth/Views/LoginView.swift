import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var sessionStore: AuthSessionStore
    @StateObject private var viewModel: LoginViewModel

    init(loginUseCase: LoginUseCase = LoginUseCase(repository: AuthService())) {
        _viewModel = StateObject(wrappedValue: LoginViewModel(loginUseCase: loginUseCase))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Bienvenido")
                            .font(.largeTitle.weight(.bold))
                        Text("Inicia sesion para continuar planeando tu evento.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 14) {
                        TextField("Correo", text: $viewModel.email)
                            .textContentType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.emailAddress)
                            .padding(14)
                            .background(.background, in: RoundedRectangle(cornerRadius: 8))

                        SecureField("Contrasena", text: $viewModel.password)
                            .textContentType(.password)
                            .padding(14)
                            .background(.background, in: RoundedRectangle(cornerRadius: 8))
                    }

                    if let errorMessage = viewModel.errorMessage {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    Button {
                        Task { await viewModel.submit(sessionStore: sessionStore) }
                    } label: {
                        HStack {
                            if viewModel.isLoading {
                                ProgressView()
                            }
                            Text("Iniciar sesion")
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
            .navigationTitle("Iniciar sesion")
            .background(Color(.systemGroupedBackground))
            .animation(.snappy, value: viewModel.errorMessage)
        }
    }
}

#if DEBUG
#Preview("Login") {
    LoginView(loginUseCase: AppDependencies.preview.loginUseCase)
        .environmentObject(AuthSessionStore())
}
#endif
