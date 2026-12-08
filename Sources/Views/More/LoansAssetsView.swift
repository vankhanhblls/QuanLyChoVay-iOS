import SwiftUI

struct LoansAssetsView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var data: LoanAssetsResponse?
    @State private var loc = "dang"
    @State private var searchText = ""
    @State private var isLoading = false
    @State private var errorMsg = ""
    @State private var showAdd = false
    @State private var returningItem: LoanAssetItem?

    var body: some View {
        List {
            if !errorMsg.isEmpty { Text(errorMsg).foregroundStyle(.red).font(.footnote) }
            if let k = data?.kpi {
                Section {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        MetricCard(title: "Đang cho mượn", value: "\(k.dang)", subtitle: Fmt.shortVND(k.gia_tri), icon: "shippingbox.fill", tint: .blue)
                        MetricCard(title: "Quá hạn", value: "\(k.qua_han)", subtitle: "Sắp hạn: \(k.sap_han)", icon: "clock.badge.exclamationmark", tint: k.qua_han > 0 ? .red : .orange)
                    }
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    .listRowBackground(Color.clear)
                }
            }

            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        FilterChip(title: "Đang mượn", selected: loc == "dang") { loc = "dang"; Task { await loadData() } }
                        FilterChip(title: "Quá hạn", selected: loc == "qua_han") { loc = "qua_han"; Task { await loadData() } }
                        FilterChip(title: "Sắp hạn", selected: loc == "sap_han") { loc = "sap_han"; Task { await loadData() } }
                        FilterChip(title: "Đã trả", selected: loc == "da_tra") { loc = "da_tra"; Task { await loadData() } }
                        FilterChip(title: "Tất cả", selected: loc == "tat_ca") { loc = "tat_ca"; Task { await loadData() } }
                    }
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                .listRowBackground(Color.clear)
            }

            Section {
                let list = data?.items ?? []
                if isLoading && data == nil {
                    ProgressView("Đang tải...").frame(maxWidth: .infinity)
                } else if list.isEmpty {
                    EmptyStateBox(icon: "shippingbox", message: "Không có phiếu cho mượn nào.")
                } else {
                    ForEach(list) { r in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(r.ten_tai_san).font(.headline)
                                Spacer()
                                if r.trang_thai == "DANG_MUON", let c = r.con_ngay {
                                    PillBadge(text: c < 0 ? "Quá hạn \(-c) ngày" : (c == 0 ? "Hôm nay" : "Còn \(c) ngày"),
                                              color: c < 0 ? .red : (c <= 3 ? .orange : .blue))
                                } else {
                                    PillBadge(text: r.trang_thai == "DA_TRA" ? "Đã trả" : "Mất / hỏng",
                                              color: r.trang_thai == "DA_TRA" ? .green : .red)
                                }
                            }
                            Text("\(r.ma_phieu) · Người mượn: \(r.ten_nguoi)").font(.caption.weight(.semibold))
                            Text("Mượn \(r.ngay_muon) → Hạn \(r.han_tra)\(r.gia_tri > 0 ? " · \(Fmt.vnd(r.gia_tri))" : "")")
                                .font(.caption).foregroundStyle(.secondary)
                            if r.tien_den_bu > 0 {
                                Text("Bồi thường đã vào Sổ quỹ: \(Fmt.vnd(r.tien_den_bu))").font(.caption).foregroundStyle(.green)
                            }
                            if auth.hasPermission("muon_sua") {
                                HStack(spacing: 8) {
                                    if r.trang_thai == "DANG_MUON" {
                                        Button { returningItem = r } label: {
                                            Label("Nhận lại / Báo mất", systemImage: "arrow.down.to.line")
                                        }.buttonStyle(.borderedProminent).tint(.green)
                                    } else {
                                        Button {
                                            Task { await undoReturn(r.ma_muon) }
                                        } label: {
                                            Label("Hoàn tác", systemImage: "arrow.uturn.backward")
                                        }.buttonStyle(.bordered)
                                    }
                                    if !r.dien_thoai.isEmpty {
                                        Button { Fmt.callPhone(r.dien_thoai) } label: {
                                            Image(systemName: "phone.fill")
                                        }.buttonStyle(.bordered)
                                    }
                                }
                                .font(.caption.weight(.semibold))
                                .padding(.top, 2)
                            }
                        }
                        .padding(.vertical, 4)
                        .swipeActions(edge: .trailing) {
                            if auth.hasPermission("muon_sua") {
                                Button(role: .destructive) {
                                    Task { await deleteLoan(r.ma_muon) }
                                } label: { Label("Xóa", systemImage: "trash") }
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .searchable(text: $searchText, prompt: "Tìm người mượn, tài sản, số phiếu...")
        .onSubmit(of: .search) { Task { await loadData() } }
        .navigationTitle("Cho mượn tài sản")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if auth.hasPermission("muon_sua") {
                    Button { showAdd = true } label: { Image(systemName: "plus.circle.fill") }
                }
            }
        }
        .refreshable { await loadData() }
        .sheet(isPresented: $showAdd) {
            AddLoanAssetSheet { Task { await loadData() } }
        }
        .sheet(item: $returningItem) { item in
            ReturnLoanAssetSheet(item: item) { Task { await loadData() } }
        }
        .task { await loadData() }
    }

    private func loadData() async {
        isLoading = true
        errorMsg = ""
        defer { isLoading = false }
        let q = searchText.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        do {
            data = try await auth.request("/api/mobile/muontaisan?loc=\(loc)&q=\(q)")
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func undoReturn(_ id: Int) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/muontaisan", method: "POST", body: ["action": "hoan_tac", "ma_muon": id])
            await loadData()
        } catch { errorMsg = error.localizedDescription }
    }

    private func deleteLoan(_ id: Int) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/muontaisan/\(id)", method: "DELETE")
            await loadData()
        } catch { errorMsg = error.localizedDescription }
    }
}

struct AddLoanAssetSheet: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let onSaved: () -> Void

    @State private var tenNguoi = ""
    @State private var sdt = ""
    @State private var tenTaiSan = ""
    @State private var soLuong = "1"
    @State private var seri = ""
    @State private var giaText = ""
    @State private var tinhTrang = ""
    @State private var giuLai = ""
    @State private var ngayMuon = Date()
    @State private var hanTra = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    @State private var ghiChu = ""
    @State private var errorMsg = ""
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            Form {
                if !errorMsg.isEmpty { Text(errorMsg).foregroundStyle(.red).font(.footnote) }
                TextField("Người mượn *", text: $tenNguoi)
                TextField("Số điện thoại", text: $sdt).keyboardType(.phonePad)
                TextField("Tên tài sản cho mượn *", text: $tenTaiSan)
                TextField("Số lượng", text: $soLuong).keyboardType(.decimalPad)
                TextField("Số seri / biển số", text: $seri)
                TextField("Giá trị ước tính (VNĐ)", text: $giaText)
                    .keyboardType(.numberPad)
                    .onChange(of: giaText) { v in
                        let f = Fmt.formatInputMoney(v)
                        if f != v { giaText = f }
                    }
                TextField("Tình trạng lúc giao", text: $tinhTrang)
                TextField("Giấy tờ / cọc giữ lại", text: $giuLai)
                DatePicker("Ngày mượn", selection: $ngayMuon, displayedComponents: .date)
                DatePicker("Hạn trả", selection: $hanTra, displayedComponents: .date)
                TextField("Ghi chú", text: $ghiChu)
            }
            .navigationTitle("Lập phiếu cho mượn")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") { Task { await save() } }
                        .disabled(isSaving || tenNguoi.isEmpty || tenTaiSan.isEmpty)
                }
            }
        }
    }

    private func save() async {
        isSaving = true
        errorMsg = ""
        defer { isSaving = false }
        let body: [String: Any] = [
            "action": "add",
            "ten_nguoi": tenNguoi, "dien_thoai": sdt, "ten_tai_san": tenTaiSan,
            "so_luong": soLuong, "so_seri": seri, "gia_tri": Fmt.digitsOnly(giaText),
            "tinh_trang": tinhTrang, "giu_lai": giuLai,
            "ngay_muon": Fmt.isoDate(ngayMuon), "han_tra": Fmt.isoDate(hanTra), "ghi_chu": ghiChu
        ]
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/muontaisan", method: "POST", body: body)
            onSaved()
            dismiss()
        } catch { errorMsg = error.localizedDescription }
    }
}

struct ReturnLoanAssetSheet: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let item: LoanAssetItem
    let onSaved: () -> Void

    @State private var mode = "tra"
    @State private var date = Date()
    @State private var note = ""
    @State private var compensationText = ""
    @State private var isSaving = false
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            Form {
                if !errorMsg.isEmpty { Text(errorMsg).foregroundStyle(.red).font(.footnote) }
                Section {
                    Text("\(item.ten_tai_san) — \(item.ten_nguoi)").font(.headline)
                    Picker("Kết quả", selection: $mode) {
                        Text("Đã trả nguyên vẹn").tag("tra")
                        Text("Mất / hư hỏng").tag("mat_hong")
                    }.pickerStyle(.segmented)
                    DatePicker("Ngày xử lý", selection: $date, displayedComponents: .date)
                    TextField(mode == "tra" ? "Tình trạng khi trả" : "Mô tả hư hỏng / mất", text: $note)
                    if mode == "mat_hong" {
                        TextField("Tiền bồi thường (tự vào Sổ quỹ)", text: $compensationText)
                            .keyboardType(.numberPad)
                            .onChange(of: compensationText) { v in
                                let f = Fmt.formatInputMoney(v)
                                if f != v { compensationText = f }
                            }
                    }
                }
            }
            .navigationTitle("Xử lý phiếu \(item.ma_phieu)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xác nhận") { Task { await save() } }.disabled(isSaving)
                }
            }
        }
    }

    private func save() async {
        isSaving = true
        errorMsg = ""
        defer { isSaving = false }
        let body: [String: Any] = [
            "action": mode,
            "ma_muon": item.ma_muon,
            "ngay_tra": Fmt.isoDate(date),
            "tinh_trang_tra": note,
            "den_bu": Fmt.digitsOnly(compensationText)
        ]
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/muontaisan", method: "POST", body: body)
            onSaved()
            dismiss()
        } catch { errorMsg = error.localizedDescription }
    }
}
