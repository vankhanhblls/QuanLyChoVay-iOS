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
                        .padding(.horizontal, 16)
                    }

                    if let tong = payload?.tong {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                MetricCard(
                                    title: "Dư nợ đang vay",
                                    value: Fmt.shortVND(tong.du_no),
                                    subtitle: "Lãi hôm nay: \(Fmt.shortVND(tong.lai_hom_nay))",
                                    icon: "banknote.fill",
                                    tint: AppTheme.brandBlue
                                )
                                .frame(width: 176)

                                MetricCard(
                                    title: "Đang vay",
                                    value: "\(tong.dang_vay) HĐ",
                                    subtitle: "\(tong.qua_han) quá hạn · \(tong.sap_han) sắp hạn",
                                    icon: "doc.text.fill",
                                    tint: AppTheme.brandAmber
                                )
                                .frame(width: 170)

                                MetricCard(
                                    title: "Lãi đã thu",
                                    value: Fmt.shortVND(tong.lai_thu),
                                    subtitle: "Tổng thực thu",
                                    icon: "arrow.up.right.circle.fill",
                                    tint: AppTheme.brandEmerald
                                )
                                .frame(width: 162)

                                MetricCard(
                                    title: "Tài sản giữ",
                                    value: "\(tong.ts_giu) món",
                                    subtitle: Fmt.shortVND(tong.gia_ts),
                                    icon: "diamond.fill",
                                    tint: .purple
                                )
                                .frame(width: 162)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 4)
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterChip(title: "Tất cả", selected: filterMode == "ALL") { filterMode = "ALL" }
                            FilterChip(title: "Đang vay", selected: filterMode == "DANG_VAY") { filterMode = "DANG_VAY" }
                            FilterChip(title: "Quá hạn", selected: filterMode == "QUA_HAN") { filterMode = "QUA_HAN" }
                            FilterChip(title: "Sắp hạn", selected: filterMode == "SAP") { filterMode = "SAP" }
                            FilterChip(title: "Cầm đồ", selected: filterMode == "CAMDO") { filterMode = "CAMDO" }
                            FilterChip(title: "Đã đóng", selected: filterMode == "DA_TAT_TOAN") { filterMode = "DA_TAT_TOAN" }
                        }
                        .padding(.horizontal, 16)
                    }

                    VStack(spacing: 12) {
                        if isLoading && payload == nil {
                            VStack(spacing: 12) {
                                ProgressView()
                                Text("Đang tải danh sách hợp đồng...")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 50)
                        } else if filteredItems.isEmpty {
                            EmptyStateBox(icon: "doc.text.magnifyingglass", message: "Không có hợp đồng nào phù hợp.")
                                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .strokeBorder(AppTheme.hairline, lineWidth: 1)
                                )
                        } else {
                            LazyVStack(spacing: 12) {
                                ForEach(filteredItems) { hd in
                                    NavigationLink {
                                        ContractDetailView(maHD: hd.ma_hd, onChanged: { Task { await loadData() } })
                                    } label: {
                                        ContractRowView(hd: hd)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 18)
                }
                .padding(.top, 8)
            }
            .background(AppTheme.groupedBg)
            .searchable(text: $searchText, prompt: "Tìm mã HĐ, khách, CCCD, SĐT...")
            .navigationTitle("Khoản vay")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 10) {
                        if auth.hasPermission("hopdong_xoa") {
                            Button {
                                Haptics.light()
                                showTrash = true
                            } label: {
                                ZStack(alignment: .topTrailing) {
                                    Image(systemName: "trash")
                                        .font(.subheadline.weight(.semibold))
                                    if let count = payload?.ds_rac.count, count > 0 {
                                        Circle()
                                            .fill(AppTheme.brandRose)
                                            .frame(width: 8, height: 8)
                                            .offset(x: 3, y: -3)
                                    }
                                }
                            }
                        }
                        if auth.hasPermission("hopdong_tao") {
                            Menu {
                                Button {
                                    Haptics.light()
                                    showCreateVay = true
                                } label: {
                                    Label("Tạo HĐ Vay tiền", systemImage: "banknote")
                                }
                                Button {
                                    Haptics.light()
                                    showCreateCamDo = true
                                } label: {
                                    Label("Tạo HĐ Cầm đồ", systemImage: "diamond")
                                }
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(AppTheme.brandBlue)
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

    private var accentColor: Color {
        if hd.trang_thai != "DANG_VAY" { return AppTheme.brandEmerald }
        if hd.tk.qua_han > 0 { return AppTheme.brandRose }
        if hd.tk.sap_han { return AppTheme.brandAmber }
        return hd.loai_hd == "CAMDO" ? .purple : AppTheme.brandBlue
    }

    var body: some View {
        let st = Fmt.statusLabel(hd.trang_thai)
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 3)
                .fill(accentColor)
                .frame(width: 4)
                .padding(.vertical, 14)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Text(hd.ma_hop_dong)
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.brandBlue)
                    PillBadge(
                        text: hd.loai_hd == "CAMDO" ? "Cầm đồ" : "Vay tiền",
                        color: hd.loai_hd == "CAMDO" ? .purple : AppTheme.brandBlue
                    )
                    Spacer()
                    PillBadge(text: st.0, color: st.1)
                }

                HStack(alignment: .center, spacing: 8) {
                    Text(hd.ho_ten)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if let uy = hd.uy_tin {
                        PillBadge(text: "\(uy.hang) \(uy.diem)", color: Fmt.colorFromBootstrap(uy.mau))
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.tertiary)
                }

                if !hd.tai_san_ten.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "shippingbox.fill")
                            .font(.caption2)
                            .foregroundStyle(.purple)
                        Text(hd.tai_san_ten)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color.purple.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                Divider()

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Dư nợ gốc")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(Fmt.vnd(hd.du_no))
                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(hd.du_no > 0 ? AppTheme.brandRose : AppTheme.brandEmerald)
                        Text(hd.goi_lai)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 3) {
                        if hd.trang_thai == "DANG_VAY" && !hd.tk.han_tiep.isEmpty {
                            Text("Kỳ \(hd.tk.ky_tiep_so ?? 0): \(hd.tk.han_tiep)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                            if let dn = hd.tk.ngay_ky_tiep {
                                PillBadge(
                                    text: dn < 0 ? "Quá hạn \(-dn) ngày" : (dn == 0 ? "Hôm nay" : "Còn \(dn) ngày"),
                                    color: dn <= 0 ? AppTheme.brandRose : (dn <= 7 ? AppTheme.brandAmber : .secondary)
                                )
                            }
                        } else {
                            Text("Hẹn trả")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Text(hd.ngay_hen_tra)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if hd.trang_thai == "DANG_VAY" {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color(.systemGray5))
                            Capsule().fill(accentColor)
                                .frame(width: max(6, geo.size.width * CGFloat(min(max(hd.tk.tien_do, 0), 100)) / 100.0))
                        }
                    }
                    .frame(height: 5)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
        }
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(AppTheme.hairline, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.035), radius: 10, x: 0, y: 4)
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
                    Text(errorMsg)
                        .foregroundStyle(AppTheme.brandRose)
                        .font(.footnote)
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
                        .font(.headline.monospacedDigit())
                        .onChange(of: soTienText) { v in
                            let f = Fmt.formatInputMoney(v)
                            if f != v { soTienText = f }
                        }
                    HStack {
                        TextField("Thời hạn", text: $thoiGianVay)
                            .keyboardType(.numberPad)
                        Picker("", selection: $dvVay) {
                            ForEach(units, id: \.0) { Text($0.1).tag($0.0) }
                        }
                        .labelsHidden()
                    }
                    HStack {
                        TextField("Kỳ đóng lãi", text: $kyDongLai)
                            .keyboardType(.numberPad)
                        Picker("", selection: $dvKy) {
                            ForEach(units, id: \.0) { Text($0.1).tag($0.0) }
                        }
                        .labelsHidden()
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

                Section("Dự tính lịch đóng lãi") {
                    Button {
                        Haptics.light()
                        Task { await loadPreview() }
                    } label: {
                        Label("Xem trước lịch đóng lãi dự kiến", systemImage: "calendar.badge.checkmark")
                            .font(.subheadline.weight(.semibold))
                    }
                    if let p = preview, p.ok {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Ngày hẹn trả")
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(p.han ?? "")
                                    .fontWeight(.semibold)
                            }
                            HStack {
                                Text("Tổng lãi dự kiến")
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(Fmt.vnd(p.tong_lai ?? 0))
                                    .fontWeight(.bold)
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.brandEmerald)
                            }
                            HStack {
                                Text("Tổng gốc + lãi")
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(Fmt.vnd(p.tong_phai_tra ?? 0))
                                    .fontWeight(.bold)
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.brandRose)
                            }
                            if p.vuot_tran == true {
                                Text("Cảnh báo: Lãi suất ≈ \(String(format: "%.1f", p.lai_nam ?? 0))%/năm vượt trần 20%/năm (Đ.468 BLDS 2015).")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.brandRose)
                                    .padding(8)
                                    .background(AppTheme.brandRose.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                            }
                        }
                        .font(.subheadline)
                    }
                }
            }
            .navigationTitle(loaiHD == "CAMDO" ? "Tạo HĐ Cầm đồ" : "Tạo HĐ Vay tiền")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tạo HĐ") {
                        Haptics.medium()
                        Task { await save() }
                    }
                    .fontWeight(.bold)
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
            Haptics.success()
        } catch {
            errorMsg = error.localizedDescription
            Haptics.error()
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
            Haptics.success()
            onSaved()
            dismiss()
        } catch {
            Haptics.error()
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
                    Text(errorMsg)
                        .foregroundStyle(AppTheme.brandRose)
                        .font(.footnote)
                }
                if items.isEmpty {
                    EmptyStateBox(icon: "trash", message: "Thùng rác đang trống.")
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(items) { r in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(r.ma_hop_dong)
                                    .font(.headline.weight(.bold))
                                    .foregroundStyle(AppTheme.brandBlue)
                                Spacer()
                                Text(Fmt.vnd(r.so_tien_vay))
                                    .font(.subheadline.weight(.bold))
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.brandRose)
                            }
                            Text("\(r.ten_kh) · \(r.so_giao_dich) giao dịch")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("Xóa lúc \(r.ngay_xoa) bởi \(r.nguoi_xoa)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            HStack(spacing: 10) {
                                Button {
                                    Haptics.medium()
                                    Task { await restore(r.ma_rac) }
                                } label: {
                                    Label("Khôi phục", systemImage: "arrow.uturn.backward")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(AppTheme.brandEmerald)

                                Button(role: .destructive) {
                                    Haptics.medium()
                                    Task { await purge(r.ma_rac) }
                                } label: {
                                    Label("Xóa vĩnh viễn", systemImage: "xmark.bin")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered)
                            }
                            .font(.caption.weight(.semibold))
                            .padding(.top, 2)
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Thùng rác (\(items.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
    }

    private func restore(_ maRac: Int) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/hopdong/rac/\(maRac)/restore", method: "POST")
            Haptics.success()
            onChanged()
            dismiss()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }

    private func purge(_ maRac: Int) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/hopdong/rac/\(maRac)", method: "DELETE")
            Haptics.success()
            onChanged()
            dismiss()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}
