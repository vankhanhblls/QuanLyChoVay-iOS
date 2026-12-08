import SwiftUI

struct MoreView: View {
    @EnvironmentObject var auth: AuthStore

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 46))
                            .foregroundStyle(.blue)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(auth.fullName.isEmpty ? auth.username : auth.fullName)
                                .font(.headline)
                            Text("\(auth.username) · \(auth.roleName)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(auth.shopName)
                                .font(.caption2)
                                .foregroundStyle(.blue)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Nghiệp vụ mở rộng") {
                    if auth.hasPermission("muon_xem") {
                        NavigationLink { LoansAssetsView() } label: {
                            Label("Cho mượn tài sản", systemImage: "shippingbox.fill")
                        }
                    }
                    if auth.hasPermission("danhmuc") {
                        NavigationLink { CategoriesView() } label: {
                            Label("Danh mục & Gói lãi suất", systemImage: "tag.fill")
                        }
                    }
                }

                Section("Bảo mật & Quản trị") {
                    if auth.hasPermission("nhatky") {
                        NavigationLink { AuditLogView() } label: {
                            Label("Nhật ký hệ thống", systemImage: "waveform.path.ecg")
                        }
                    }
                    if auth.hasPermission("phanquyen") {
                        NavigationLink { PermissionsView() } label: {
                            Label("Tài khoản & Phân quyền", systemImage: "lock.shield.fill")
                        }
                        NavigationLink { EncryptedBackupView() } label: {
                            Label("Sao lưu mã hóa nhiều lớp", systemImage: "externaldrive.badge.checkmark")
                        }
                    }
                    if auth.hasPermission("caidat") {
                        NavigationLink { ShopSettingsView() } label: {
                            Label("Cài đặt cửa hàng", systemImage: "gearshape.fill")
                        }
                    }
                }

                Section("Tài khoản cá nhân") {
                    NavigationLink { ChangePasswordView() } label: {
                        Label("Đổi mật khẩu", systemImage: "key.fill")
                    }
                    Button(role: .destructive) {
                        Task { await auth.logout() }
                    } label: {
                        Label("Đăng xuất", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Mở rộng")
        }
    }
}
