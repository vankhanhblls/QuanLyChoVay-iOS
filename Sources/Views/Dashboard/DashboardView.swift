import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var data: DashboardResponse?
    @State private var isLoading = false
    @State private var errorMsg = ""
    @State private var showAddExpense = false
    @State private var toastMsg = ""
    @State private var selectedMonth: String?

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    if auth.defaultPasswordWarning {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(.white.opacity(0.2))
                                    .frame(width: 34, height: 34)
                                Image(systemName: "shield.lefthalf.filled.trianglebadge.exclamationmark")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.white)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Cảnh báo bảo mật")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                Text("Đang dùng mật khẩu mặc định admin/admin. Hãy đổi ngay trong mục Mở rộng.")
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(.white.opacity(0.92))
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(
                            LinearGradient(
                                colors: [AppTheme.brandRose, Color(red: 0.78, green: 0.14, blue: 0.24)],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                        )
                        .shadow(color: AppTheme.brandRose.opacity(0.28), radius: 10, x: 0, y: 4)
                    }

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

                    if let d = data {
                        heroBalanceCard(d)

                        LazyVGrid(columns: columns, spacing: 12) {
                            MetricCard(
                                title: "Lãi + phí tháng",
                                value: Fmt.shortVND(d.kpi.lai_thang + d.kpi.phi_thang),
                                subtitle: "Lợi nhuận: \(Fmt.shortVND(d.kpi.loi_nhuan))",
                                icon: "chart.line.uptrend.xyaxis",
                                tint: AppTheme.brandEmerald
                            )
                            MetricCard(
                                title: "Tồn quỹ tiền mặt",
                                value: Fmt.shortVND(d.kpi.ton_quy),
                                subtitle: "Đồng bộ sổ quỹ",
                                icon: "wallet.pass.fill",
                                tint: AppTheme.brandBlue
                            )
                            MetricCard(
                                title: "Nợ quá hạn",
                                value: Fmt.shortVND(d.kpi.tong_thieu),
                                subtitle: "\(d.kpi.so_hd_qua_han) HĐ · Nợ xấu \(String(format: "%.1f", d.kpi.ty_le_no_xau))%",
                                icon: "exclamationmark.triangle.fill",
                                tint: AppTheme.brandRose
                            )
                            MetricCard(
                                title: "Lãi dự thu tháng",
                                value: Fmt.shortVND(d.kpi.lai_du_thu),
                                subtitle: "\(d.kpi.dao_han) HĐ đáo hạn 7 ngày",
                                icon: "calendar.badge.clock",
                                tint: AppTheme.brandAmber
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
                                    tint: m.qua_han > 0 ? AppTheme.brandRose : AppTheme.brandAmber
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

                        HStack(spacing: 6) {
                            Image(systemName: "clock")
                            Text("Cập nhật lúc \(d.cap_nhat)")
                        }
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)
                        .padding(.bottom, 18)
                    } else if isLoading {
                        VStack(spacing: 14) {
                            ProgressView()
                                .scaleEffect(1.15)
                            Text("Đang đồng bộ dữ liệu tổng quan...")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 80)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
            }
            .background(AppTheme.groupedBg)
            .navigationTitle(auth.shopName)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 10) {
                        if auth.hasPermission("soquy_ghi") {
                            Button {
                                Haptics.light()
                                showAddExpense = true
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(AppTheme.brandBlue)
                            }
                        }
                        Button {
                            Haptics.light()
                            Task { await loadData() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.subheadline.weight(.semibold))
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
                    ToastBanner(message: toastMsg)
                        .padding(.horizontal, 20)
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
        ZStack(alignment: .topTrailing) {
            AppTheme.heroGradient

            Circle()
                .fill(.white.opacity(0.08))
                .frame(width: 170, height: 170)
                .offset(x: 55, y: -55)

            Circle()
                .fill(Color.cyan.opacity(0.14))
                .frame(width: 120, height: 120)
                .offset(x: 20, y: 95)

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "building.columns.fill")
                            .font(.caption.weight(.bold))
                        Text("TỔNG DƯ NỢ ĐANG CHO VAY")
                            .font(.caption2.weight(.bold))
                            .tracking(0.6)
                    }
                    .foregroundStyle(.white.opacity(0.84))
                    Spacer()
                    Text("\(d.kpi.so_hd) HĐ đang chạy")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .foregroundStyle(.white)
                        .background(.white.opacity(0.18), in: Capsule())
                }

                Text(Fmt.vnd(d.kpi.du_no))
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.68)
                    .lineLimit(1)

                HStack(spacing: 10) {
                    heroStatPill(icon: "person.2.fill", label: "Khách hàng", value: "\(d.kpi.so_kh)")
                    heroStatPill(icon: "banknote.fill", label: "Chi phí tháng", value: Fmt.shortVND(d.kpi.chi_phi))
                }
            }
            .padding(20)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: AppTheme.brandIndigo.opacity(0.32), radius: 16, x: 0, y: 8)
    }

    private func heroStatPill(icon: String, label: String, value: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white.opacity(0.9))
                .frame(width: 26, height: 26)
                .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.75))
                Text(value)
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func monthlyChartSection(_ points: [MonthlyPoint]) -> some View {
        let maxVal = max(1, points.map { max($0.giai_ngan, $0.lai) }.max() ?? 1)
        let activePoint = points.first(where: { $0.nhan == selectedMonth }) ?? points.last
        return SectionCard(title: "Giải ngân & Lãi + phí 12 tháng", icon: "chart.bar.fill", iconColor: AppTheme.brandBlue) {
            VStack(alignment: .leading, spacing: 12) {
                if let pt = activePoint {
                    HStack(spacing: 12) {
                        PillBadge(text: pt.nhan, color: AppTheme.brandBlue)
                        Text("Giải ngân: \(Fmt.shortVND(pt.giai_ngan))")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.primary)
                        Spacer()
                        Text("Lãi: \(Fmt.shortVND(pt.lai))")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(AppTheme.brandEmerald)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .bottom, spacing: 14) {
                        ForEach(points) { pt in
                            let isSelected = activePoint?.nhan == pt.nhan
                            Button {
                                Haptics.light()
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                    selectedMonth = pt.nhan
                                }
                            } label: {
                                VStack(spacing: 6) {
                                    HStack(alignment: .bottom, spacing: 4) {
                                        Capsule()
                                            .fill(isSelected ? AppTheme.brandBlue : AppTheme.brandBlue.opacity(0.42))
                                            .frame(width: 11, height: max(6, CGFloat(pt.giai_ngan / maxVal) * 108))
                                        Capsule()
                                            .fill(isSelected ? AppTheme.brandEmerald : AppTheme.brandEmerald.opacity(0.5))
                                            .frame(width: 11, height: max(6, CGFloat(pt.lai / maxVal) * 108))
                                    }
                                    .frame(height: 114, alignment: .bottom)
                                    Text(pt.nhan)
                                        .font(.caption2.weight(isSelected ? .bold : .medium))
                                        .foregroundStyle(isSelected ? AppTheme.brandBlue : .secondary)
                                }
                                .padding(.horizontal, 4)
                                .padding(.vertical, 4)
                                .background(
                                    isSelected ? AppTheme.brandBlue.opacity(0.08) : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }

                HStack(spacing: 18) {
                    HStack(spacing: 6) {
                        Circle().fill(AppTheme.brandBlue).frame(width: 8, height: 8)
                        Text("Giải ngân").font(.caption2.weight(.medium)).foregroundStyle(.secondary)
                    }
                    HStack(spacing: 6) {
                        Circle().fill(AppTheme.brandEmerald).frame(width: 8, height: 8)
                        Text("Lãi + phí").font(.caption2.weight(.medium)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("Chạm cột để xem chi tiết")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    private func debtQualitySection(_ groups: [DebtGroup], npl: Double) -> some View {
        let total = max(1, groups.reduce(0) { $0 + $1.du_no })
        let colors: [Color] = [AppTheme.brandEmerald, .yellow, AppTheme.brandAmber, AppTheme.brandRose]
        return SectionCard(
            title: "Chất lượng nợ (Nợ xấu \(String(format: "%.1f", npl))%)",
            icon: "shield.checkered",
            iconColor: npl > 10 ? AppTheme.brandRose : AppTheme.brandEmerald
        ) {
            VStack(spacing: 12) {
                GeometryReader { geo in
                    HStack(spacing: 2) {
                        ForEach(Array(groups.enumerated()), id: \.element.id) { idx, grp in
                            let ratio = grp.du_no / total
                            if ratio > 0 {
                                Capsule()
                                    .fill(colors[min(idx, colors.count - 1)])
                                    .frame(width: max(6, (geo.size.width - 6) * CGFloat(ratio)))
                            }
                        }
                    }
                }
                .frame(height: 10)
                .padding(.bottom, 2)

                ForEach(Array(groups.enumerated()), id: \.element.id) { idx, grp in
                    HStack(spacing: 10) {
                        Circle()
                            .fill(colors[min(idx, colors.count - 1)])
                            .frame(width: 9, height: 9)
                        Text(grp.ten)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.primary)
                        Spacer()
                        Text("\(grp.so_hd) HĐ")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(Fmt.shortVND(grp.du_no))
                            .font(.caption.weight(.bold))
                            .monospacedDigit()
                            .frame(minWidth: 70, alignment: .trailing)
                    }
                }
            }
        }
    }

    private func overdueSection(_ items: [OverdueItem], total: Int) -> some View {
        SectionCard(title: "Nợ quá hạn (\(total))", icon: "exclamationmark.octagon.fill", iconColor: AppTheme.brandRose) {
            if items.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(AppTheme.brandEmerald)
                    Text("Tuyệt vời! Không có hợp đồng nào đang quá hạn.")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            } else {
                VStack(spacing: 12) {
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.ten)
                                        .font(.subheadline.weight(.bold))
                                    Text("\(item.ma) · \(item.so_ky) kỳ · từ \(item.han_som)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text(Fmt.vnd(item.thieu))
                                        .font(.subheadline.weight(.bold))
                                        .monospacedDigit()
                                        .foregroundStyle(AppTheme.brandRose)
                                    PillBadge(text: "Trễ \(item.tre) ngày", color: item.tre > 90 ? AppTheme.brandRose : AppTheme.brandAmber)
                                }
                            }

                            HStack(spacing: 8) {
                                Button {
                                    Haptics.success()
                                    let msg = "Chào \(item.ten), \(auth.shopName) xin nhắc: hợp đồng \(item.ma) đã quá hạn \(item.tre) ngày, số tiền còn thiếu \(Fmt.vnd(item.thieu)). Anh/chị vui lòng thu xếp thanh toán sớm. Cảm ơn!"
                                    UIPasteboard.general.string = msg
                                    showToast("Đã sao chép tin nhắc nợ")
                                } label: {
                                    Label("Nhắc", systemImage: "doc.on.doc")
                                        .font(.caption.weight(.bold))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 36)
                                        .foregroundStyle(.primary)
                                        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                }
                                .buttonStyle(.plain)

                                if !item.sdt.isEmpty {
                                    Button {
                                        Haptics.light()
                                        Fmt.callPhone(item.sdt)
                                    } label: {
                                        Label("Gọi", systemImage: "phone.fill")
                                            .font(.caption.weight(.bold))
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 36)
                                            .foregroundStyle(AppTheme.brandEmerald)
                                            .background(AppTheme.brandEmerald.opacity(0.13), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        Haptics.light()
                                        Fmt.openZalo(item.sdt)
                                    } label: {
                                        Text("Zalo")
                                            .font(.caption.weight(.bold))
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 36)
                                            .foregroundStyle(AppTheme.brandBlue)
                                            .background(AppTheme.brandBlue.opacity(0.13), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(12)
                        .background(AppTheme.brandRose.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(AppTheme.brandRose.opacity(0.16), lineWidth: 1)
                        )
                    }
                }
            }
        }
    }

    private func upcomingSection(_ items: [UpcomingItem]) -> some View {
        SectionCard(title: "Sắp đến hạn (7 ngày tới)", icon: "bell.badge.fill", iconColor: AppTheme.brandAmber) {
            if items.isEmpty {
                Text("Không có kỳ lãi nào đến hạn trong 7 ngày tới.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 10) {
                    ForEach(items) { item in
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.ten)
                                    .font(.subheadline.weight(.semibold))
                                Text("\(item.ma) · Kỳ \(item.ky) · \(item.ngay)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text(Fmt.vnd(item.thieu))
                                    .font(.subheadline.weight(.bold))
                                    .monospacedDigit()
                                PillBadge(
                                    text: item.con == 0 ? "Hôm nay" : "Còn \(item.con) ngày",
                                    color: item.con <= 1 ? AppTheme.brandAmber : AppTheme.brandEmerald
                                )
                            }
                        }
                        if item.id != items.last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
    }

    private func pawnSection(_ c: PawnSummary) -> some View {
        let ltvClamped = min(max(c.ltv / 100.0, 0), 1)
        let ltvColor = c.ltv > 80 ? AppTheme.brandRose : (c.ltv > 65 ? AppTheme.brandAmber : AppTheme.brandEmerald)
        return SectionCard(title: "Tài sản cầm đồ đang giữ", icon: "diamond.fill", iconColor: .purple) {
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Số tài sản")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text("\(c.so_ts) món")
                            .font(.headline.weight(.bold))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Định giá")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(Fmt.shortVND(c.gia_tri))
                            .font(.headline.weight(.bold))
                            .monospacedDigit()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Dư nợ cầm đồ: \(Fmt.vnd(c.du_no))")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("LTV \(String(format: "%.1f", c.ltv))%")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(ltvColor)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color(.systemGray5))
                            Capsule().fill(ltvColor)
                                .frame(width: max(6, geo.size.width * CGFloat(ltvClamped)))
                        }
                    }
                    .frame(height: 8)
                }
            }
        }
    }

    private func recentTxSection(_ items: [RecentTx]) -> some View {
        SectionCard(title: "Giao dịch gần đây", icon: "clock.arrow.circlepath", iconColor: AppTheme.brandBlue) {
            if items.isEmpty {
                Text("Chưa có giao dịch nào.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 10) {
                    ForEach(items) { tx in
                        let isIncome = tx.thu > 0
                        let isExpense = tx.chi > 0
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill((isIncome ? AppTheme.brandEmerald : (isExpense ? AppTheme.brandRose : Color.secondary)).opacity(0.14))
                                    .frame(width: 36, height: 36)
                                Image(systemName: isIncome ? "arrow.down.left" : (isExpense ? "arrow.up.right" : "arrow.left.arrow.right"))
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(isIncome ? AppTheme.brandEmerald : (isExpense ? AppTheme.brandRose : Color.secondary))
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(tx.ten)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                Text("\(tx.ngay) · \(tx.ma) · \(tx.loai)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            if isIncome {
                                Text("+\(Fmt.vnd(tx.thu))")
                                    .font(.subheadline.weight(.bold))
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.brandEmerald)
                            } else if isExpense {
                                Text("-\(Fmt.vnd(tx.chi))")
                                    .font(.subheadline.weight(.bold))
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.brandRose)
                            } else {
                                Text("—")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        if tx.id != items.last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
    }

    private func expenseSection(_ items: [ExpenseItem]) -> some View {
        SectionCard(title: "Chi phí vận hành gần đây", icon: "creditcard.fill", iconColor: AppTheme.brandAmber) {
            if items.isEmpty {
                Text("Chưa ghi khoản chi phí nào.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 10) {
                    ForEach(items) { cp in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(cp.nd)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                Text("\(cp.ngay)\(cp.nhom.isEmpty ? "" : " · \(cp.nhom)")")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("-\(Fmt.vnd(cp.tien))")
                                .font(.subheadline.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(AppTheme.brandRose)
                            if auth.hasPermission("soquy_xoa") {
                                Button(role: .destructive) {
                                    Haptics.medium()
                                    Task { await deleteExpense(cp.id) }
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption.weight(.semibold))
                                        .frame(width: 30, height: 30)
                                        .background(AppTheme.brandRose.opacity(0.1), in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        if cp.id != items.last?.id {
                            Divider()
                        }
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
            Haptics.success()
            showToast("Đã xóa chi phí & phiếu chi liên kết")
            await loadData()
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
                    Text(errorMsg)
                        .foregroundStyle(AppTheme.brandRose)
                        .font(.footnote)
                }
                Section("Thông tin khoản chi") {
                    DatePicker("Ngày chi", selection: $date, displayedComponents: .date)
                    Picker("Nhóm chi phí", selection: $category) {
                        ForEach(categories, id: \.self) { Text($0).tag($0) }
                    }
                    TextField("Nội dung (VD: Tiền điện tháng 12)", text: $content)
                    TextField("Số tiền (VNĐ)", text: $amountText)
                        .keyboardType(.numberPad)
                        .font(.headline.monospacedDigit())
                        .onChange(of: amountText) { newVal in
                            let formatted = Fmt.formatInputMoney(newVal)
                            if formatted != newVal { amountText = formatted }
                        }
                }
            }
            .navigationTitle("Ghi chi phí vận hành")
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
            Haptics.success()
            onSaved()
            dismiss()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}
