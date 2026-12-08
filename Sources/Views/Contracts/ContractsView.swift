import SwiftUI

struct ContractsView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var payload: ContractsListResponse?
    @State private var isLoading = false
    @State private var errorMsg = ""
    @State private var searchText = ""
    @State private var filterMode = "ALL"
    @State private var showCreateVay = false
    @State private var showCreateCamDo = false
    @State private var showTrash = false

    private var filteredItems: [ContractSummary] {
        guard let items = payload?.items else { return [] }
        return items.filter { hd in
            let matchFilter: Bool
            switch filterMode {
            case "DANG_VAY": matchFilter = hd.trang_thai == "DANG_VAY"
            case "QUA_HAN": matchFilter = hd.tk.qua_han > 0 && hd.trang_thai == "DANG_VAY"
            case "SAP": matchFilter = hd.tk.sap_han && hd.trang_thai == "DANG_VAY"
            case "CAMDO": matchFilter = hd.loai_hd == "CAMDO"
            case "DA_TAT_TOAN": matchFilter = hd.trang_thai == "DA_TAT_TOAN" || hd.trang_thai == "DA_THANH_LY"
            default: matchFilter = true
            }
            if !matchFilter { return false }
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if q.isEmpty { return true }
            let hay = "\(hd.ma_hop_dong) \(hd.ho_ten) \(hd.cccd) \(hd.dien_thoai) \(hd.tai_san_ten)".lowercased()
            return hay.contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if !errorMsg.isEmpty {
                    Text(errorMsg).foregroundStyle(.red).font(.footnote)
                }

                if let tong = payload?.tong {
                    Section {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                MetricCard(title: "Dư nợ đang vay", value: Fmt.shortVND(tong.du_no), subtitle: "Lãi hôm nay: \(Fmt.shortVND(tong.lai_hom_nay))", icon: "banknote.fill", tint: .blue)
                                    .frame(width: 170)
                                MetricCard(title: "Đang vay", value: "\(tong.dang_vay) HĐ", subtitle: "\(tong.qua_han) quá hạn · \(tong.sap_han) sắp hạn", icon: "doc.text.fill", tint: .orange)
                                    .frame(width: 165)
                                MetricCard(title: "Lãi đã thu", value: Fmt.shortVND(tong.lai_thu), subtitle: "Tổng thực thu", icon: "arrow.up.right.circle.fill", tint: .green)
                                    .frame(width: 155)
                                MetricCard(title: "Tài sản giữ", value: "\(tong.ts_giu) món", subtitle: Fmt.shortVND(tong.gia_ts), icon: "diamond.fill", tint: .purple)
                                    .frame(width: 155)
                            }
                            .padding(.vertical, 4)
                        }
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .listRowBackground(Color.clear)
                    }
                }

                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterChip(title: "Tất cả", selected: filterMode == "ALL") { filterMode = "ALL" }
                            FilterChip(title: "Đang vay", selected: filterMode == "DANG_VAY") { filterMode = "DANG_VAY" }
                            FilterChip(title: "Quá hạn", selected: filterMode == "QUA_HAN") { filterMode = "QUA_HAN" }
                            FilterChip(title: "Sắp hạn", selected: filterMode == "SAP") { filterMode = "SAP" }
                            FilterChip(title: "Cầm đồ", selected: filterMode == "CAMDO") { filterMode = "CAMDO" }
                            FilterChip(title: "Đã đóng", selected: filterMode == "DA_TAT_TOAN") { filterMode = "DA_TAT_TOAN" }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    .listRowBackground(Color.clear)
                }

                Section {
                    if isLoading && payload == nil {
                        ProgressView("Đang tải danh sách hợp đồng...")
                            .frame(maxWidth: .infinity, alignment: .center)
                    } else if filteredItems.isEmpty {
                        EmptyStateBox(icon: "doc.text.magnifyingglass", message: "Không có hợp đồng nào phù hợp.")
                    } else {
                        ForEach(filteredItems) { hd in
                            NavigationLink {
                                ContractDetailView(maHD: hd.ma_hd, onChanged: { Task { await loadData() } })
                            } label: {
                                ContractRowView(hd: hd)
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $searchText, prompt: "Tìm mã HĐ, khách, CCCD, SĐT...")
            .navigationTitle("Khoản vay")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        if auth.hasPermission("hopdong_xoa") {
                            Button {
                                showTrash = true
                            } label: {
                                Image(systemName: "trash")
                            }
                        }
                        if auth.hasPermission("hopdong_tao") {
                            Menu {
                                Button { showCreateVay = true } label: { Label("Tạo HĐ Vay tiền", systemImage: "banknote") }
                                Button { showCreateCamDo = true } label: { Label("Tạo HĐ Cầm đồ", systemImage: "diamond") }
                            } label: {
                                Image(systemName: "plus.circle.fill")
                            }
                        }
                    }
                }
            }
            .refreshable { await loadData() }
            .sheet(isPresented: $showCreateVay) {
                if let p = payload {
                    CreateContractSheet(loaiHD: "VAY", khachHang: p.khach_hang, goiLai: p.goi_lai, dsDvt: p.ds_dvt, dsDk: p.ds_dk) {
                        Task { await loadData() }
                    }
                }
            }
            .sheet(isPresented: $showCreateCamDo) {
                if let p = payload {
                    CreateContractSheet(loaiHD: "CAMDO", khachHang: p.khach_hang, goiLai: p.goi_lai, dsDvt: p.ds_dvt, dsDk: p.ds_dk) {
                        Task { await loadData() }
                    }
                }
            }
            .sheet(isPresented: $showTrash) {
                TrashContractsSheet(items: payload?.ds_rac ?? []) {
                    Task { await loadData() }
                }
            }
            .task {
                if payload == nil { await loadData() }
            }
        }
    }

    private func loadData() async {
        isLoading = true
        errorMsg = ""
        defer { isLoading = false }
        do {
            payload = try await auth.request("/api/mobile/hopdong")
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}

struct ContractRowView: View {
    let hd: ContractSummary

    var body: some View {
        let st = Fmt.statusLabel(hd.trang_thai)
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(hd.ma_hop_dong).font(.subheadline.weight(.bold)).foregroundStyle(.blue)
                PillBadge(text: hd.loai_hd == "CAMDO" ? "Cầm đồ" : "Vay tiền", color: hd.loai_hd == "CAMDO" ? .orange : .blue)
                Spacer()
                PillBadge(text: st.0, color: st.1)
            }
            HStack {
                Text(hd.ho_ten).font(.headline)
                if let uy = hd.uy_tin {
                    PillBadge(text: "\(uy.hang) \(uy.diem)", color: Fmt.colorFromBootstrap(uy.mau))
                }
            }
            if !hd.tai_san_ten.isEmpty {
                Label(hd.tai_san_ten, systemImage: "shippingbox")
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dư nợ: \(Fmt.vnd(hd.du_no))").font(.subheadline.weight(.bold)).foregroundStyle(.red)
                    Text("Gói: \(hd.goi_lai)").font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    if hd.trang_thai == "DANG_VAY" && !hd.tk.han_tiep.isEmpty {
                        Text("Kỳ \(hd.tk.ky_tiep_so ?? 0): \(hd.tk.han_tiep)").font(.caption.weight(.semibold))
                        if let dn = hd.tk.ngay_ky_tiep {
                            Text(dn < 0 ? "Quá hạn \(-dn) ngày" : (dn == 0 ? "Đến hạn hôm nay" : "Còn \(dn) ngày"))
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(dn <= 0 ? .red : (dn <= 7 ? .orange : .secondary))
                        }
                    } else {
                        Text("Hẹn: \(hd.ngay_hen_tra)").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct CreateContractSheet: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let loaiHD: String
    let khachHang: [SimpleCustomer]
    let goiLai: [InterestPlan]
    let dsDvt: [SimpleOption]
    let dsDk: [TermOption]
    let onSaved: () -> Void

    @State private var selectedKH = 0
    @State private var selectedGoi = 0
    @State private var soTienText = ""
    @State private var thoiGianVay = "3"
    @State private var dvVay = "THANG"
    @State private var kyDongLai = "1"
    @State private var dvKy = "THANG"
    @State private var ngayLap = Date()
    @State private var phiHoSoText = ""
    @State private var baoLanh = ""
    @State private var ghiChu = ""
    @State private var tsTen = ""
    @State private var tsSeri = ""
    @State private var tsGiaText = ""
    @State private var tsMoTa = ""
    @State private var preview: SchedulePreviewResponse?
    @State private var isSaving = false
    @State private var errorMsg = ""

    private let units = [("NGAY", "Ngày"), ("TUAN", "Tuần"), ("THANG", "Tháng"), ("NAM", "Năm")]

    var body: some View {
        NavigationStack {
            Form {
                if !errorMsg.isEmpty {
                    Text(errorMsg).foregroundStyle(.red).font(.footnote)
                }
                Section("Thông tin khoản \(loaiHD == "CAMDO" ? "cầm đồ" : "vay")") {
                    Picker("Khách hàng", selection: $selectedKH) {
                        Text("-- Chọn khách --").tag(0)
                        ForEach(khachHang) { kh in
                            Text("\(kh.ho_ten) (\(kh.cccd))").tag(kh.ma_kh)
                        }
                    }
                    Picker("Gói lãi suất", selection: $selectedGoi) {
                        ForEach(goiLai) { g in
                            Text("\(g.ten) (\(String(format: "%g", g.muc))\(g.kieu == "PHAN_TRAM" ? "%/tháng" : "đ/tr/ngày"))").tag(g.id)
                        }
                    }
                    TextField("Số tiền vay (VNĐ)", text: $soTienText)
                        .keyboardType(.numberPad)
                        .onChange(of: soTienText) { v in
                            let f = Fmt.formatInputMoney(v)
                            if f != v { soTienText = f }
                        }
                    HStack {
                        TextField("Thời hạn", text: $thoiGianVay).keyboardType(.numberPad)
                        Picker("", selection: $dvVay) {
                            ForEach(units, id: \.0) { Text($0.1).tag($0.0) }
                        }.labelsHidden()
                    }
                    HStack {
                        TextField("Kỳ đóng lãi", text: $kyDongLai).keyboardType(.numberPad)
                        Picker("", selection: $dvKy) {
                            ForEach(units, id: \.0) { Text($0.1).tag($0.0) }
                        }.labelsHidden()
                    }
                    DatePicker("Ngày lập", selection: $ngayLap, displayedComponents: .date)
                    TextField("Phí hồ sơ (VNĐ)", text: $phiHoSoText)
                        .keyboardType(.numberPad)
                        .onChange(of: phiHoSoText) { v in
                            let f = Fmt.formatInputMoney(v)
                            if f != v { phiHoSoText = f }
                        }
                    TextField("Người bảo lãnh / liên hệ", text: $baoLanh)
                    TextField("Ghi chú", text: $ghiChu)
                }

                if loaiHD == "CAMDO" {
                    Section("Tài sản cầm cố") {
                        TextField("Tên tài sản (VD: Xe Wave, iPhone 15) *", text: $tsTen)
                        TextField("Biển số / IMEI / Số seri", text: $tsSeri)
                        TextField("Giá trị định giá (VNĐ)", text: $tsGiaText)
                            .keyboardType(.numberPad)
                            .onChange(of: tsGiaText) { v in
                                let f = Fmt.formatInputMoney(v)
                                if f != v { tsGiaText = f }
                            }
                        TextField("Tình trạng / mô tả", text: $tsMoTa)
                    }
                }

                Section {
                    Button {
                        Task { await loadPreview() }
                    } label: {
                        Label("Xem trước lịch đóng lãi dự kiến", systemImage: "calendar.badge.checkmark")
                    }
                    if let p = preview, p.ok {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Ngày hẹn trả: \(p.han ?? "")").font(.subheadline.weight(.semibold))
                            Text("Tổng lãi dự kiến: \(Fmt.vnd(p.tong_lai ?? 0))").font(.subheadline).foregroundStyle(.green)
                            Text("Tổng gốc + lãi: \(Fmt.vnd(p.tong_phai_tra ?? 0))").font(.subheadline.weight(.bold)).foregroundStyle(.red)
                            if p.vuot_tran == true {
                                Text("Cảnh báo: Lãi suất ≈ \(String(format: "%.1f", p.lai_nam ?? 0))%/năm vượt trần 20%/năm (Đ.468 BLDS 2015).")
                                    .font(.caption).foregroundStyle(.red)
                            }
                        }
                    }
                }
            }
            .navigationTitle(loaiHD == "CAMDO" ? "Tạo HĐ Cầm đồ" : "Tạo HĐ Vay tiền")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tạo HĐ") { Task { await save() } }
                        .disabled(isSaving || selectedKH == 0 || soTienText.isEmpty)
                }
            }
            .onAppear {
                if selectedGoi == 0, let first = goiLai.first { selectedGoi = first.id }
            }
        }
    }

    private func loadPreview() async {
        errorMsg = ""
        let body: [String: Any] = [
            "so_tien": Fmt.digitsOnly(soTienText),
            "ma_goi_lai": selectedGoi,
            "thoi_gian_vay": Int(thoiGianVay) ?? 0,
            "dv_thoi_gian_vay": dvVay,
            "ky_dong_lai": Int(kyDongLai) ?? 0,
            "dv_ky_dong_lai": dvKy,
            "thoi_gian_lap": Fmt.isoDate(ngayLap)
        ]
        do {
            preview = try await auth.request("/api/mobile/hopdong/xem_truoc_lich", method: "POST", body: body)
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func save() async {
        isSaving = true
        errorMsg = ""
        defer { isSaving = false }
        let loaiDK = loaiHD == "CAMDO" ? "DK_CAMDO" : "DK_VAY"
        let dkIds = dsDk.filter { $0.loai == loaiDK }.map { $0.id }
        var body: [String: Any] = [
            "ma_kh": selectedKH,
            "ma_goi_lai": selectedGoi,
            "so_tien": Fmt.digitsOnly(soTienText),
            "thoi_gian_vay": Int(thoiGianVay) ?? 0,
            "dv_thoi_gian_vay": dvVay,
            "ky_dong_lai": Int(kyDongLai) ?? 0,
            "dv_ky_dong_lai": dvKy,
            "thoi_gian_lap": Fmt.isoDate(ngayLap),
            "loai_hd": loaiHD,
            "phi_ho_so": Fmt.digitsOnly(phiHoSoText),
            "bao_lanh": baoLanh,
            "ghi_chu": ghiChu,
            "dieu_khoan": dkIds
        ]
        if loaiHD == "CAMDO" {
            body["tai_san"] = [[
                "ten": tsTen,
                "so_luong": 1,
                "seri": tsSeri,
                "gia_tri": Fmt.digitsOnly(tsGiaText),
                "mo_ta": tsMoTa
            ]]
        }
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/hopdong", method: "POST", body: body)
            onSaved()
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}

struct TrashContractsSheet: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let items: [TrashContract]
    let onChanged: () -> Void
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            List {
                if !errorMsg.isEmpty {
                    Text(errorMsg).foregroundStyle(.red).font(.footnote)
                }
                if items.isEmpty {
                    EmptyStateBox(icon: "trash", message: "Thùng rác đang trống.")
                } else {
                    ForEach(items) { r in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(r.ma_hop_dong).font(.headline).foregroundStyle(.blue)
                                Spacer()
                                Text(Fmt.vnd(r.so_tien_vay)).font(.subheadline.weight(.bold)).foregroundStyle(.red)
                            }
                            Text("\(r.ten_kh) · \(r.so_giao_dich) giao dịch").font(.caption).foregroundStyle(.secondary)
                            Text("Xóa lúc \(r.ngay_xoa) bởi \(r.nguoi_xoa)").font(.caption2).foregroundStyle(.secondary)
                            HStack {
                                Button {
                                    Task { await restore(r.ma_rac) }
                                } label: {
                                    Label("Khôi phục", systemImage: "arrow.uturn.backward")
                                }
                                .buttonStyle(.borderedProminent).tint(.green)
                                Spacer()
                                Button(role: .destructive) {
                                    Task { await purge(r.ma_rac) }
                                } label: {
                                    Label("Xóa vĩnh viễn", systemImage: "xmark.bin")
                                }
                                .buttonStyle(.bordered)
                            }
                            .font(.caption.weight(.semibold))
                            .padding(.top, 4)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Thùng rác (\(items.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Đóng") { dismiss() } }
            }
        }
    }

    private func restore(_ maRac: Int) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/hopdong/rac/\(maRac)/restore", method: "POST")
            onChanged()
            dismiss()
        } catch { errorMsg = error.localizedDescription }
    }

    private func purge(_ maRac: Int) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/hopdong/rac/\(maRac)", method: "DELETE")
            onChanged()
            dismiss()
        } catch { errorMsg = error.localizedDescription }
    }
}
