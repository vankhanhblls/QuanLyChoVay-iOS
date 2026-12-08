import SwiftUI

struct ContractDetailView: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let maHD: Int
    let onChanged: () -> Void

    @State private var detail: ContractDetailResponse?
    @State private var isLoading = false
    @State private var errorMsg = ""
    @State private var tab = 0
    @State private var activeOp: String?
    @State private var showLiquidate = false
    @State private var showAddReminder = false
    @State private var confirmDelete = false
    @State private var payPenaltyText = ""
    @State private var toastMsg = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if !errorMsg.isEmpty {
                    Text(errorMsg).foregroundStyle(.red).font(.footnote)
                        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                }

                if let d = detail {
                    headerCard(d)

                    if d.hd.trang_thai == "DANG_VAY" && auth.hasPermission("hopdong_thu") {
                        operationsBar(d)
                    }

                    Picker("Mục", selection: $tab) {
                        Text("Lịch thu").tag(0)
                        Text("Giao dịch").tag(1)
                        if d.hd.loai_hd == "CAMDO" { Text("Tài sản").tag(2) }
                        Text("Nhắc nợ").tag(3)
                    }
                    .pickerStyle(.segmented)

                    if tab == 0 {
                        scheduleSection(d)
                    } else if tab == 1 {
                        transactionsSection(d)
                    } else if tab == 2 {
                        collateralSection(d)
                    } else {
                        remindersSection(d)
                    }
                } else if isLoading {
                    ProgressView("Đang tải chi tiết hợp đồng...").padding(.top, 60)
                }
            }
            .padding(16)
        }
        .background(AppTheme.groupedBg)
        .navigationTitle(detail?.hd.ma_hop_dong ?? "Chi tiết HĐ")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if auth.hasPermission("hopdong_xoa") {
                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: {
                        Image(systemName: "trash")
                    }
                }
            }
        }
        .confirmationDialog("Chuyển hợp đồng này vào Thùng rác?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Chuyển vào thùng rác", role: .destructive) {
                Task { await deleteContract() }
            }
        }
        .sheet(item: Binding(get: { activeOp.map { OpIdent(id: $0) } }, set: { activeOp = $0?.id })) { op in
            OperationSheet(maHD: maHD, loai: op.id) {
                Task {
                    await loadDetail()
                    onChanged()
                }
            }
        }
        .sheet(isPresented: $showLiquidate) {
            LiquidateSheet(maHD: maHD) {
                Task {
                    await loadDetail()
                    onChanged()
                }
            }
        }
        .sheet(isPresented: $showAddReminder) {
            AddReminderSheet(maHD: maHD) {
                Task { await loadDetail() }
            }
        }
        .overlay(alignment: .bottom) {
            if !toastMsg.isEmpty {
                Text(toastMsg).font(.footnote.weight(.semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Color.black.opacity(0.82), in: Capsule())
                    .padding(.bottom, 16)
            }
        }
        .refreshable { await loadDetail() }
        .task { await loadDetail() }
    }

    private func headerCard(_ d: ContractDetailResponse) -> some View {
        let st = Fmt.statusLabel(d.hd.trang_thai)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(d.hd.ho_ten).font(.title3.weight(.bold))
                    Text("\(d.hd.dien_thoai) · CCCD: \(d.hd.cccd)").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                PillBadge(text: st.0, color: st.1)
            }
            if let uy = d.hd.uy_tin {
                PillBadge(text: "Uy tín: \(uy.hang) (\(uy.diem)/100)", color: Fmt.colorFromBootstrap(uy.mau))
            }
            Divider()
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dư nợ gốc hiện tại").font(.caption).foregroundStyle(.secondary)
                    Text(Fmt.vnd(d.hd.du_no)).font(.title3.weight(.bold)).foregroundStyle(.red)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Lãi tạm tính hôm nay").font(.caption).foregroundStyle(.secondary)
                    Text(Fmt.vnd(d.tk.lai_hom_nay)).font(.headline.weight(.bold)).foregroundStyle(.green)
                }
            }
            HStack {
                Text("Gói: \(d.hd.goi_lai)").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text("Hẹn trả: \(d.hd.ngay_hen_tra)").font(.caption.weight(.semibold))
            }
            if d.hd.trang_thai == "DANG_VAY" {
                HStack {
                    Text("Tất toán hôm nay:").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Text(Fmt.vnd(d.tk.tat_toan_hom_nay)).font(.subheadline.weight(.bold)).foregroundStyle(.blue)
                }
            }
            if !d.hd.dien_thoai.isEmpty {
                HStack(spacing: 10) {
                    Button { Fmt.callPhone(d.hd.dien_thoai) } label: {
                        Label("Gọi điện", systemImage: "phone.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered).tint(.green)
                    Button { Fmt.openZalo(d.hd.dien_thoai) } label: {
                        Label("Zalo", systemImage: "message.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered).tint(.blue)
                }
                .font(.caption.weight(.semibold))
            }
        }
        .padding(16)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func operationsBar(_ d: ContractDetailResponse) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                opBtn("Đóng lãi lẻ", "dollarsign.circle.fill", .green) { activeOp = "lai_le" }
                opBtn("Trả bớt gốc", "arrow.down.circle.fill", .blue) { activeOp = "tra_bot" }
                opBtn("Vay thêm", "plus.circle.fill", .orange) { activeOp = "vay_them" }
                opBtn("Gia hạn", "calendar.badge.plus", .cyan) { activeOp = "gia_han" }
                opBtn(d.hd.loai_hd == "CAMDO" ? "Chuộc đồ" : "Tất toán", "checkmark.seal.fill", .red) { activeOp = "tat_toan" }
                if d.hd.loai_hd == "CAMDO" {
                    opBtn("Thanh lý", "hammer.fill", .primary) { showLiquidate = true }
                }
            }
        }
    }

    private func opBtn(_ title: String, _ icon: String, _ color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .foregroundStyle(color)
                .background(color.opacity(0.13), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func scheduleSection(_ d: ContractDetailResponse) -> some View {
        VStack(spacing: 10) {
            ForEach(d.lich) { k in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(k.loai_ky == "DINH_KY" ? "Kỳ \(k.ky_thu)" : k.loai_ky)
                            .font(.subheadline.weight(.bold))
                        Text("\(k.tu_ngay) → \(k.den_han)").font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        if k.trang_thai == "DA_DONG" {
                            PillBadge(text: "Đã đóng", color: .green)
                        } else if k.qua_han {
                            PillBadge(text: "Quá hạn", color: .red)
                        } else {
                            PillBadge(text: "Chưa đóng", color: .secondary)
                        }
                    }
                    HStack {
                        Text("Gốc: \(Fmt.vnd(k.tien_goc)) · Lãi: \(Fmt.vnd(k.tien_lai))")
                            .font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Text(Fmt.vnd(k.trang_thai == "CHUA_DONG" ? k.con_thieu : k.tong_tien))
                            .font(.subheadline.weight(.bold)).foregroundStyle(.red)
                    }
                    if !k.cong_thuc.isEmpty {
                        Text(k.cong_thuc).font(.caption2).foregroundStyle(.secondary)
                    }
                    if d.hd.trang_thai == "DANG_VAY" && k.ma_ky == d.tk.ky_tiep_id && auth.hasPermission("hopdong_thu") {
                        HStack(spacing: 8) {
                            TextField("Phí phạt (nếu có)", text: $payPenaltyText)
                                .keyboardType(.numberPad)
                                .font(.caption)
                                .padding(8)
                                .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 8))
                                .onChange(of: payPenaltyText) { v in
                                    let f = Fmt.formatInputMoney(v)
                                    if f != v { payPenaltyText = f }
                                }
                            Button {
                                Task { await collectInstallment(k.ma_ky) }
                            } label: {
                                Label("Thu ngay", systemImage: "checkmark.circle.fill")
                                    .font(.caption.weight(.bold))
                            }
                            .buttonStyle(.borderedProminent).tint(.green)
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(14)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private func transactionsSection(_ d: ContractDetailResponse) -> some View {
        VStack(spacing: 10) {
            if d.giao_dich.isEmpty {
                EmptyStateBox(icon: "receipt", message: "Chưa có giao dịch nào.")
            } else {
                ForEach(d.giao_dich) { gd in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(gd.ten_loai).font(.subheadline.weight(.bold))
                            Spacer()
                            Text(gd.ngay).font(.caption).foregroundStyle(.secondary)
                        }
                        HStack {
                            if gd.thu > 0 { Text("Thu: \(Fmt.vnd(gd.thu))").foregroundStyle(.green).fontWeight(.semibold) }
                            if gd.chi > 0 { Text("Chi: \(Fmt.vnd(gd.chi))").foregroundStyle(.red).fontWeight(.semibold) }
                            Spacer()
                            Text("Dư nợ: \(Fmt.vnd(gd.du_no_sau))").font(.caption).foregroundStyle(.secondary)
                        }
                        .font(.subheadline)
                        if !gd.ghi_chu.isEmpty {
                            Text(gd.ghi_chu).font(.caption).foregroundStyle(.secondary)
                        }
                        if !gd.link_phieu.isEmpty {
                            Button {
                                let full = auth.normalizedBaseURL() + gd.link_phieu
                                UIPasteboard.general.string = full
                                showToast("Đã chép link hóa đơn ký số")
                            } label: {
                                Label("Chép link hóa đơn bảo mật", systemImage: "link")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .padding(14)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }

    private func collateralSection(_ d: ContractDetailResponse) -> some View {
        VStack(spacing: 10) {
            if d.tai_san.isEmpty {
                EmptyStateBox(icon: "shippingbox", message: "Không có tài sản cầm cố.")
            } else {
                ForEach(d.tai_san) { ts in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(ts.ten).font(.subheadline.weight(.bold))
                            Spacer()
                            PillBadge(text: ts.trang_thai == "DANG_GIU" ? "Đang giữ" : (ts.trang_thai == "DA_TRA" ? "Đã trả" : "Đã thanh lý"),
                                      color: ts.trang_thai == "DANG_GIU" ? .orange : .green)
                        }
                        Text("Định giá: \(Fmt.vnd(ts.gia_tri)) · Seri: \(ts.seri.isEmpty ? "—" : ts.seri)")
                            .font(.caption).foregroundStyle(.secondary)
                        if !ts.mo_ta.isEmpty { Text(ts.mo_ta).font(.caption2).foregroundStyle(.secondary) }
                    }
                    .padding(14)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }

    private func remindersSection(_ d: ContractDetailResponse) -> some View {
        VStack(spacing: 10) {
            if auth.hasPermission("hopdong_thu") {
                Button {
                    showAddReminder = true
                } label: {
                    Label("Thêm ghi chú nhắc nợ / hẹn trả", systemImage: "plus.bubble.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            if d.nhac_no.isEmpty {
                EmptyStateBox(icon: "bubble.left.and.bubble.right", message: "Chưa có lịch sử nhắc nợ.")
            } else {
                ForEach(d.nhac_no) { nn in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            PillBadge(text: nn.kenh, color: .blue)
                            if !nn.ngay_hen_moi.isEmpty {
                                PillBadge(text: "Hẹn: \(nn.ngay_hen_moi)", color: .orange)
                            }
                            Spacer()
                            if auth.hasPermission("hopdong_thu") {
                                Button(role: .destructive) {
                                    Task { await deleteReminder(nn.ma_nn) }
                                } label: {
                                    Image(systemName: "trash").font(.caption)
                                }
                            }
                        }
                        Text(nn.noi_dung).font(.subheadline)
                        Text("\(nn.ngay_tao) · bởi \(nn.nguoi_tao)").font(.caption2).foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }

    private func loadDetail() async {
        isLoading = true
        errorMsg = ""
        defer { isLoading = false }
        do {
            detail = try await auth.request("/api/mobile/hopdong/\(maHD)")
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func collectInstallment(_ maKy: Int) async {
        do {
            let body: [String: Any] = [
                "ma_ky": maKy,
                "ngay_thu": Fmt.isoDate(Date()),
                "phi_phat": Fmt.digitsOnly(payPenaltyText)
            ]
            let res: SimpleResponse = try await auth.request("/api/mobile/hopdong/\(maHD)/thu_ky", method: "POST", body: body)
            payPenaltyText = ""
            showToast(res.msg ?? "Đã thu kỳ lãi thành công")
            await loadDetail()
            onChanged()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func deleteReminder(_ maNN: Int) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/hopdong/\(maHD)/nhac_no/\(maNN)", method: "DELETE")
            await loadDetail()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func deleteContract() async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/hopdong/\(maHD)", method: "DELETE")
            onChanged()
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func showToast(_ text: String) {
        withAnimation { toastMsg = text }
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            withAnimation { toastMsg = "" }
        }
    }
}

private struct OpIdent: Identifiable { let id: String }

struct OperationSheet: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let maHD: Int
    let loai: String
    let onDone: () -> Void

    @State private var date = Date()
    @State private var amountText = ""
    @State private var discountText = ""
    @State private var extCount = "1"
    @State private var extUnit = "THANG"
    @State private var note = ""
    @State private var preview: OperationPreviewResponse?
    @State private var isSaving = false
    @State private var errorMsg = ""

    private var title: String {
        switch loai {
        case "lai_le": return "Đóng lãi lẻ"
        case "tra_bot": return "Trả bớt gốc"
        case "vay_them": return "Vay thêm"
        case "gia_han": return "Gia hạn hợp đồng"
        case "tat_toan": return "Tất toán hợp đồng"
        default: return "Nghiệp vụ"
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                if !errorMsg.isEmpty {
                    Text(errorMsg).foregroundStyle(.red).font(.footnote)
                }
                if loai == "gia_han" {
                    HStack {
                        TextField("Gia hạn thêm", text: $extCount).keyboardType(.numberPad)
                        Picker("Đơn vị", selection: $extUnit) {
                            Text("Ngày").tag("NGAY")
                            Text("Tuần").tag("TUAN")
                            Text("Tháng").tag("THANG")
                            Text("Năm").tag("NAM")
                        }.labelsHidden()
                    }
                } else {
                    DatePicker("Ngày giao dịch", selection: $date, displayedComponents: .date)
                    if loai != "tat_toan" {
                        TextField("Số tiền (VNĐ)", text: $amountText)
                            .keyboardType(.numberPad)
                            .onChange(of: amountText) { v in
                                let f = Fmt.formatInputMoney(v)
                                if f != v { amountText = f }
                            }
                    } else {
                        TextField("Miễn giảm lãi (nếu có)", text: $discountText)
                            .keyboardType(.numberPad)
                            .onChange(of: discountText) { v in
                                let f = Fmt.formatInputMoney(v)
                                if f != v { discountText = f }
                            }
                    }
                }
                TextField("Ghi chú", text: $note)

                Section {
                    Button("Tính số tiền tạm tính") { Task { await loadPreview() } }
                    if let p = preview, p.ok {
                        if loai == "gia_han" {
                            Text("Hẹn cũ: \(p.han_cu ?? "") → Hẹn mới: \(p.han_moi ?? "")").fontWeight(.semibold)
                        } else {
                            if let lai = p.lai_thu { Text("Lãi thu: \(Fmt.vnd(lai))") }
                            if let thu = p.tong_thu, thu > 0 { Text("Tổng khách nộp: \(Fmt.vnd(thu))").fontWeight(.bold).foregroundStyle(.green) }
                            if let chi = p.tien_chi, chi > 0 { Text("Chi cho khách: \(Fmt.vnd(chi))").fontWeight(.bold).foregroundStyle(.blue) }
                            if let moi = p.goc_moi { Text("Dư nợ gốc mới: \(Fmt.vnd(moi))").fontWeight(.semibold) }
                        }
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xác nhận") { Task { await submit() } }.disabled(isSaving)
                }
            }
        }
    }

    private func buildBody() -> [String: Any] {
        [
            "loai": loai,
            "ngay": Fmt.isoDate(date),
            "so_tien": Fmt.digitsOnly(amountText),
            "giam_tru": Fmt.digitsOnly(discountText),
            "so_gia_han": Int(extCount) ?? 1,
            "dv_gia_han": extUnit,
            "ghi_chu": note
        ]
    }

    private func loadPreview() async {
        errorMsg = ""
        do {
            preview = try await auth.request("/api/mobile/hopdong/\(maHD)/preview", method: "POST", body: buildBody())
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func submit() async {
        isSaving = true
        errorMsg = ""
        defer { isSaving = false }
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/hopdong/\(maHD)/nghiep_vu", method: "POST", body: buildBody())
            onDone()
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}

struct LiquidateSheet: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let maHD: Int
    let onDone: () -> Void

    @State private var date = Date()
    @State private var priceText = ""
    @State private var note = ""
    @State private var errorMsg = ""
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            Form {
                if !errorMsg.isEmpty { Text(errorMsg).foregroundStyle(.red).font(.footnote) }
                DatePicker("Ngày thanh lý", selection: $date, displayedComponents: .date)
                TextField("Số tiền thu được (VNĐ)", text: $priceText)
                    .keyboardType(.numberPad)
                    .onChange(of: priceText) { v in
                        let f = Fmt.formatInputMoney(v)
                        if f != v { priceText = f }
                    }
                TextField("Ghi chú", text: $note)
            }
            .navigationTitle("Thanh lý tài sản")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xác nhận") { Task { await submit() } }.disabled(isSaving || priceText.isEmpty)
                }
            }
        }
    }

    private func submit() async {
        isSaving = true
        errorMsg = ""
        defer { isSaving = false }
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/hopdong/\(maHD)/thanh_ly", method: "POST", body: [
                "ngay": Fmt.isoDate(date),
                "gia_ban": Fmt.digitsOnly(priceText),
                "ghi_chu": note
            ])
            onDone()
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}

struct AddReminderSheet: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let maHD: Int
    let onDone: () -> Void

    @State private var channel = "Gọi điện"
    @State private var hasPromiseDate = false
    @State private var promiseDate = Date()
    @State private var content = ""
    @State private var errorMsg = ""
    @State private var isSaving = false

    private let channels = ["Gọi điện", "Zalo", "SMS", "Gặp trực tiếp"]

    var body: some View {
        NavigationStack {
            Form {
                if !errorMsg.isEmpty { Text(errorMsg).foregroundStyle(.red).font(.footnote) }
                Picker("Kênh liên hệ", selection: $channel) {
                    ForEach(channels, id: \.self) { Text($0).tag($0) }
                }
                Toggle("Khách có ngày hẹn trả mới", isOn: $hasPromiseDate)
                if hasPromiseDate {
                    DatePicker("Ngày hẹn mới", selection: $promiseDate, displayedComponents: .date)
                }
                TextField("Nội dung trao đổi / phản hồi...", text: $content, axis: .vertical)
                    .lineLimit(3...6)
            }
            .navigationTitle("Ghi nhận nhắc nợ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") { Task { await save() } }.disabled(isSaving || content.isEmpty)
                }
            }
        }
    }

    private func save() async {
        isSaving = true
        errorMsg = ""
        defer { isSaving = false }
        var body: [String: Any] = ["kenh": channel, "noi_dung": content]
        if hasPromiseDate { body["ngay_hen_moi"] = Fmt.isoDate(promiseDate) }
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/hopdong/\(maHD)/nhac_no", method: "POST", body: body)
            onDone()
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
