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

    var body: some View {
        ZStack {
            AppTheme.primaryGradient
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(.white.opacity(0.2))
                                .frame(width: 82, height: 82)
                            Image(systemName: "building.columns.fill")
                                .font(.system(size: 36))
                                .foregroundStyle(.white)
                        }
                        Text("Quản Lý Cho Vay")
                            .font(.title.weight(.bold))
                            .foregroundStyle(.white)
                        Text("Hệ thống tài chính bảo mật đa lớp")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .padding(.top, 44)

                    VStack(spacing: 16) {
                        if !errorMsg.isEmpty {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.red)
                                Text(errorMsg)
                                    .font(.footnote)
                                    .foregroundStyle(.red)
                                Spacer()
                            }
                            .padding(12)
                            .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Tài khoản")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            HStack {
                                Image(systemName: "person.fill").foregroundStyle(.secondary)
                                TextField("Tên đăng nhập", text: $username)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                            }
                            .padding(14)
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Mật khẩu")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            HStack {
                                Image(systemName: "lock.fill").foregroundStyle(.secondary)
                                if showPassword {
                                    TextField("Nhập mật khẩu", text: $password)
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                } else {
                                    SecureField("Nhập mật khẩu", text: $password)
                                }
                                Button {
                                    showPassword.toggle()
                                } label: {
                                    Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(14)
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
                        }

                        DisclosureGroup(isExpanded: $showServerConfig) {
                            VStack(alignment: .leading, spacing: 8) {
                                TextField("VD: https://tenmien.com hoặc http://192.168.1.177:5052", text: $serverInput)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .keyboardType(.URL)
                                    .padding(12)
                                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                                    .onChange(of: serverInput) { _ in
                                        serverTestResult = nil
                                    }

                                HStack {
                                    Text("Chỉ nhập địa chỉ gốc (không cần /login).")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Button {
                                        Task { await checkServer() }
                                    } label: {
                                        HStack(spacing: 4) {
                                            if isTestingServer {
                                                ProgressView().controlSize(.mini)
                                            } else {
                                                Image(systemName: "antenna.radiowaves.left.and.right")
                                            }
                                            Text("Kiểm tra")
                                        }
                                        .font(.caption.weight(.semibold))
                                    }
                                    .disabled(isTestingServer || serverInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                                }

                                if let res = serverTestResult {
                                    HStack(alignment: .top, spacing: 6) {
                                        Image(systemName: res.ok ? "checkmark.circle.fill" : "xmark.octagon.fill")
                                            .foregroundStyle(res.ok ? .green : .red)
                                        Text(res.msg)
                                            .font(.caption2)
                                            .foregroundStyle(res.ok ? .green : .red)
                                    }
                                    .padding(8)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background((res.ok ? Color.green : Color.red).opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                                }
                            }
                            .padding(.top, 8)
                        } label: {
                            Label("Địa chỉ máy chủ: \(serverInput.isEmpty ? auth.serverURL : serverInput)", systemImage: "server.rack")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }

                        Button {
                            Task { await performLogin() }
                        } label: {
                            HStack {
                                if isLoading {
                                    ProgressView().tint(.white)
                                } else {
                                    Image(systemName: "arrow.right.circle.fill")
                                    Text("Đăng nhập")
                                        .fontWeight(.bold)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .foregroundStyle(.white)
                            .background(AppTheme.primaryGradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .disabled(isLoading || username.isEmpty || password.isEmpty)
                    }
                    .padding(22)
                    .background(.ultraThickMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .padding(.horizontal, 20)

                    Label("Phiên đăng nhập được ký số HMAC-SHA256 & lưu Keychain", systemImage: "lock.shield.fill")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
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
    }

    private func performLogin() async {
        errorMsg = ""
        isLoading = true
        defer { isLoading = false }
        let target = serverInput.isEmpty ? auth.serverURL : serverInput
        do {
            try await auth.login(server: target, user: username, pass: password)
            serverInput = auth.serverURL
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
