import SwiftUI

struct LoginView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var serverInput = ""
    @State private var username = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var showServerConfig = false
    @State private var isLoading = false
    @State private var isTestingServer = false
    @State private var serverTestResult: (ok: Bool, msg: String)?
    @State private var errorMsg = ""
    @FocusState private var focusedField: Field?

    private enum Field {
        case username, password, server
    }

    private var displayedServer: String {
        let s = serverInput.trimmingCharacters(in: .whitespacesAndNewlines)
        return s.isEmpty ? auth.serverURL : s
    }

    var body: some View {
        ZStack(alignment: .top) {
            AppTheme.groupedBg
                .ignoresSafeArea()

            ZStack {
                AppTheme.heroGradient
                Circle()
                    .fill(.white.opacity(0.08))
                    .frame(width: 240, height: 240)
                    .offset(x: 130, y: -60)
                Circle()
                    .fill(Color.cyan.opacity(0.14))
                    .frame(width: 180, height: 180)
                    .offset(x: -135, y: 70)
            }
            .frame(height: 320)
            .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
            .padding(.top, -36)
            .ignoresSafeArea(edges: .top)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    VStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(.white.opacity(0.18))
                                .frame(width: 78, height: 78)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                                        .strokeBorder(.white.opacity(0.35), lineWidth: 1)
                                )
                            Image(systemName: "building.columns.fill")
                                .font(.system(size: 34, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        .shadow(color: Color.black.opacity(0.18), radius: 14, x: 0, y: 8)

                        VStack(spacing: 4) {
                            Text("Quản Lý Cho Vay")
                                .font(.system(.title, design: .rounded).weight(.bold))
                                .foregroundStyle(.white)
                            Text("Điều hành tài chính · Cầm đồ · Sổ quỹ")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.white.opacity(0.84))
                        }
                    }
                    .padding(.top, 36)

                    VStack(spacing: 18) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Đăng nhập hệ thống")
                                    .font(.title3.weight(.bold))
                                    .foregroundStyle(.primary)
                                Text("Nhập tài khoản nhân sự để tiếp tục")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "checkmark.shield.fill")
                                .font(.title2)
                                .foregroundStyle(AppTheme.brandEmerald)
                        }

                        if !errorMsg.isEmpty {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(AppTheme.brandRose)
                                    .padding(.top, 1)
                                Text(errorMsg)
                                    .font(.footnote.weight(.medium))
                                    .foregroundStyle(AppTheme.brandRose)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer()
                            }
                            .padding(12)
                            .background(AppTheme.brandRose.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(AppTheme.brandRose.opacity(0.25), lineWidth: 1)
                            )
                        }

                        VStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Tài khoản")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                HStack(spacing: 10) {
                                    Image(systemName: "person.fill")
                                        .foregroundStyle(focusedField == .username ? AppTheme.brandBlue : .secondary)
                                        .frame(width: 20)
                                    TextField("Tên đăng nhập", text: $username)
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                        .submitLabel(.next)
                                        .focused($focusedField, equals: .username)
                                        .onSubmit { focusedField = .password }
                                }
                                .padding(.horizontal, 14)
                                .frame(height: 50)
                                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                                        .strokeBorder(focusedField == .username ? AppTheme.brandBlue : Color.clear, lineWidth: 1.5)
                                )
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Mật khẩu")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                HStack(spacing: 10) {
                                    Image(systemName: "lock.fill")
                                        .foregroundStyle(focusedField == .password ? AppTheme.brandBlue : .secondary)
                                        .frame(width: 20)
                                    if showPassword {
                                        TextField("Nhập mật khẩu", text: $password)
                                            .textInputAutocapitalization(.never)
                                            .autocorrectionDisabled()
                                            .submitLabel(.go)
                                            .focused($focusedField, equals: .password)
                                            .onSubmit { Task { await performLogin() } }
                                    } else {
                                        SecureField("Nhập mật khẩu", text: $password)
                                            .submitLabel(.go)
                                            .focused($focusedField, equals: .password)
                                            .onSubmit { Task { await performLogin() } }
                                    }
                                    Button {
                                        Haptics.light()
                                        showPassword.toggle()
                                    } label: {
                                        Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                            .foregroundStyle(.secondary)
                                            .frame(width: 32, height: 32)
                                    }
                                }
                                .padding(.horizontal, 14)
                                .frame(height: 50)
                                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                                        .strokeBorder(focusedField == .password ? AppTheme.brandBlue : Color.clear, lineWidth: 1.5)
                                )
                            }
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Button {
                                Haptics.light()
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                    showServerConfig.toggle()
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "server.rack")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(AppTheme.brandBlue)
                                    Text(displayedServer)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                    Spacer()
                                    Image(systemName: showServerConfig ? "chevron.up" : "chevron.down")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)

                            if showServerConfig {
                                VStack(alignment: .leading, spacing: 10) {
                                    TextField("VD: https://tenmien.com hoặc http://192.168.1.177:5052", text: $serverInput)
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                        .keyboardType(.URL)
                                        .focused($focusedField, equals: .server)
                                        .padding(.horizontal, 12)
                                        .frame(height: 44)
                                        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .strokeBorder(AppTheme.hairline, lineWidth: 1)
                                        )
                                        .onChange(of: serverInput) { _ in
                                            serverTestResult = nil
                                        }

                                    HStack {
                                        Text("Chỉ nhập địa chỉ gốc (không kèm /login).")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                        Spacer()
                                        Button {
                                            Haptics.light()
                                            Task { await checkServer() }
                                        } label: {
                                            HStack(spacing: 5) {
                                                if isTestingServer {
                                                    ProgressView().controlSize(.mini)
                                                } else {
                                                    Image(systemName: "antenna.radiowaves.left.and.right")
                                                }
                                                Text("Kiểm tra")
                                            }
                                            .font(.caption.weight(.bold))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 7)
                                            .foregroundStyle(AppTheme.brandBlue)
                                            .background(AppTheme.brandBlue.opacity(0.12), in: Capsule())
                                        }
                                        .disabled(isTestingServer || serverInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                                    }

                                    if let res = serverTestResult {
                                        HStack(alignment: .top, spacing: 8) {
                                            Image(systemName: res.ok ? "checkmark.circle.fill" : "xmark.octagon.fill")
                                                .foregroundStyle(res.ok ? AppTheme.brandEmerald : AppTheme.brandRose)
                                            Text(res.msg)
                                                .font(.caption2.weight(.medium))
                                                .foregroundStyle(res.ok ? AppTheme.brandEmerald : AppTheme.brandRose)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                        .padding(10)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(
                                            (res.ok ? AppTheme.brandEmerald : AppTheme.brandRose).opacity(0.10),
                                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        )
                                    }
                                }
                                .padding(12)
                                .background(Color(.tertiarySystemFill).opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .transition(.opacity.combined(with: .move(edge: .top)))
                            }
                        }

                        Button {
                            Haptics.medium()
                            focusedField = nil
                            Task { await performLogin() }
                        } label: {
                            HStack(spacing: 8) {
                                if isLoading {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Text("Đăng nhập")
                                        .font(.headline.weight(.bold))
                                    Image(systemName: "arrow.right")
                                        .font(.subheadline.weight(.bold))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .foregroundStyle(.white)
                            .background(
                                (isLoading || username.isEmpty || password.isEmpty)
                                ? AnyShapeStyle(Color.gray.opacity(0.45))
                                : AnyShapeStyle(AppTheme.primaryGradient),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                            .shadow(
                                color: (isLoading || username.isEmpty || password.isEmpty) ? .clear : AppTheme.brandBlue.opacity(0.3),
                                radius: 10, x: 0, y: 5
                            )
                        }
                        .disabled(isLoading || username.isEmpty || password.isEmpty)
                    }
                    .padding(22)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .strokeBorder(AppTheme.hairline, lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.08), radius: 22, x: 0, y: 10)
                    .padding(.horizontal, 18)

                    HStack(spacing: 6) {
                        Image(systemName: "lock.shield.fill")
                            .foregroundStyle(AppTheme.brandEmerald)
                        Text("Ký số HMAC-SHA256 & bảo vệ trong Apple Keychain")
                            .foregroundStyle(.secondary)
                    }
                    .font(.caption2.weight(.medium))
                    .padding(.bottom, 24)
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onAppear {
            if serverInput.isEmpty { serverInput = auth.serverURL }
        }
    }

    private func checkServer() async {
        isTestingServer = true
        defer { isTestingServer = false }
        let target = serverInput.isEmpty ? auth.serverURL : serverInput
        let res = await auth.testConnection(server: target)
        serverTestResult = (res.ok, res.message)
        if res.ok { Haptics.success() } else { Haptics.error() }
    }

    private func performLogin() async {
        errorMsg = ""
        isLoading = true
        defer { isLoading = false }
        let target = serverInput.isEmpty ? auth.serverURL : serverInput
        do {
            try await auth.login(server: target, user: username, pass: password)
            serverInput = auth.serverURL
            Haptics.success()
        } catch {
            errorMsg = error.localizedDescription
            Haptics.error()
        }
    }
}
