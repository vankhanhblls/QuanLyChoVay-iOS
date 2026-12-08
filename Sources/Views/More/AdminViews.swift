import SwiftUI

struct CategoriesView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var items: [CategoryItem] = []
    @State private var selectedType = "HT_LAI"
    @State private var showAdd = false
    @State private var errorMsg = ""

    private let types = [
        ("HT_LAI", "Gói lãi"),
        ("DVT", "Đơn vị"),
        ("DK_VAY", "ĐK Vay"),
        ("DK_CAMDO", "ĐK Cầm đồ")
    ]

    var body: some View {
        List {
            if !errorMsg.isEmpty {
                Text(errorMsg)
                    .foregroundStyle(AppTheme.brandRose)
                    .font(.footnote)
            }
            Section {
                Picker("Loại", selection: $selectedType) {
                    ForEach(types, id: \.0) { Text($0.1).tag($0.0) }
                }
                .pickerStyle(.segmented)
                .onChange(of: selectedType) { _ in Haptics.light() }
            }
            Section {
                let filtered = items.filter { $0.loai == selectedType }
                if filtered.isEmpty {
                    EmptyStateBox(icon: "tag", message: "Chưa có mục nào.")
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(filtered) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.ten)
                                .font(.subheadline.weight(.semibold))
                            if selectedType == "HT_LAI", let muc = item.muc_lai {
                                PillBadge(
                                    text: item.kieu_tinh_lai == "PHAN_TRAM" ? "\(String(format: "%g", muc))%/tháng" : "\(String(format: "%g", muc))đ/tr/ngày",
                                    color: AppTheme.brandBlue
                                )
                            }
                            if !item.ghichu.isEmpty {
                                Text(item.ghichu)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 3)
                        .swipeActions {
                            Button(role: .destructive) {
                                Haptics.medium()
                                Task { await deleteItem(item.id) }
                            } label: {
                                Label("Xóa", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Danh mục")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Haptics.light()
                    showAdd = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(AppTheme.brandBlue)
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddCategorySheet(loai: selectedType) { Task { await loadData() } }
        }
        .refreshable { await loadData() }
        .task { await loadData() }
    }

    private func loadData() async {
        do {
            let res: CategoriesResponse = try await auth.request("/api/mobile/danhmuc")
            items = res.items
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func deleteItem(_ id: Int) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/danhmuc/\(id)", method: "DELETE")
            Haptics.success()
            await loadData()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}

struct AddCategorySheet: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let loai: String
    let onSaved: () -> Void

    @State private var ten = ""
    @State private var ghichu = ""
    @State private var kieu = "PHAN_TRAM"
    @State private var muc = ""
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            Form {
                if !errorMsg.isEmpty {
                    Text(errorMsg)
                        .foregroundStyle(AppTheme.brandRose)
                        .font(.footnote)
                }
                Section("Thông tin danh mục") {
                    TextField("Tên / nội dung *", text: $ten, axis: .vertical)
                        .lineLimit(2...5)
                    TextField("Ghi chú", text: $ghichu)
                    if loai == "HT_LAI" {
                        Picker("Kiểu tính lãi", selection: $kieu) {
                            Text("Theo % / tháng").tag("PHAN_TRAM")
                            Text("VNĐ / 1 triệu / ngày").tag("SO_TIEN")
                        }
                        TextField("Mức lãi (VD: 1.5 hoặc 2000)", text: $muc)
                            .keyboardType(.decimalPad)
                    }
                }
            }
            .navigationTitle("Thêm danh mục")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        Haptics.medium()
                        Task { await save() }
                    }
                    .fontWeight(.bold)
                    .disabled(ten.isEmpty)
                }
            }
        }
    }

    private func save() async {
        var body: [String: Any] = ["action": "add", "loai": loai, "ten": ten, "ghichu": ghichu]
        if loai == "HT_LAI" {
            body["kieu_tinh_lai"] = kieu
            body["muc_lai"] = Double(muc.replacingOccurrences(of: ",", with: ".")) ?? 0
        }
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/danhmuc", method: "POST", body: body)
            Haptics.success()
            onSaved()
            dismiss()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}

struct AuditLogView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var items: [AuditLogItem] = []
    @State private var filterResult = ""
    @State private var searchText = ""
    @State private var errorMsg = ""

    var body: some View {
        List {
            if !errorMsg.isEmpty {
                Text(errorMsg)
                    .foregroundStyle(AppTheme.brandRose)
                    .font(.footnote)
            }
            Section {
                Picker("Kết quả", selection: $filterResult) {
                    Text("Tất cả").tag("")
                    Text("OK").tag("OK")
                    Text("FAIL").tag("FAIL")
                    Text("BLOCKED").tag("BLOCKED")
                }
                .pickerStyle(.segmented)
                .onChange(of: filterResult) { _ in
                    Haptics.light()
                    Task { await loadData() }
                }
            }
            Section("Hoạt động gần nhất (\(items.count))") {
                if items.isEmpty {
                    EmptyStateBox(icon: "waveform.path.ecg", message: "Chưa có bản ghi nhật ký.")
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(items) { r in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(r.hanh_dong)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.primary)
                                Spacer()
                                PillBadge(
                                    text: r.ket_qua,
                                    color: r.ket_qua == "OK" ? AppTheme.brandEmerald : (r.ket_qua == "BLOCKED" ? AppTheme.brandRose : AppTheme.brandAmber)
                                )
                            }
                            Text("\(r.nguoi_dung) · \(r.doi_tuong)")
                                .font(.caption.weight(.semibold))
                            if !r.chi_tiet.isEmpty {
                                Text(r.chi_tiet)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            HStack {
                                Text(r.thoi_gian)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("IP: \(r.ip)")
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 3)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .searchable(text: $searchText, prompt: "Tìm hành động, IP, người dùng...")
        .onSubmit(of: .search) { Task { await loadData() } }
        .navigationTitle("Nhật ký hệ thống")
        .refreshable { await loadData() }
        .task { await loadData() }
    }

    private func loadData() async {
        let q = searchText.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        do {
            let res: AuditLogResponse = try await auth.request("/api/mobile/nhatky?kq=\(filterResult)&q=\(q)")
            items = res.items
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}

struct PermissionsView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var data: PermissionsResponse?
    @State private var showAdd = false
    @State private var errorMsg = ""

    var body: some View {
        List {
            if !errorMsg.isEmpty {
                Text(errorMsg)
                    .foregroundStyle(AppTheme.brandRose)
                    .font(.footnote)
            }
            if let users = data?.users {
                ForEach(users) { u in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(u.kich_hoat ? AppTheme.primaryGradient : LinearGradient(colors: [.gray, .secondary], startPoint: .top, endPoint: .bottom))
                                    .frame(width: 38, height: 38)
                                Text(String(u.ten.prefix(1)).uppercased())
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.white)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(u.ten)
                                        .font(.headline)
                                    if u.ten == data?.me {
                                        PillBadge(text: "Bạn", color: AppTheme.brandBlue)
                                    }
                                }
                                Text("\(u.ho_ten.isEmpty ? "Chưa nhập họ tên" : u.ho_ten) · \(u.ten_vai_tro)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            PillBadge(text: u.kich_hoat ? "Hoạt động" : "Đã khóa", color: u.kich_hoat ? AppTheme.brandEmerald : .secondary)
                        }

                        if u.ten != data?.me {
                            HStack(spacing: 8) {
                                Button {
                                    Haptics.medium()
                                    Task { await action("toggle", ten: u.ten) }
                                } label: {
                                    Text(u.kich_hoat ? "Khóa TK" : "Mở khóa")
                                        .font(.caption.weight(.bold))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 34)
                                        .foregroundStyle(AppTheme.brandAmber)
                                        .background(AppTheme.brandAmber.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                                .buttonStyle(.plain)

                                Button(role: .destructive) {
                                    Haptics.medium()
                                    Task { await action("delete_user", ten: u.ten) }
                                } label: {
                                    Text("Xóa")
                                        .font(.caption.weight(.bold))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 34)
                                        .foregroundStyle(AppTheme.brandRose)
                                        .background(AppTheme.brandRose.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Tài khoản & Phân quyền")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Haptics.light()
                    showAdd = true
                } label: {
                    Image(systemName: "person.badge.plus")
                        .font(.title3)
                        .foregroundStyle(AppTheme.brandBlue)
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddUserSheet(roles: data?.vai_tro ?? [:]) { Task { await loadData() } }
        }
        .refreshable { await loadData() }
        .task { await loadData() }
    }

    private func loadData() async {
        do {
            data = try await auth.request("/api/mobile/phanquyen")
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func action(_ act: String, ten: String) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/phanquyen", method: "POST", body: ["action": act, "ten": ten])
            Haptics.success()
            await loadData()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}

struct AddUserSheet: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let roles: [String: String]
    let onSaved: () -> Void

    @State private var ten = ""
    @State private var hoTen = ""
    @State private var matKhau = ""
    @State private var vaiTro = "NHANVIEN"
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            Form {
                if !errorMsg.isEmpty {
                    Text(errorMsg)
                        .foregroundStyle(AppTheme.brandRose)
                        .font(.footnote)
                }
                Section("Thông tin tài khoản") {
                    TextField("Tên đăng nhập *", text: $ten)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Họ tên", text: $hoTen)
                    SecureField("Mật khẩu (≥ 6 ký tự) *", text: $matKhau)
                    Picker("Vai trò", selection: $vaiTro) {
                        ForEach(roles.keys.sorted(), id: \.self) { k in
                            Text(roles[k] ?? k).tag(k)
                        }
                    }
                }
            }
            .navigationTitle("Thêm tài khoản")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tạo") {
                        Haptics.medium()
                        Task { await save() }
                    }
                    .fontWeight(.bold)
                    .disabled(ten.isEmpty || matKhau.count < 6)
                }
            }
        }
    }

    private func save() async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/phanquyen", method: "POST", body: [
                "action": "add_user", "ten": ten, "ho_ten": hoTen, "mat_khau": matKhau, "vai_tro": vaiTro
            ])
            Haptics.success()
            onSaved()
            dismiss()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}

struct ShopSettingsView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var ten = ""
    @State private var chu = ""
    @State private var sdt = ""
    @State private var diaChi = ""
    @State private var msg = ""
    @State private var errorMsg = ""

    var body: some View {
        Form {
            if !errorMsg.isEmpty {
                Text(errorMsg)
                    .foregroundStyle(AppTheme.brandRose)
                    .font(.footnote)
            }
            if !msg.isEmpty {
                Text(msg)
                    .foregroundStyle(AppTheme.brandEmerald)
                    .font(.footnote)
            }
            Section("Thông tin cửa hàng") {
                TextField("Tên cửa hàng", text: $ten)
                TextField("Chủ cửa hàng", text: $chu)
                TextField("Số điện thoại", text: $sdt)
                    .keyboardType(.phonePad)
                TextField("Địa chỉ", text: $diaChi, axis: .vertical)
                    .lineLimit(2...4)
            }
            Section {
                Button {
                    Haptics.medium()
                    Task { await save() }
                } label: {
                    Text("Lưu cài đặt")
                        .font(.headline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(AppTheme.brandBlue)
                }
            }
        }
        .navigationTitle("Cài đặt cửa hàng")
        .task { await loadData() }
    }

    private func loadData() async {
        do {
            let res: ShopSettingsResponse = try await auth.request("/api/mobile/caidat")
            ten = res.ten_cua_hang
            chu = res.chu_cua_hang
            sdt = res.dien_thoai
            diaChi = res.dia_chi
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func save() async {
        errorMsg = ""
        msg = ""
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/caidat", method: "POST", body: [
                "ten_cua_hang": ten, "chu_cua_hang": chu, "dien_thoai": sdt, "dia_chi": diaChi
            ])
            auth.shopName = ten
            Haptics.success()
            msg = "Đã lưu cài đặt cửa hàng."
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}

struct EncryptedBackupView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var info: BackupInfoResponse?
    @State private var pwd1 = ""
    @State private var pwd2 = ""
    @State private var exportURL: URL?
    @State private var isExporting = false
    @State private var errorMsg = ""

    var body: some View {
        Form {
            if !errorMsg.isEmpty {
                Text(errorMsg)
                    .foregroundStyle(AppTheme.brandRose)
                    .font(.footnote)
            }
            Section("Mã hóa nhiều lớp") {
                if let i = info {
                    HStack {
                        Text("Thuật toán")
                        Spacer()
                        PillBadge(text: i.co_aesgcm ? "AES-256-GCM" : "SHA256-CTR-HMAC", color: AppTheme.brandEmerald)
                    }
                }
                SecureField("Mật khẩu mã hóa (≥ 8 ký tự)", text: $pwd1)
                SecureField("Nhập lại mật khẩu mã hóa", text: $pwd2)
                Button {
                    Haptics.medium()
                    Task { await createBackup() }
                } label: {
                    if isExporting {
                        ProgressView()
                    } else {
                        Label("Tạo bản sao lưu mã hóa (.enc.json)", systemImage: "lock.doc.fill")
                            .fontWeight(.semibold)
                    }
                }
                .disabled(isExporting || pwd1.count < 8 || pwd1 != pwd2)

                if let url = exportURL {
                    ShareLink(item: url) {
                        Label("Lưu / Chia sẻ file sao lưu", systemImage: "square.and.arrow.up")
                            .fontWeight(.bold)
                            .foregroundStyle(AppTheme.brandEmerald)
                    }
                }
            }
            if let tables = info?.bang {
                Section("Phạm vi dữ liệu") {
                    ForEach(tables) { b in
                        HStack {
                            Text(b.bang)
                                .font(.subheadline.monospaced())
                            Spacer()
                            Text("\(b.so_dong)")
                                .fontWeight(.semibold)
                                .monospacedDigit()
                        }
                    }
                }
            }
        }
        .navigationTitle("Sao lưu mã hóa")
        .task {
            info = try? await auth.request("/api/mobile/saoluu")
        }
    }

    private func createBackup() async {
        isExporting = true
        errorMsg = ""
        defer { isExporting = false }
        do {
            let res: BackupExportResponse = try await auth.request("/api/mobile/saoluu", method: "POST", body: ["mat_khau_ma_hoa": pwd1])
            guard res.ok, let payload = res.backup else {
                errorMsg = res.error ?? "Không tạo được bản sao lưu."
                Haptics.error()
                return
            }
            let data = try JSONEncoder().encode(payload)
            let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(res.filename ?? "backup.enc.json")
            try data.write(to: fileURL)
            exportURL = fileURL
            Haptics.success()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}

struct ChangePasswordView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var oldPwd = ""
    @State private var newPwd = ""
    @State private var confirmPwd = ""
    @State private var msg = ""
    @State private var errorMsg = ""
    @State private var isSaving = false

    var body: some View {
        Form {
            if !errorMsg.isEmpty {
                Text(errorMsg)
                    .foregroundStyle(AppTheme.brandRose)
                    .font(.footnote)
            }
            if !msg.isEmpty {
                Text(msg)
                    .foregroundStyle(AppTheme.brandEmerald)
                    .font(.footnote)
            }
            Section("Đổi mật khẩu") {
                SecureField("Mật khẩu hiện tại", text: $oldPwd)
                SecureField("Mật khẩu mới (≥ 6 ký tự)", text: $newPwd)
                SecureField("Nhập lại mật khẩu mới", text: $confirmPwd)
            }
            Section {
                Button {
                    Haptics.medium()
                    Task { await submit() }
                } label: {
                    Text("Cập nhật mật khẩu")
                        .font(.headline.weight(.bold))
                        .frame(maxWidth: .infinity)
                }
                .disabled(isSaving || oldPwd.isEmpty || newPwd.count < 6 || newPwd != confirmPwd)
            }
        }
        .navigationTitle("Đổi mật khẩu")
    }

    private func submit() async {
        isSaving = true
        errorMsg = ""
        msg = ""
        defer { isSaving = false }
        do {
            let res: SimpleResponse = try await auth.request("/api/mobile/doi_mat_khau", method: "POST", body: ["cu": oldPwd, "moi": newPwd])
            if let tk = res.token { auth.updateToken(tk) }
            oldPwd = ""; newPwd = ""; confirmPwd = ""
            Haptics.success()
            msg = "Đã đổi mật khẩu thành công. Các thiết bị khác đã tự động đăng xuất."
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}
