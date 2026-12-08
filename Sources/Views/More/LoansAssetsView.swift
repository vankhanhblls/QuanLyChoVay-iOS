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
    @State private var deletingItem: LoanAssetItem?

    var body: some View {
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

                if let k = data?.kpi {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        MetricCard(
                            title: "Đang cho mượn",
                            value: "\(k.dang) phiếu",
                            subtitle: Fmt.shortVND(k.gia_tri),
                            icon: "shippingbox.fill",
                            tint: AppTheme.brandBlue
                        )
                        MetricCard(
                            title: "Quá hạn",
                            value: "\(k.qua_han) phiếu",
                            subtitle: "Sắp hạn: \(k.sap_han) · Đã trả: \(k.da_tra)",
                            icon: "clock.badge.exclamationmark",
                            tint: k.qua_han > 0 ? AppTheme.brandRose : AppTheme.brandAmber
                        )
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        FilterChip(title: "Đang mượn", selected: loc == "dang") { loc = "dang"; Task { await loadData() } }
                        FilterChip(title: "Quá hạn", selected: loc == "qua_han") { loc = "qua_han"; Task { await loadData() } }
                        FilterChip(title: "Sắp hạn", selected: loc == "sap_han") { loc = "sap_han"; Task { await loadData() } }
                        FilterChip(title: "Đã trả", selected: loc == "da_tra") { loc = "da_tra"; Task { await loadData() } }
                        FilterChip(title: "Tất cả", selected: loc == "tat_ca") { loc = "tat_ca"; Task { await loadData() } }
                    }
                }

                let list = data?.items ?? []
                if isLoading && data == nil {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Đang tải danh sách phiếu mượn...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 50)
                } else if list.isEmpty {
                    EmptyStateBox(icon: "shippingbox", message: "Không có phiếu cho mượn nào.")
                        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(AppTheme.hairline, lineWidth: 1)
                        )
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(list) { r in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(r.ten_tai_san)
                                            .font(.headline.weight(.bold))
                                        Text("\(r.ma_phieu) · \(r.ten_nguoi)")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if r.trang_thai == "DANG_MUON", let c = r.con_ngay {
                                        PillBadge(
                                            text: c < 0 ? "Quá hạn \(-c) ngày" : (c == 0 ? "Hôm nay" : "Còn \(c) ngày"),
                                            color: c < 0 ? AppTheme.brandRose : (c <= 3 ? AppTheme.brandAmber : AppTheme.brandBlue)
                                        )
                                    } else {
                                        PillBadge(
                                            text: r.trang_thai == "DA_TRA" ? "Đã trả" : "Mất / hỏng",
                                            color: r.trang_thai == "DA_TRA" ? AppTheme.brandEmerald : AppTheme.brandRose
                                        )
                                    }
                                }

                                HStack {
                                    Label("\(r.ngay_muon) → \(r.han_tra)", systemImage: "calendar")
                                    Spacer()
                                    if r.gia_tri > 0 {
                                        Text(Fmt.vnd(r.gia_tri))
                                            .fontWeight(.bold)
                                            .monospacedDigit()
                                            .foregroundStyle(.primary)
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(10)
                                .background(Color(.tertiarySystemFill).opacity(0.75), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                                if r.tien_den_bu > 0 {
                                    Text("Bồi thường đã vào Sổ quỹ: \(Fmt.vnd(r.tien_den_bu))")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(AppTheme.brandEmerald)
                                }

                                if auth.hasPermission("muon_sua") {
                                    HStack(spacing: 8) {
                                        if r.trang_thai == "DANG_MUON" {
                                            Button {
                                                Haptics.light()
                                                returningItem = r
                                            } label: {
                                                Label("Nhận lại / Báo mất", systemImage: "arrow.down.to.line")
                                                    .font(.caption.weight(.bold))
                                                    .frame(maxWidth: .infinity)
                                                    .frame(height: 38)
                                                    .foregroundStyle(.white)
                                                    .background(AppTheme.emeraldGradient, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                            }
                                            .buttonStyle(.plain)
                                        } else {
                                            Button {
                                                Haptics.medium()
                                                Task { await undoReturn(r.ma_muon) }
                                            } label: {
                                                Label("Hoàn tác", systemImage: "arrow.uturn.backward")
                                                    .font(.caption.weight(.bold))
                                                    .frame(maxWidth: .infinity)
                                                    .frame(height: 38)
                                                    .foregroundStyle(.primary)
                                                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                            }
                                            .buttonStyle(.plain)
                                        }

                                        if !r.dien_thoai.isEmpty {
                                            Button {
                                                Haptics.light()
                                                Fmt.callPhone(r.dien_thoai)
                                            } label: {
                                                Image(systemName: "phone.fill")
                                                    .font(.caption.weight(.bold))
                                                    .frame(width: 38, height: 38)
                                                    .foregroundStyle(AppTheme.brandEmerald)
                                                    .background(AppTheme.brandEmerald.opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                            }
                                            .buttonStyle(.plain)
                                        }

                                        Button(role: .destructive) {
                                            Haptics.medium()
                                            deletingItem = r
                                        } label: {
                                            Image(systemName: "trash")
                                                .font(.caption.weight(.bold))
                                                .frame(width: 38, height: 38)
                                                .foregroundStyle(AppTheme.brandRose)
                                                .background(AppTheme.brandRose.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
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
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 18)
        }
        .background(AppTheme.groupedBg)
        .searchable(text: $searchText, prompt: "Tìm người mượn, tài sản, số phiếu...")
        .onSubmit(of: .search) { Task { await loadData() } }
        .navigationTitle("Cho mượn tài sản")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if auth.hasPermission("muon_sua") {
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
        }
        .refreshable { await loadData() }
        .sheet(isPresented: $showAdd) {
            AddLoanAssetSheet { Task { await loadData() } }
        }
        .sheet(item: $returningItem) { item in
            ReturnLoanAssetSheet(item: item) { Task { await loadData() } }
        }
        .confirmationDialog(
            "Xóa phiếu \(deletingItem?.ma_phieu ?? "")?",
            isPresented: Binding(get: { deletingItem != nil }, set: { if !$0 { deletingItem = nil } }),
            titleVisibility: .visible
        ) {
            Button("Xóa phiếu", role: .destructive) {
                if let item = deletingItem {
                    Task { await deleteLoan(item.ma_muon) }
                }
                deletingItem = nil
            }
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
            Haptics.success()
            await loadData()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }

    private func deleteLoan(_ id: Int) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/muontaisan/\(id)", method: "DELETE")
            Haptics.success()
            await loadData()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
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
                if !errorMsg.isEmpty {
                    Text(errorMsg)
                        .foregroundStyle(AppTheme.brandRose)
                        .font(.footnote)
                }
                Section("Người mượn & Tài sản") {
                    TextField("Người mượn *", text: $tenNguoi)
                    TextField("Số điện thoại", text: $sdt)
                        .keyboardType(.phonePad)
                    TextField("Tên tài sản cho mượn *", text: $tenTaiSan)
                    TextField("Số lượng", text: $soLuong)
                        .keyboardType(.decimalPad)
                    TextField("Số seri / biển số", text: $seri)
                    TextField("Giá trị ước tính (VNĐ)", text: $giaText)
                        .keyboardType(.numberPad)
                        .font(.headline.monospacedDigit())
                        .onChange(of: giaText) { v in
                            let f = Fmt.formatInputMoney(v)
                            if f != v { giaText = f }
                        }
                }
                Section("Thời hạn & Ghi chú") {
                    TextField("Tình trạng lúc giao", text: $tinhTrang)
                    TextField("Giấy tờ / cọc giữ lại", text: $giuLai)
                    DatePicker("Ngày mượn", selection: $ngayMuon, displayedComponents: .date)
                    DatePicker("Hạn trả", selection: $hanTra, displayedComponents: .date)
                    TextField("Ghi chú", text: $ghiChu)
                }
            }
            .navigationTitle("Lập phiếu cho mượn")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        Haptics.medium()
                        Task { await save() }
                    }
                    .fontWeight(.bold)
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
            Haptics.success()
            onSaved()
            dismiss()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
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
                if !errorMsg.isEmpty {
                    Text(errorMsg)
                        .foregroundStyle(AppTheme.brandRose)
                        .font(.footnote)
                }
                Section {
                    Text("\(item.ten_tai_san) — \(item.ten_nguoi)")
                        .font(.headline)
                    Picker("Kết quả", selection: $mode) {
                        Text("Đã trả nguyên vẹn").tag("tra")
                        Text("Mất / hư hỏng").tag("mat_hong")
                    }
                    .pickerStyle(.segmented)
                    DatePicker("Ngày xử lý", selection: $date, displayedComponents: .date)
                    TextField(mode == "tra" ? "Tình trạng khi trả" : "Mô tả hư hỏng / mất", text: $note)
                    if mode == "mat_hong" {
                        TextField("Tiền bồi thường (tự vào Sổ quỹ)", text: $compensationText)
                            .keyboardType(.numberPad)
                            .font(.headline.monospacedDigit())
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
                    Button("Xác nhận") {
                        Haptics.medium()
                        Task { await save() }
                    }
                    .fontWeight(.bold)
                    .disabled(isSaving)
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
            Haptics.success()
            onSaved()
            dismiss()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}
