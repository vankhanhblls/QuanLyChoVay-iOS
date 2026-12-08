import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var data: DashboardResponse?
    @State private var isLoading = false
    @State private var errorMsg = ""
    @State private var showAddExpense = false
    @State private var toastMsg = ""

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if auth.defaultPasswordWarning {
                        HStack(spacing: 10) {
                            Image(systemName: "shield.lefthalf.filled.trianglebadge.exclamationmark")
                                .foregroundStyle(.white)
                            Text("Bạn đang dùng mật khẩu mặc định admin/admin. Hãy đổi ngay trong mục Mở rộng.")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                            Spacer()
                        }
                        .padding(12)
                        .background(Color.red, in: RoundedRectangle(cornerRadius: 14))
                    }

                    if !errorMsg.isEmpty {
                        Text(errorMsg)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                    }

                    if let d = data {
                        heroBalanceCard(d)

                        LazyVGrid(columns: columns, spacing: 12) {
                            MetricCard(
                                title: "Lãi + phí tháng",
                                value: Fmt.shortVND(d.kpi.lai_thang + d.kpi.phi_thang),
                                subtitle: "Lợi nhuận: \(Fmt.shortVND(d.kpi.loi_nhuan))",
                                icon: "chart.line.uptrend.xyaxis",
                                tint: .green
                            )
                            MetricCard(
                                title: "Tồn quỹ tiền mặt",
                                value: Fmt.shortVND(d.kpi.ton_quy),
                                subtitle: "Đồng bộ sổ quỹ",
                                icon: "wallet.pass.fill",
                                tint: .blue
                            )
                            MetricCard(
                                title: "Nợ quá hạn",
                                value: Fmt.shortVND(d.kpi.tong_thieu),
                                subtitle: "\(d.kpi.so_hd_qua_han) HĐ · Nợ xấu \(String(format: "%.1f", d.kpi.ty_le_no_xau))%",
                                icon: "exclamationmark.triangle.fill",
                                tint: .red
                            )
                            MetricCard(
                                title: "Lãi dự thu tháng",
                                value: Fmt.shortVND(d.kpi.lai_du_thu),
                                subtitle: "\(d.kpi.dao_han) HĐ đáo hạn 7 ngày",
                                icon: "calendar.badge.clock",
                                tint: .orange
                            )
                            if let m = d.muon, auth.hasPermission("muon_xem") {
                                MetricCard(
                                    title: "Cho mượn tài sản",
                                    value: "\(m.dang) phiếu",
                                    subtitle: "Giá trị \(Fmt.shortVND(m.gia_tri))",
                                    icon: "shippingbox.fill",
                                    tint: .cyan
                                )
                                MetricCard(
                                    title: "Mượn quá hạn",
                                    value: "\(m.qua_han) phiếu",
                                    subtitle: "\(m.sap_han) sắp hạn (3 ngày)",
                                    icon: "clock.badge.exclamationmark",
                                    tint: m.qua_han > 0 ? .red : .orange
                                )
                            }
                        }

                        monthlyChartSection(d.chart)
                        debtQualitySection(d.nhom, npl: d.kpi.ty_le_no_xau)
                        overdueSection(d.qua_han, total: d.tong_qua_han)
                        upcomingSection(d.sap_den)
                        pawnSection(d.cam_do)
                        recentTxSection(d.gan_day)
                        expenseSection(d.chi_phi)

                        Text("Cập nhật lúc \(d.cap_nhat)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .padding(.bottom, 12)
                    } else if isLoading {
                        ProgressView("Đang tải bảng điều khiển...")
                            .padding(.top, 60)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            .background(AppTheme.groupedBg)
            .navigationTitle(auth.shopName)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        if auth.hasPermission("soquy_ghi") {
                            Button {
                                showAddExpense = true
                            } label: {
                                Image(systemName: "plus.circle.fill")
                            }
                        }
                        Button {
                            Task { await loadData() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                }
            }
            .refreshable {
                await loadData()
            }
            .sheet(isPresented: $showAddExpense) {
                AddExpenseSheet {
                    Task { await loadData() }
                }
            }
            .overlay(alignment: .bottom) {
                if !toastMsg.isEmpty {
                    Text(toastMsg)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.82), in: Capsule())
                        .padding(.bottom, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .task {
                if data == nil { await loadData() }
            }
        }
    }

    private func heroBalanceCard(_ d: DashboardResponse) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("TỔNG DƯ NỢ ĐANG CHO VAY")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                PillBadge(text: "\(d.kpi.so_hd) HĐ", color: .white)
            }
            Text(Fmt.vnd(d.kpi.du_no))
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            HStack(spacing: 16) {
                Label("\(d.kpi.so_kh) khách hàng", systemImage: "person.2.fill")
                Spacer()
                Label("Chi phí: \(Fmt.shortVND(d.kpi.chi_phi))", systemImage: "banknote")
            }
            .font(.caption)
            .foregroundStyle(.white.opacity(0.9))
        }
        .padding(18)
        .background(AppTheme.primaryGradient, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.blue.opacity(0.28), radius: 12, x: 0, y: 6)
    }

    private func monthlyChartSection(_ points: [MonthlyPoint]) -> some View {
        let maxVal = max(1, points.map { max($0.giai_ngan, $0.lai) }.max() ?? 1)
        return SectionCard(title: "Giải ngân & Lãi + phí 12 tháng", icon: "chart.bar.fill") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 12) {
                    ForEach(points) { pt in
                        VStack(spacing: 6) {
                            HStack(alignment: .bottom, spacing: 3) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.indigo)
                                    .frame(width: 12, height: max(4, CGFloat(pt.giai_ngan / maxVal) * 110))
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.green)
                                    .frame(width: 12, height: max(4, CGFloat(pt.lai / maxVal) * 110))
                            }
                            .frame(height: 115, alignment: .bottom)
                            Text(pt.nhan)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            HStack(spacing: 16) {
                HStack(spacing: 6) {
                    Circle().fill(Color.indigo).frame(width: 8, height: 8)
                    Text("Giải ngân").font(.caption2).foregroundStyle(.secondary)
                }
                HStack(spacing: 6) {
                    Circle().fill(Color.green).frame(width: 8, height: 8)
                    Text("Lãi + phí").font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func debtQualitySection(_ groups: [DebtGroup], npl: Double) -> some View {
        let total = max(1, groups.reduce(0) { $0 + $1.du_no })
        let colors: [Color] = [.green, .yellow, .orange, .red]
        return SectionCard(title: "Chất lượng nợ (Nợ xấu \(String(format: "%.1f", npl))%)", icon: "shield.checkered") {
            VStack(spacing: 10) {
                ForEach(Array(groups.enumerated()), id: \.element.id) { idx, grp in
                    let pct = grp.du_no / total
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(grp.ten).font(.caption.weight(.medium))
                            Spacer()
                            Text("\(Fmt.shortVND(grp.du_no)) (\(grp.so_hd) HĐ)")
                                .font(.caption.weight(.semibold))
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(.systemGray5))
                                Capsule().fill(colors[min(idx, colors.count - 1)])
                                    .frame(width: max(4, geo.size.width * CGFloat(pct)))
                            }
                        }
                        .frame(height: 7)
                    }
                }
            }
        }
    }

    private func overdueSection(_ items: [OverdueItem], total: Int) -> some View {
        SectionCard(title: "Nợ quá hạn (\(total))", icon: "exclamationmark.octagon.fill") {
            if items.isEmpty {
                Text("Không có hợp đồng nào đang quá hạn.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 10) {
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.ten).font(.subheadline.weight(.bold))
                                    Text("\(item.ma) · \(item.so_ky) kỳ · từ \(item.han_som)")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(Fmt.vnd(item.thieu)).font(.subheadline.weight(.bold)).foregroundStyle(.red)
                                    PillBadge(text: "Trễ \(item.tre) ngày", color: item.tre > 90 ? .red : .orange)
                                }
                            }
                            HStack(spacing: 8) {
                                Button {
                                    let msg = "Chào \(item.ten), \(auth.shopName) xin nhắc: hợp đồng \(item.ma) đã quá hạn \(item.tre) ngày, số tiền còn thiếu \(Fmt.vnd(item.thieu)). Anh/chị vui lòng thu xếp thanh toán sớm. Cảm ơn!"
                                    UIPasteboard.general.string = msg
                                    showToast("Đã sao chép tin nhắc nợ")
                                } label: {
                                    Label("Nhắc", systemImage: "doc.on.doc").font(.caption.weight(.semibold))
                                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                                }
                                .buttonStyle(.bordered)
                                if !item.sdt.isEmpty {
                                    Button { Fmt.callPhone(item.sdt) } label: {
                                        Label("Gọi", systemImage: "phone.fill").font(.caption.weight(.semibold))
                                            .frame(maxWidth: .infinity).padding(.vertical, 6)
                                    }
                                    .buttonStyle(.bordered).tint(.green)
                                    Button { Fmt.openZalo(item.sdt) } label: {
                                        Text("Zalo").font(.caption.weight(.semibold))
                                            .frame(maxWidth: .infinity).padding(.vertical, 6)
                                    }
                                    .buttonStyle(.bordered).tint(.blue)
                                }
                            }
                        }
                        if item.id != items.last?.id { Divider() }
                    }
                }
            }
        }
    }

    private func upcomingSection(_ items: [UpcomingItem]) -> some View {
        SectionCard(title: "Sắp đến hạn (7 ngày tới)", icon: "bell.badge.fill") {
            if items.isEmpty {
                Text("Không có kỳ lãi nào đến hạn trong 7 ngày tới.")
                    .font(.footnote).foregroundStyle(.secondary)
            } else {
                VStack(spacing: 10) {
                    ForEach(items) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.ten).font(.subheadline.weight(.semibold))
                                Text("\(item.ma) · Kỳ \(item.ky) · \(item.ngay)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(Fmt.vnd(item.thieu)).font(.subheadline.weight(.bold))
                                PillBadge(text: item.con == 0 ? "Hôm nay" : "Còn \(item.con) ngày", color: item.con <= 1 ? .orange : .green)
                            }
                        }
                        if item.id != items.last?.id { Divider() }
                    }
                }
            }
        }
    }

    private func pawnSection(_ c: PawnSummary) -> some View {
        SectionCard(title: "Tài sản cầm đồ đang giữ", icon: "diamond.fill") {
            VStack(spacing: 8) {
                HStack { Text("Số tài sản đang giữ").foregroundStyle(.secondary); Spacer(); Text("\(c.so_ts)").fontWeight(.semibold) }
                HStack { Text("Tổng giá trị định giá").foregroundStyle(.secondary); Spacer(); Text(Fmt.vnd(c.gia_tri)).fontWeight(.semibold) }
                HStack { Text("Dư nợ cầm đồ").foregroundStyle(.secondary); Spacer(); Text(Fmt.vnd(c.du_no)).fontWeight(.semibold) }
                HStack {
                    Text("Tỷ lệ vay / định giá (LTV)").foregroundStyle(.secondary)
                    Spacer()
                    Text("\(String(format: "%.1f", c.ltv))%")
                        .fontWeight(.bold)
                        .foregroundStyle(c.ltv > 80 ? .red : .green)
                }
            }
            .font(.subheadline)
        }
    }

    private func recentTxSection(_ items: [RecentTx]) -> some View {
        SectionCard(title: "Giao dịch gần đây", icon: "clock.arrow.circlepath") {
            if items.isEmpty {
                Text("Chưa có giao dịch nào.").font(.footnote).foregroundStyle(.secondary)
            } else {
                VStack(spacing: 10) {
                    ForEach(items) { tx in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(tx.ten).font(.subheadline.weight(.semibold))
                                Text("\(tx.ngay) · \(tx.ma) · \(tx.loai)").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if tx.thu > 0 {
                                Text("+\(Fmt.vnd(tx.thu))").font(.subheadline.weight(.bold)).foregroundStyle(.green)
                            } else if tx.chi > 0 {
                                Text("-\(Fmt.vnd(tx.chi))").font(.subheadline.weight(.bold)).foregroundStyle(.red)
                            } else {
                                Text("—").foregroundStyle(.secondary)
                            }
                        }
                        if tx.id != items.last?.id { Divider() }
                    }
                }
            }
        }
    }

    private func expenseSection(_ items: [ExpenseItem]) -> some View {
        SectionCard(title: "Chi phí vận hành gần đây", icon: "creditcard.fill") {
            if items.isEmpty {
                Text("Chưa ghi khoản chi phí nào.").font(.footnote).foregroundStyle(.secondary)
            } else {
                VStack(spacing: 10) {
                    ForEach(items) { cp in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(cp.nd).font(.subheadline.weight(.medium))
                                Text("\(cp.ngay)\(cp.nhom.isEmpty ? "" : " · \(cp.nhom)")")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("-\(Fmt.vnd(cp.tien))").font(.subheadline.weight(.bold)).foregroundStyle(.red)
                            if auth.hasPermission("soquy_xoa") {
                                Button(role: .destructive) {
                                    Task { await deleteExpense(cp.id) }
                                } label: {
                                    Image(systemName: "trash").font(.caption)
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                        if cp.id != items.last?.id { Divider() }
                    }
                }
            }
        }
    }

    private func loadData() async {
        isLoading = true
        errorMsg = ""
        defer { isLoading = false }
        do {
            data = try await auth.request("/api/mobile/dashboard")
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func deleteExpense(_ id: Int) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/chiphi/\(id)", method: "DELETE")
            showToast("Đã xóa chi phí & phiếu chi liên kết")
            await loadData()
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

struct AddExpenseSheet: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let onSaved: () -> Void

    @State private var date = Date()
    @State private var content = ""
    @State private var category = "Điện nước"
    @State private var amountText = ""
    @State private var isSaving = false
    @State private var errorMsg = ""

    private let categories = ["Lương nhân viên", "Thuê mặt bằng", "Điện nước", "Marketing", "Pháp lý & thuế", "Khác"]

    var body: some View {
        NavigationStack {
            Form {
                if !errorMsg.isEmpty {
                    Text(errorMsg).foregroundStyle(.red).font(.footnote)
                }
                DatePicker("Ngày chi", selection: $date, displayedComponents: .date)
                Picker("Nhóm chi phí", selection: $category) {
                    ForEach(categories, id: \.self) { Text($0).tag($0) }
                }
                TextField("Nội dung (VD: Tiền điện tháng 12)", text: $content)
                TextField("Số tiền (VNĐ)", text: $amountText)
                    .keyboardType(.numberPad)
                    .onChange(of: amountText) { newVal in
                        let formatted = Fmt.formatInputMoney(newVal)
                        if formatted != newVal { amountText = formatted }
                    }
            }
            .navigationTitle("Ghi chi phí vận hành")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") { Task { await save() } }
                        .disabled(isSaving || content.isEmpty || amountText.isEmpty)
                }
            }
        }
    }

    private func save() async {
        isSaving = true
        errorMsg = ""
        defer { isSaving = false }
        let body: [String: Any] = [
            "ngay": Fmt.isoDate(date),
            "noi_dung": content,
            "nhom": category,
            "so_tien": Fmt.digitsOnly(amountText)
        ]
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/chiphi", method: "POST", body: body)
            onSaved()
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
