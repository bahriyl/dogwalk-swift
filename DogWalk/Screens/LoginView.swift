import SwiftUI
import Combine

struct LoginView: View {
    @StateObject private var viewModel: LoginViewModel

    init(onSelectRole: @escaping (UserRole) -> Void) {
        _viewModel = StateObject(wrappedValue: LoginViewModel(onAuthenticated: onSelectRole))
    }

    var body: some View {
        ZStack {
            Color.warmBG.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    modePicker
                    formFields
                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(AppFont.body)
                            .foregroundStyle(Color.red)
                    }
                    Button(action: submit) {
                        Text(viewModel.buttonTitle)
                            .font(AppFont.button)
                            .frame(maxWidth: .infinity, minHeight: 58)
                            .foregroundStyle(.white)
                            .background(viewModel.canSubmit ? Color.coralAction : Color.coralAction.opacity(0.5))
                            .clipShape(Capsule())
                    }
                    .disabled(!viewModel.canSubmit || viewModel.isLoading)
                }
                .padding(24)
            }
            .scrollDismissesKeyboard(.interactively)

            if viewModel.isLoading {
                ProgressView()
                    .padding(20)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            }
        }
        .animation(.easeInOut, value: viewModel.mode)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(viewModel.mode == .login ? "Welcome back" : "Create account")
                .font(AppFont.h1)
            Text(viewModel.mode == .login ? "Log in to continue exploring walks" : "Register to start booking or accepting walks")
                .font(AppFont.body)
                .foregroundStyle(.secondary)
        }
    }

    private var modePicker: some View {
        Picker("Mode", selection: $viewModel.mode) {
            Text("Login").tag(LoginViewModel.Mode.login)
            Text("Register").tag(LoginViewModel.Mode.register)
        }
        .pickerStyle(.segmented)
    }

    @ViewBuilder
    private var formFields: some View {
        VStack(spacing: 16) {
            AuthInputField(title: "Email", placeholder: "you@example.com", text: $viewModel.email, keyboard: .emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            AuthInputField(title: "Password", placeholder: "••••••••", text: $viewModel.password, isSecure: true)

            if viewModel.mode == .register {
                AuthInputField(title: "First Name", placeholder: "Alex", text: $viewModel.name)
                AuthInputField(title: "Last Name", placeholder: "Smith", text: $viewModel.surname)
                AuthInputField(title: "Phone", placeholder: "+380671234567", text: $viewModel.phone, keyboard: .phonePad)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Role").font(AppFont.label)
                    Picker("Role", selection: $viewModel.registrationRole) {
                        Text(UserRole.owner.title).tag(UserRole.owner)
                        Text(UserRole.walker.title).tag(UserRole.walker)
                    }
                    .pickerStyle(.segmented)
                }
            }
        }
    }

    private func submit() {
        Task { await viewModel.submit() }
    }
}

// MARK: - ViewModel

@MainActor
final class LoginViewModel: ObservableObject {
    enum Mode { case login, register }

    @Published var mode: Mode = .login
    @Published var email: String = ""
    @Published var password: String = ""
    @Published var name: String = ""
    @Published var surname: String = ""
    @Published var phone: String = ""
    @Published var registrationRole: UserRole = .owner
    @Published var isLoading = false
    @Published var errorMessage: String?

    var buttonTitle: String { mode == .login ? "Log In" : "Create Account" }

    var canSubmit: Bool {
        switch mode {
        case .login:
            return !email.isEmpty && !password.isEmpty
        case .register:
            return !email.isEmpty && !password.isEmpty && !name.isEmpty && !surname.isEmpty && !phone.isEmpty
        }
    }

    private let authService: AuthService
    private let onAuthenticated: (UserRole) -> Void

    init(authService: AuthService = .shared, onAuthenticated: @escaping (UserRole) -> Void) {
        self.authService = authService
        self.onAuthenticated = onAuthenticated
    }

    func submit() async {
        guard canSubmit else { return }
        errorMessage = nil
        isLoading = true
        debugLog("Submitting \(mode == .login ? "login" : "register") for \(email)")
        do {
            let session: AuthSession
            switch mode {
            case .login:
                session = try await authService.authenticate(email: trimmed(email), password: password)
            case .register:
                let payload = RegisterPayload(
                    email: trimmed(email),
                    password: password,
                    phone: trimmed(phone),
                    name: trimmed(name),
                    surname: trimmed(surname),
                    role: registrationRole
                )
                session = try await authService.register(payload: payload)
            }
            debugLog("Auth success role=\(session.user.role.rawValue)")
            onAuthenticated(session.user.role)
        } catch {
            debugLog("Auth failed error=\(error.localizedDescription)")
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func debugLog(_ message: String) {
#if DEBUG
        print("[LoginViewModel] \(message)")
#endif
    }
}

// MARK: - Input Field

private struct AuthInputField: View {
    var title: String
    var placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var isSecure: Bool = false

    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(AppFont.label)
            Group {
                if isSecure {
                    SecureField(placeholder, text: $text)
                        .focused($isFocused)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } else {
                    TextField(placeholder, text: $text)
                        .keyboardType(keyboard)
                        .focused($isFocused)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
            .padding(.horizontal, 15)
            .frame(height: 56)
            .background(Color.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isFocused ? Color.appPrimary : Color.fieldBorder, lineWidth: 1)
            )
            .shadow(color: isFocused ? Color.appPrimary.opacity(0.2) : .clear, radius: 6)
        }
    }
}

#Preview {
    LoginView { _ in }
}
