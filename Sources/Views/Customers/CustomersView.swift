import SwiftUI

struct CustomersView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var items: [CustomerItem] = []
    @State private var isLoading = false
    @State private var errorMsg = ""
    @State private var searchText = ""
    @State private var editingCustomer: CustomerItem?
    @State private var showAdd = false
    @State private var deletingCustomer: CustomerItem?

    private var filtered: [CustomerItem] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return items }
        return items.filter {
            "\($0.ho_ten) \($0.dien_thoai) \($0.cccd) \($0.dia_chi)".lowercased().contains(q)
        }
    }

    private var vipCount: Int {
        items.filter { $0.uy_tin.diem >= 85 }.count
    }

    private var riskCount: Int {
        items.filter { $0.uy_tin.qua_han > 0 || $0.uy_tin.diem < 50 }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    if !errorMsg.isEmpty {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(AppTheme.brandRose)
                            Text(errorMsg)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(AppTheme.brandRose)
                            Spacer()
                        }
                        .padding(14)
                        .background(AppTheme.brandRose.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    if !items.isEmpty {
                        HStack(spacing: 10) {
                            MetricCard(
                                title: "Tổng khách",
                                value: "\(items.count)",
                                subtitle: "Hồ sơ quản lý",
                                icon: "person.2.fill",
                                tint: AppTheme.brandBlue
                            )
                            MetricCard(
                                title: "Uy tín cao",
                                value: "\(vipCount)",
                                subtitle: "Điểm ≥ 85",
                                icon: "star.fill",
                                tint: AppTheme.brandEmerald
                            )
                            MetricCard(
                                title: "Cần chú ý",
                                value: "\(riskCount)",
                                subtitle: "Có kỳ quá hạn",
                                icon: "exclamationmark.shield.fill",
                                tint: riskCount > 0 ? AppTheme.brandRose : .secondary
                            )
                        }
                    }

                    if isLoading && items.isEmpty {
                        VStack(spacing: 12) {
                            ProgressView()
                            Text("Đang tải danh sách khách hàng...")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                    } else if filtered.isEmpty {
                        EmptyStateBox(icon: "person.2.slash", message: "Chưa có khách hàng phù hợp.")
                            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .strokeBorder(AppTheme.hairline, lineWidth: 1)
                            )
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(filtered) { kh in
                                CustomerCardView(
                                    kh: kh,
                                    canEdit: auth.hasPermission("khachhang_sua"),
                                    onEdit: {
                                        Haptics.light()
                                        editingCustomer = kh
                                    },
                                    onDelete: {
                                        Haptics.medium()
                                        deletingCustomer = kh
                                    }
                                )
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 18)
            }
            .background(AppTheme.groupedBg)
            .searchable(text: $searchText, prompt: "Tìm tên, SĐT, CCCD, địa chỉ...")
            .navigationTitle("Khách hàng")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if auth.hasPermission("khachhang_sua") {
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
            }
            .refreshable { await loadData() }
            .sheet(isPresented: $showAdd) {
                CustomerFormSheet(existing: nil) { Task { await loadData() } }
            }
            .sheet(item: $editingCustomer) { kh in
                CustomerFormSheet(existing: kh) { Task { await loadData() } }
            }
            .confirmationDialog(
                "Xóa khách hàng \(deletingCustomer?.ho_ten ?? "")?",
                isPresented: Binding(get: { deletingCustomer != nil }, set: { if !$0 { deletingCustomer = nil } }),
                titleVisibility: .visible
            ) {
                Button("Xóa khách hàng", role: .destructive) {
                    if let kh = deletingCustomer {
                        Task { await deleteCustomer(kh.ma_kh) }
                    }
                    deletingCustomer = nil
                }
            }
            .task {
                if items.isEmpty { await loadData() }
            }
        }
    }

    private func loadData() async {
        isLoading = true
        errorMsg = ""
        defer { isLoading = false }
        do {
            let res: CustomersResponse = try await auth.request("/api/mobile/khachhang")
            items = res.items
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func deleteCustomer(_ id: Int) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/khachhang/\(id)", method: "DELETE")
            Haptics.success()
            await loadData()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}

struct CustomerCardView: View {
    let kh: CustomerItem
    let canEdit: Bool
    let onEdit: () -> Void
    let onDelete: () -> Void

    private var scoreColor: Color {
        Fmt.colorFromBootstrap(kh.uy_tin.mau)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(AppTheme.primaryGradient)
                        .frame(width: 48, height: 48)
                    Text(String(kh.ho_ten.prefix(1)).uppercased())
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(kh.ho_ten)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        PillBadge(text: "\(kh.uy_tin.hang) · \(kh.uy_tin.diem)/100", color: scoreColor)
                        if kh.uy_tin.qua_han > 0 {
                            PillBadge(text: "Quá hạn \(kh.uy_tin.qua_han) kỳ", color: AppTheme.brandRose)
                        }
                    }
                }

                Spacer()

                if canEdit {
                    Menu {
                        Button(action: onEdit) {
                            Label("Chỉnh sửa", systemImage: "pencil")
                        }
                        Button(role: .destructive, action: onDelete) {
                            Label("Xóa khách hàng", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 12) {
                    Label(kh.dien_thoai.isEmpty ? "Chưa có SĐT" : kh.dien_thoai, systemImage: "phone.fill")
                        .lineLimit(1)
                    Spacer()
                    Label(kh.cccd.isEmpty ? "Chưa có CCCD" : kh.cccd, systemImage: "person.text.rectangle.fill")
                        .monospacedDigit()
                        .lineLimit(1)
                }
                if !kh.dia_chi.isEmpty {
                    Label(kh.dia_chi, systemImage: "mappin.and.ellipse")
                        .lineLimit(2)
                }
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
            .padding(10)
            .background(Color(.tertiarySystemFill).opacity(0.75), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            HStack(spacing: 8) {
                if !kh.dien_thoai.isEmpty {
                    Button {
                        Haptics.light()
                        Fmt.callPhone(kh.dien_thoai)
                    } label: {
                        Label("Gọi điện", systemImage: "phone.fill")
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .foregroundStyle(AppTheme.brandEmerald)
                            .background(AppTheme.brandEmerald.opacity(0.13), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        Haptics.light()
                        Fmt.openZalo(kh.dien_thoai)
                    } label: {
                        Label("Zalo", systemImage: "message.fill")
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .foregroundStyle(AppTheme.brandBlue)
                            .background(AppTheme.brandBlue.opacity(0.13), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                if canEdit {
                    Button(action: onEdit) {
                        Label("Sửa", systemImage: "pencil")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 14)
                            .frame(height: 38)
                            .foregroundStyle(.primary)
                            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(AppTheme.hairline, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.035), radius: 10, x: 0, y: 4)
    }
}

struct CustomerFormSheet: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let existing: CustomerItem?
    let onSaved: () -> Void

    @State private var hoTen = ""
    @State private var dienThoai = ""
    @State private var cccd = ""
    @State private var gioiTinh = "Nam"
    @State private var ngaySinh = ""
    @State private var diaChi = ""
    @State private var isSaving = false
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            Form {
                if !errorMsg.isEmpty {
                    Text(errorMsg)
                        .foregroundStyle(AppTheme.brandRose)
                        .font(.footnote)
                }
                Section("Thông tin cá nhân") {
                    TextField("Họ và tên *", text: $hoTen)
                    TextField("Số điện thoại (10 số)", text: $dienThoai)
                        .keyboardType(.phonePad)
                    TextField("Số CCCD (12 số) *", text: $cccd)
                        .keyboardType(.numberPad)
                    Picker("Giới tính", selection: $gioiTinh) {
                        Text("Nam").tag("Nam")
                        Text("Nữ").tag("Nữ")
                    }
                    TextField("Ngày sinh (YYYY-MM-DD)", text: $ngaySinh)
                    TextField("Địa chỉ cư trú", text: $diaChi, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle(existing == nil ? "Thêm khách hàng" : "Sửa khách hàng")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        Haptics.medium()
                        Task { await save() }
                    }
                    .fontWeight(.bold)
                    .disabled(isSaving || hoTen.isEmpty || cccd.isEmpty)
                }
            }
            .onAppear {
                if let kh = existing {
                    hoTen = kh.ho_ten
                    dienThoai = kh.dien_thoai
                    cccd = kh.cccd
                    gioiTinh = kh.gioi_tinh.isEmpty ? "Nam" : kh.gioi_tinh
                    ngaySinh = kh.ngay_sinh
                    diaChi = kh.dia_chi
                }
            }
        }
    }

    private func save() async {
        isSaving = true
        errorMsg = ""
        defer { isSaving = false }
        var body: [String: Any] = [
            "action": existing == nil ? "add" : "edit",
            "ho_ten": hoTen,
            "dien_thoai": dienThoai,
            "cccd": cccd,
            "gioi_tinh": gioiTinh,
            "ngay_sinh": ngaySinh,
            "dia_chi": diaChi
        ]
        if let kh = existing { body["ma_kh"] = kh.ma_kh }
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/khachhang", method: "POST", body: body)
            Haptics.success()
            onSaved()
            dismiss()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}
