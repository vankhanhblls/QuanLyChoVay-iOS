import SwiftUI

struct MoreView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var confirmLogout = false

    private var initials: String {
        let name = auth.fullName.isEmpty ? auth.username : auth.fullName
        return String(name.prefix(1)).uppercased()
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ZStack(alignment: .topTrailing) {
                        AppTheme.heroGradient
                        Circle()
                            .fill(.white.opacity(0.08))
                            .frame(width: 120, height: 120)
                            .offset(x: 36, y: -36)

                        HStack(spacing: 14) {
                            ZStack {
                                Circle()
                                    .fill(.white.opacity(0.22))
                                    .frame(width: 58, height: 58)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(.white.opacity(0.4), lineWidth: 1)
                                    )
                                Text(initials)
                                    .font(.title2.weight(.bold))
                                    .foregroundStyle(.white)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(auth.fullName.isEmpty ? auth.username : auth.fullName)
                                    .font(.headline.weight(.bold))
                                    .foregroundStyle(.white)
                                Text("\(auth.username) · \(auth.roleName)")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.white.opacity(0.84))
                                HStack(spacing: 5) {
                                    Image(systemName: "building.2.fill")
                                        .font(.caption2)
                                    Text(auth.shopName)
                                        .font(.caption2.weight(.semibold))
                                        .lineLimit(1)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .foregroundStyle(.white)
                                .background(.white.opacity(0.16), in: Capsule())
                            }
                            Spacer()
                        }
                        .padding(16)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    .listRowBackground(Color.clear)
                }

                Section("Nghiệp vụ mở rộng") {
                    if auth.hasPermission("muon_xem") {
                        NavigationLink { LoansAssetsView() } label: {
                            menuRow(title: "Cho mượn tài sản", subtitle: "Theo dõi phiếu mượn, hạn trả", icon: "shippingbox.fill", tint: .cyan)
                        }
                    }
                    if auth.hasPermission("danhmuc") {
                        NavigationLink { CategoriesView() } label: {
                            menuRow(title: "Danh mục & Gói lãi suất", subtitle: "Gói lãi, đơn vị tính, điều khoản", icon: "tag.fill", tint: AppTheme.brandBlue)
                        }
                    }
                }

                Section("Bảo mật & Quản trị") {
                    if auth.hasPermission("nhatky") {
                        NavigationLink { AuditLogView() } label: {
                            menuRow(title: "Nhật ký hệ thống", subtitle: "Kiểm toán đăng nhập & thao tác", icon: "waveform.path.ecg", tint: .purple)
                        }
                    }
                    if auth.hasPermission("phanquyen") {
                        NavigationLink { PermissionsView() } label: {
                            menuRow(title: "Tài khoản & Phân quyền", subtitle: "Quản lý nhân sự và vai trò", icon: "lock.shield.fill", tint: AppTheme.brandAmber)
                        }
                        NavigationLink { EncryptedBackupView() } label: {
                            menuRow(title: "Sao lưu mã hóa nhiều lớp", subtitle: "Xuất bản sao lưu .enc.json", icon: "externaldrive.badge.checkmark", tint: AppTheme.brandEmerald)
                        }
                    }
                    if auth.hasPermission("caidat") {
                        NavigationLink { ShopSettingsView() } label: {
                            menuRow(title: "Cài đặt cửa hàng", subtitle: "Tên, chủ cửa hàng, SĐT, địa chỉ", icon: "gearshape.fill", tint: .secondary)
                        }
                    }
                }

                Section("Tài khoản cá nhân") {
                    NavigationLink { ChangePasswordView() } label: {
                        menuRow(title: "Đổi mật khẩu", subtitle: "Hủy phiên các thiết bị khác", icon: "key.fill", tint: AppTheme.brandBlue)
                    }
                    Button(role: .destructive) {
                        Haptics.medium()
                        confirmLogout = true
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(AppTheme.brandRose.opacity(0.14))
                                    .frame(width: 34, height: 34)
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AppTheme.brandRose)
                            }
                            Text("Đăng xuất")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.brandRose)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Mở rộng")
            .navigationBarTitleDisplayMode(.large)
            .confirmationDialog("Đăng xuất khỏi tài khoản \(auth.username)?", isPresented: $confirmLogout, titleVisibility: .visible) {
                Button("Đăng xuất", role: .destructive) {
                    Task { await auth.logout() }
                }
            }
        }
    }

    private func menuRow(title: String, subtitle: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tint.opacity(0.14))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}
