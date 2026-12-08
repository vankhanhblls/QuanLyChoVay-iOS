import SwiftUI

struct CustomersView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var items: [CustomerItem] = []
    @State private var isLoading = false
    @State private var errorMsg = ""
    @State private var searchText = ""
    @State private var editingCustomer: CustomerItem?
    @State private var showAdd = false

    private var filtered: [CustomerItem] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return items }
        return items.filter {
            "\($0.ho_ten) \($0.dien_thoai) \($0.cccd) \($0.dia_chi)".lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if !errorMsg.isEmpty {
                    Text(errorMsg).foregroundStyle(.red).font(.footnote)
                }
                if isLoading && items.isEmpty {
                    ProgressView("Đang tải danh sách khách hàng...")
                        .frame(maxWidth: .infinity, alignment: .center)
                } else if filtered.isEmpty {
                    EmptyStateBox(icon: "person.2.slash", message: "Chưa có khách hàng phù hợp.")
                } else {
                    ForEach(filtered) { kh in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 12) {
                                Text(String(kh.ho_ten.prefix(1)).uppercased())
                                    .font(.headline.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 44, height: 44)
                                    .background(AppTheme.primaryGradient, in: Circle())
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(kh.ho_ten).font(.headline)
                                    HStack(spacing: 6) {
                                        PillBadge(text: "\(kh.uy_tin.hang) · \(kh.uy_tin.diem)/100",
                                                  color: Fmt.colorFromBootstrap(kh.uy_tin.mau))
                                        if kh.uy_tin.qua_han > 0 {
                                            PillBadge(text: "Quá hạn \(kh.uy_tin.qua_han) kỳ", color: .red)
                                        }
                                    }
                                }
                                Spacer()
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Label(kh.dien_thoai.isEmpty ? "Chưa có SĐT" : kh.dien_thoai, systemImage: "phone")
                                Label("CCCD: \(kh.cccd.isEmpty ? "Chưa có" : kh.cccd)", systemImage: "person.text.rectangle")
                                if !kh.dia_chi.isEmpty {
                                    Label(kh.dia_chi, systemImage: "mappin.and.ellipse").lineLimit(2)
                                }
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)

                            HStack(spacing: 8) {
                                if !kh.dien_thoai.isEmpty {
                                    Button { Fmt.callPhone(kh.dien_thoai) } label: {
                                        Label("Gọi", systemImage: "phone.fill").frame(maxWidth: .infinity)
                                    }.buttonStyle(.bordered).tint(.green)
                                    Button { Fmt.openZalo(kh.dien_thoai) } label: {
                                        Text("Zalo").frame(maxWidth: .infinity)
                                    }.buttonStyle(.bordered).tint(.blue)
                                }
                                if auth.hasPermission("khachhang_sua") {
                                    Button { editingCustomer = kh } label: {
                                        Label("Sửa", systemImage: "pencil")
                                    }.buttonStyle(.bordered)
                                }
                            }
                            .font(.caption.weight(.semibold))
                        }
                        .padding(.vertical, 4)
                        .swipeActions(edge: .trailing) {
                            if auth.hasPermission("khachhang_sua") {
                                Button(role: .destructive) {
                                    Task { await deleteCustomer(kh.ma_kh) }
                                } label: {
                                    Label("Xóa", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $searchText, prompt: "Tìm tên, SĐT, CCCD...")
            .navigationTitle("Khách hàng (\(filtered.count))")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if auth.hasPermission("khachhang_sua") {
                        Button { showAdd = true } label: { Image(systemName: "person.badge.plus") }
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
            await loadData()
        } catch {
            errorMsg = error.localizedDescription
        }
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
                if !errorMsg.isEmpty { Text(errorMsg).foregroundStyle(.red).font(.footnote) }
                TextField("Họ và tên *", text: $hoTen)
                TextField("Số điện thoại (10 số)", text: $dienThoai).keyboardType(.phonePad)
                TextField("Số CCCD (12 số) *", text: $cccd).keyboardType(.numberPad)
                Picker("Giới tính", selection: $gioiTinh) {
                    Text("Nam").tag("Nam")
                    Text("Nữ").tag("Nữ")
                }
                TextField("Ngày sinh (YYYY-MM-DD)", text: $ngaySinh)
                TextField("Địa chỉ cư trú", text: $diaChi, axis: .vertical).lineLimit(2...4)
            }
            .navigationTitle(existing == nil ? "Thêm khách hàng" : "Sửa khách hàng")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") { Task { await save() } }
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
            onSaved()
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
