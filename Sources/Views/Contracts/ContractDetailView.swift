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
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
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
                    .onChange(of: tab) { _ in Haptics.light() }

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
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Đang tải chi tiết hợp đồng...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 60)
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
                        Haptics.medium()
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
                ToastBanner(message: toastMsg)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .refreshable { await loadDetail() }
        .task { await loadDetail() }
    }

    private func headerCard(_ d: ContractDetailResponse) -> some View {
        let st = Fmt.statusLabel(d.hd.trang_thai)
        return VStack(spacing: 14) {
            ZStack(alignment: .topTrailing) {
                AppTheme.heroGradient
                Circle()
                    .fill(.white.opacity(0.08))
                    .frame(width: 140, height: 140)
                    .offset(x: 45, y: -45)

                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(d.hd.ho_ten)
                                .font(.title3.weight(.bold))
                                .foregroundStyle(.white)
                            Text("\(d.hd.dien_thoai.isEmpty ? "Chưa có SĐT" : d.hd.dien_thoai) · CCCD: \(d.hd.cccd.isEmpty ? "—" : d.hd.cccd)")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.82))
                        }
                        Spacer()
                        Text(st.0)
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .foregroundStyle(.white)
                            .background(.white.opacity(0.2), in: Capsule())
                    }

                    if let uy = d.hd.uy_tin {
                        HStack(spacing: 6) {
                            Image(systemName: "star.fill")
                                .font(.caption2)
                            Text("Uy tín: \(uy.hang) (\(uy.diem)/100)")
                                .font(.caption2.weight(.bold))
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .foregroundStyle(.white)
                        .background(.white.opacity(0.16), in: Capsule())
                    }

                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Dư nợ gốc hiện tại")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.75))
                            Text(Fmt.vnd(d.hd.du_no))
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                                .minimumScaleFactor(0.72)
                                .lineLimit(1)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("Lãi tạm tính hôm nay")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.75))
                            Text(Fmt.vnd(d.tk.lai_hom_nay))
                                .font(.headline.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(Color(red: 0.56, green: 0.98, blue: 0.78))
                        }
                    }

                    if d.hd.trang_thai == "DANG_VAY" {
                        HStack {
                            Text("Tất toán hôm nay")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.white.opacity(0.82))
                            Spacer()
                            Text(Fmt.vnd(d.tk.tat_toan_hom_nay))
                                .font(.subheadline.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .padding(18)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: AppTheme.brandIndigo.opacity(0.28), radius: 14, x: 0, y: 6)

            VStack(spacing: 10) {
                HStack {
                    Label(d.hd.goi_lai, systemImage: "percent")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Label("Hẹn trả: \(d.hd.ngay_hen_tra)", systemImage: "calendar")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                }

                if !d.hd.dien_thoai.isEmpty {
                    HStack(spacing: 10) {
                        Button {
                            Haptics.light()
                            Fmt.callPhone(d.hd.dien_thoai)
                        } label: {
                            Label("Gọi điện", systemImage: "phone.fill")
                                .font(.caption.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                                .foregroundStyle(AppTheme.brandEmerald)
                                .background(AppTheme.brandEmerald.opacity(0.13), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            Haptics.light()
                            Fmt.openZalo(d.hd.dien_thoai)
                        } label: {
                            Label("Zalo", systemImage: "message.fill")
                                .font(.caption.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                                .foregroundStyle(AppTheme.brandBlue)
                                .background(AppTheme.brandBlue.opacity(0.13), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(14)
            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(AppTheme.hairline, lineWidth: 1)
            )
        }
    }

    private func operationsBar(_ d: ContractDetailResponse) -> some View {
        let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
        return LazyVGrid(columns: cols, spacing: 8) {
            QuickActionTile(title: "Lãi lẻ", icon: "dollarsign.circle.fill", tint: AppTheme.brandEmerald) { activeOp = "lai_le" }
            QuickActionTile(title: "Trả bớt", icon: "arrow.down.circle.fill", tint: AppTheme.brandBlue) { activeOp = "tra_bot" }
            QuickActionTile(title: "Vay thêm", icon: "plus.circle.fill", tint: AppTheme.brandAmber) { activeOp = "vay_them" }
            QuickActionTile(title: "Gia hạn", icon: "calendar.badge.plus", tint: .cyan) { activeOp = "gia_han" }
            QuickActionTile(
                title: d.hd.loai_hd == "CAMDO" ? "Chuộc đồ" : "Tất toán",
                icon: "checkmark.seal.fill",
                tint: AppTheme.brandRose
            ) { activeOp = "tat_toan" }
            if d.hd.loai_hd == "CAMDO" {
                QuickActionTile(title: "Thanh lý", icon: "hammer.fill", tint: .purple) { showLiquidate = true }
            }
        }
    }

    private func scheduleSection(_ d: ContractDetailResponse) -> some View {
        VStack(spacing: 10) {
            ForEach(d.lich) { k in
                let isNext = d.hd.trang_thai == "DANG_VAY" && k.ma_ky == d.tk.ky_tiep_id
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(k.loai_ky == "DINH_KY" ? "Kỳ \(k.ky_thu)" : k.loai_ky)
                            .font(.subheadline.weight(.bold))
                        Text("\(k.tu_ngay) → \(k.den_han)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        if k.trang_thai == "DA_DONG" {
                            PillBadge(text: "Đã đóng", color: AppTheme.brandEmerald)
                        } else if k.qua_han {
                            PillBadge(text: "Quá hạn", color: AppTheme.brandRose)
                        } else {
                            PillBadge(text: "Chưa đóng", color: .secondary)
                        }
                    }

                    HStack {
                        Text("Gốc: \(Fmt.vnd(k.tien_goc)) · Lãi: \(Fmt.vnd(k.tien_lai))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(Fmt.vnd(k.trang_thai == "CHUA_DONG" ? k.con_thieu : k.tong_tien))
                            .font(.subheadline.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(k.trang_thai == "DA_DONG" ? AppTheme.brandEmerald : AppTheme.brandRose)
                    }

                    if !k.cong_thuc.isEmpty {
                        Text(k.cong_thuc)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    if isNext && auth.hasPermission("hopdong_thu") {
                        HStack(spacing: 8) {
                            TextField("Phí phạt (nếu có)", text: $payPenaltyText)
                                .keyboardType(.numberPad)
                                .font(.caption.monospacedDigit())
                                .padding(.horizontal, 10)
                                .frame(height: 38)
                                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .onChange(of: payPenaltyText) { v in
                                    let f = Fmt.formatInputMoney(v)
                                    if f != v { payPenaltyText = f }
                                }

                            Button {
                                Haptics.medium()
                                Task { await collectInstallment(k.ma_ky) }
                            } label: {
                                Label("Thu ngay", systemImage: "checkmark.circle.fill")
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 14)
                                    .frame(height: 38)
                                    .foregroundStyle(.white)
                                    .background(AppTheme.emeraldGradient, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(14)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(isNext ? AppTheme.brandBlue.opacity(0.45) : AppTheme.hairline, lineWidth: isNext ? 1.5 : 1)
                )
            }
        }
    }

    private func transactionsSection(_ d: ContractDetailResponse) -> some View {
        VStack(spacing: 10) {
            if d.giao_dich.isEmpty {
                EmptyStateBox(icon: "receipt", message: "Chưa có giao dịch nào.")
            } else {
                ForEach(d.giao_dich) { gd in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(gd.ten_loai)
                                .font(.subheadline.weight(.bold))
                            Spacer()
                            Text(gd.ngay)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        HStack {
                            if gd.thu > 0 {
                                Text("Thu: \(Fmt.vnd(gd.thu))")
                                    .foregroundStyle(AppTheme.brandEmerald)
                                    .fontWeight(.bold)
                                    .monospacedDigit()
                            }
                            if gd.chi > 0 {
                                Text("Chi: \(Fmt.vnd(gd.chi))")
                                    .foregroundStyle(AppTheme.brandRose)
                                    .fontWeight(.bold)
                                    .monospacedDigit()
                            }
                            Spacer()
                            Text("Dư nợ: \(Fmt.vnd(gd.du_no_sau))")
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        .font(.subheadline)

                        if !gd.ghi_chu.isEmpty {
                            Text(gd.ghi_chu)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        if !gd.link_phieu.isEmpty {
                            Button {
                                Haptics.success()
                                let full = auth.normalizedBaseURL() + gd.link_phieu
                                UIPasteboard.general.string = full
                                showToast("Đã chép link hóa đơn ký số")
                            } label: {
                                Label("Chép link hóa đơn bảo mật", systemImage: "link")
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .foregroundStyle(AppTheme.brandBlue)
                                    .background(AppTheme.brandBlue.opacity(0.12), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(14)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(AppTheme.hairline, lineWidth: 1)
                    )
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
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(ts.ten)
                                .font(.subheadline.weight(.bold))
                            Spacer()
                            PillBadge(
                                text: ts.trang_thai == "DANG_GIU" ? "Đang giữ" : (ts.trang_thai == "DA_TRA" ? "Đã trả" : "Đã thanh lý"),
                                color: ts.trang_thai == "DANG_GIU" ? AppTheme.brandAmber : AppTheme.brandEmerald
                            )
                        }
                        Text("Định giá: \(Fmt.vnd(ts.gia_tri)) · Seri: \(ts.seri.isEmpty ? "—" : ts.seri)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if !ts.mo_ta.isEmpty {
                            Text(ts.mo_ta)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(14)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(AppTheme.hairline, lineWidth: 1)
                    )
                }
            }
        }
    }

    private func remindersSection(_ d: ContractDetailResponse) -> some View {
        VStack(spacing: 10) {
            if auth.hasPermission("hopdong_thu") {
                Button {
                    Haptics.light()
                    showAddReminder = true
                } label: {
                    Label("Thêm ghi chú nhắc nợ / hẹn trả", systemImage: "plus.bubble.fill")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .foregroundStyle(.white)
                        .background(AppTheme.primaryGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            if d.nhac_no.isEmpty {
                EmptyStateBox(icon: "bubble.left.and.bubble.right", message: "Chưa có lịch sử nhắc nợ.")
            } else {
                ForEach(d.nhac_no) { nn in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            PillBadge(text: nn.kenh, color: AppTheme.brandBlue)
                            if !nn.ngay_hen_moi.isEmpty {
                                PillBadge(text: "Hẹn: \(nn.ngay_hen_moi)", color: AppTheme.brandAmber)
                            }
                            Spacer()
                            if auth.hasPermission("hopdong_thu") {
                                Button(role: .destructive) {
                                    Haptics.medium()
                                    Task { await deleteReminder(nn.ma_nn) }
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption)
                                        .frame(width: 28, height: 28)
                                        .background(AppTheme.brandRose.opacity(0.1), in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        Text(nn.noi_dung)
                            .font(.subheadline)
                        Text("\(nn.ngay_tao) · bởi \(nn.nguoi_tao)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(AppTheme.hairline, lineWidth: 1)
                    )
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
            Haptics.success()
            showToast(res.msg ?? "Đã thu kỳ lãi thành công")
            await loadDetail()
            onChanged()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }

    private func deleteReminder(_ maNN: Int) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/hopdong/\(maHD)/nhac_no/\(maNN)", method: "DELETE")
            Haptics.success()
            await loadDetail()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }

    private func deleteContract() async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/hopdong/\(maHD)", method: "DELETE")
            Haptics.success()
            onChanged()
            dismiss()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }

    private func showToast(_ text: String) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            toastMsg = text
        }
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            withAnimation(.easeOut(duration: 0.25)) {
                toastMsg = ""
            }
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
                    Text(errorMsg)
                        .foregroundStyle(AppTheme.brandRose)
                        .font(.footnote)
                }
                Section("Thông tin nghiệp vụ") {
                    if loai == "gia_han" {
                        HStack {
                            TextField("Gia hạn thêm", text: $extCount)
                                .keyboardType(.numberPad)
                            Picker("Đơn vị", selection: $extUnit) {
                                Text("Ngày").tag("NGAY")
                                Text("Tuần").tag("TUAN")
                                Text("Tháng").tag("THANG")
                                Text("Năm").tag("NAM")
                            }
                            .labelsHidden()
                        }
                    } else {
                        DatePicker("Ngày giao dịch", selection: $date, displayedComponents: .date)
                        if loai != "tat_toan" {
                            TextField("Số tiền (VNĐ)", text: $amountText)
                                .keyboardType(.numberPad)
                                .font(.headline.monospacedDigit())
                                .onChange(of: amountText) { v in
                                    let f = Fmt.formatInputMoney(v)
                                    if f != v { amountText = f }
                                }
                        } else {
                            TextField("Miễn giảm lãi (nếu có)", text: $discountText)
                                .keyboardType(.numberPad)
                                .font(.headline.monospacedDigit())
                                .onChange(of: discountText) { v in
                                    let f = Fmt.formatInputMoney(v)
                                    if f != v { discountText = f }
                                }
                        }
                    }
                    TextField("Ghi chú", text: $note)
                }

                Section("Tạm tính") {
                    Button {
                        Haptics.light()
                        Task { await loadPreview() }
                    } label: {
                        Label("Tính số tiền tạm tính", systemImage: "function")
                            .font(.subheadline.weight(.semibold))
                    }
                    if let p = preview, p.ok {
                        if loai == "gia_han" {
                            Text("Hẹn cũ: \(p.han_cu ?? "") → Hẹn mới: \(p.han_moi ?? "")")
                                .fontWeight(.semibold)
                        } else {
                            if let lai = p.lai_thu {
                                Text("Lãi thu: \(Fmt.vnd(lai))")
                                    .monospacedDigit()
                            }
                            if let thu = p.tong_thu, thu > 0 {
                                Text("Tổng khách nộp: \(Fmt.vnd(thu))")
                                    .fontWeight(.bold)
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.brandEmerald)
                            }
                            if let chi = p.tien_chi, chi > 0 {
                                Text("Chi cho khách: \(Fmt.vnd(chi))")
                                    .fontWeight(.bold)
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.brandBlue)
                            }
                            if let moi = p.goc_moi {
                                Text("Dư nợ gốc mới: \(Fmt.vnd(moi))")
                                    .fontWeight(.semibold)
                                    .monospacedDigit()
                            }
                        }
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xác nhận") {
                        Haptics.medium()
                        Task { await submit() }
                    }
                    .fontWeight(.bold)
                    .disabled(isSaving)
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
            Haptics.success()
        } catch {
            errorMsg = error.localizedDescription
            Haptics.error()
        }
    }

    private func submit() async {
        isSaving = true
        errorMsg = ""
        defer { isSaving = false }
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/hopdong/\(maHD)/nghiep_vu", method: "POST", body: buildBody())
            Haptics.success()
            onDone()
            dismiss()
        } catch {
            Haptics.error()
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
                if !errorMsg.isEmpty {
                    Text(errorMsg)
                        .foregroundStyle(AppTheme.brandRose)
                        .font(.footnote)
                }
                Section("Thông tin thanh lý") {
                    DatePicker("Ngày thanh lý", selection: $date, displayedComponents: .date)
                    TextField("Số tiền thu được (VNĐ)", text: $priceText)
                        .keyboardType(.numberPad)
                        .font(.headline.monospacedDigit())
                        .onChange(of: priceText) { v in
                            let f = Fmt.formatInputMoney(v)
                            if f != v { priceText = f }
                        }
                    TextField("Ghi chú", text: $note)
                }
            }
            .navigationTitle("Thanh lý tài sản")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xác nhận") {
                        Haptics.medium()
                        Task { await submit() }
                    }
                    .fontWeight(.bold)
                    .disabled(isSaving || priceText.isEmpty)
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
            Haptics.success()
            onDone()
            dismiss()
        } catch {
            Haptics.error()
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
                if !errorMsg.isEmpty {
                    Text(errorMsg)
                        .foregroundStyle(AppTheme.brandRose)
                        .font(.footnote)
                }
                Section("Nội dung nhắc nợ") {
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
            }
            .navigationTitle("Ghi nhận nhắc nợ")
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
                    .disabled(isSaving || content.isEmpty)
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
            Haptics.success()
            onDone()
            dismiss()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}
