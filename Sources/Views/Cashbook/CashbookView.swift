import SwiftUI

struct CashbookView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var data: CashbookResponse?
    @State private var fromDate: Date = {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: Date())
        return cal.date(from: comps) ?? Date()
    }()
    @State private var toDate = Date()
    @State private var filter = "ALL"
    @State private var isLoading = false
    @State private var errorMsg = ""
    @State private var addType: String?
    @State private var deletingVoucher: CashbookItem?

    private var filteredItems: [CashbookItem] {
        guard let items = data?.items else { return [] }
        return items.filter { item in
            switch filter {
            case "THU": return item.thu > 0
            case "CHI": return item.chi > 0
            case "HT": return item.nguon == "HT"
            case "TAY": return item.nguon == "TAY"
            default: return true
            }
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
                    }

                    HStack(spacing: 8) {
                        DatePicker("Từ", selection: $fromDate, displayedComponents: .date)
                            .labelsHidden()
                        Image(systemName: "arrow.right")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                        DatePicker("Đến", selection: $toDate, displayedComponents: .date)
                            .labelsHidden()
                        Spacer()
                        Button {
                            Haptics.light()
                            Task { await loadData() }
                        } label: {
                            Text("Xem")
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .foregroundStyle(.white)
                                .background(AppTheme.primaryGradient, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(12)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(AppTheme.hairline, lineWidth: 1)
                    )

                    if let d = data {
                        ZStack(alignment: .topTrailing) {
                            AppTheme.heroGradient
                            Circle()
                                .fill(.white.opacity(0.08))
                                .frame(width: 140, height: 140)
                                .offset(x: 45, y: -45)

                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("TỒN QUỸ CUỐI KỲ")
                                        .font(.caption2.weight(.bold))
                                        .tracking(0.6)
                                        .foregroundStyle(.white.opacity(0.8))
                                    Spacer()
                                    Text("Đầu kỳ: \(Fmt.shortVND(d.ton_dau))")
                                        .font(.caption2.weight(.semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .foregroundStyle(.white)
                                        .background(.white.opacity(0.16), in: Capsule())
                                }

                                Text(Fmt.vnd(d.tong.ton_cuoi))
                                    .font(.system(size: 28, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.white)
                                    .minimumScaleFactor(0.7)
                                    .lineLimit(1)

                                HStack(spacing: 10) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Tổng thu")
                                            .font(.caption2)
                                            .foregroundStyle(.white.opacity(0.75))
                                        Text("+\(Fmt.shortVND(d.tong.thu))")
                                            .font(.subheadline.weight(.bold))
                                            .monospacedDigit()
                                            .foregroundStyle(Color(red: 0.56, green: 0.98, blue: 0.78))
                                        Text("Lãi: \(Fmt.shortVND(d.tong.lai))")
                                            .font(.caption2)
                                            .foregroundStyle(.white.opacity(0.7))
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(10)
                                    .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Tổng chi")
                                            .font(.caption2)
                                            .foregroundStyle(.white.opacity(0.75))
                                        Text("-\(Fmt.shortVND(d.tong.chi))")
                                            .font(.subheadline.weight(.bold))
                                            .monospacedDigit()
                                            .foregroundStyle(Color(red: 1.0, green: 0.72, blue: 0.74))
                                        Text("Thủ công: \(Fmt.shortVND(d.tong.chi_tay))")
                                            .font(.caption2)
                                            .foregroundStyle(.white.opacity(0.7))
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(10)
                                    .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                }
                            }
                            .padding(18)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .shadow(color: AppTheme.brandIndigo.opacity(0.28), radius: 14, x: 0, y: 6)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterChip(title: "Tất cả", selected: filter == "ALL") { filter = "ALL" }
                            FilterChip(title: "Thu", selected: filter == "THU") { filter = "THU" }
                            FilterChip(title: "Chi", selected: filter == "CHI") { filter = "CHI" }
                            FilterChip(title: "Hệ thống", selected: filter == "HT") { filter = "HT" }
                            FilterChip(title: "Thủ công", selected: filter == "TAY") { filter = "TAY" }
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Phát sinh trong kỳ (\(filteredItems.count))")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.secondary)
                            .padding(.leading, 4)

                        if isLoading && data == nil {
                            VStack(spacing: 12) {
                                ProgressView()
                                Text("Đang tải sổ quỹ...")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                        } else if filteredItems.isEmpty {
                            EmptyStateBox(icon: "doc.plaintext", message: "Không có phiếu thu/chi nào trong khoảng ngày này.")
                                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .strokeBorder(AppTheme.hairline, lineWidth: 1)
                                )
                        } else {
                            LazyVStack(spacing: 10) {
                                ForEach(filteredItems) { r in
                                    let isThu = r.thu > 0
                                    HStack(alignment: .top, spacing: 12) {
                                        ZStack {
                                            Circle()
                                                .fill((isThu ? AppTheme.brandEmerald : AppTheme.brandRose).opacity(0.14))
                                                .frame(width: 40, height: 40)
                                            Image(systemName: isThu ? "arrow.down.left" : "arrow.up.right")
                                                .font(.subheadline.weight(.bold))
                                                .foregroundStyle(isThu ? AppTheme.brandEmerald : AppTheme.brandRose)
                                        }

                                        VStack(alignment: .leading, spacing: 5) {
                                            HStack(alignment: .top) {
                                                VStack(alignment: .leading, spacing: 2) {
                                                    HStack(spacing: 6) {
                                                        Text(r.so_phieu)
                                                            .font(.caption.weight(.bold))
                                                            .monospacedDigit()
                                                        PillBadge(
                                                            text: r.nguon == "HT" ? "Hệ thống" : "Thủ công",
                                                            color: r.nguon == "HT" ? .secondary : .cyan
                                                        )
                                                    }
                                                    Text("\(r.nghiep_vu)\(r.ho_ten.isEmpty ? "" : " · \(r.ho_ten)")")
                                                        .font(.subheadline.weight(.semibold))
                                                        .foregroundStyle(.primary)
                                                }
                                                Spacer()
                                                VStack(alignment: .trailing, spacing: 2) {
                                                    Text(isThu ? "+\(Fmt.vnd(r.thu))" : "-\(Fmt.vnd(r.chi))")
                                                        .font(.subheadline.weight(.bold))
                                                        .monospacedDigit()
                                                        .foregroundStyle(isThu ? AppTheme.brandEmerald : AppTheme.brandRose)
                                                    if r.nguon == "TAY", r.ma_phieu != nil, auth.hasPermission("soquy_xoa") {
                                                        Button(role: .destructive) {
                                                            Haptics.medium()
                                                            deletingVoucher = r
                                                        } label: {
                                                            Image(systemName: "trash")
                                                                .font(.caption2.weight(.semibold))
                                                                .padding(6)
                                                                .background(AppTheme.brandRose.opacity(0.1), in: Circle())
                                                        }
                                                        .buttonStyle(.plain)
                                                    }
                                                }
                                            }

                                            HStack {
                                                Text("\(r.ngay) \(r.gio)")
                                                    .font(.caption2)
                                                    .foregroundStyle(.secondary)
                                                Spacer()
                                                Text("Tồn: \(Fmt.vnd(r.ton))")
                                                    .font(.caption2.weight(.semibold))
                                                    .monospacedDigit()
                                                    .foregroundStyle(.secondary)
                                            }

                                            if !r.ghi_chu.isEmpty {
                                                Text(r.ghi_chu)
                                                    .font(.caption2)
                                                    .foregroundStyle(.secondary)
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
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 18)
            }
            .background(AppTheme.groupedBg)
            .navigationTitle("Sổ quỹ")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if auth.hasPermission("soquy_ghi") {
                        Menu {
                            Button {
                                Haptics.light()
                                addType = "THU"
                            } label: {
                                Label("Lập phiếu thu", systemImage: "plus.circle")
                            }
                            Button {
                                Haptics.light()
                                addType = "CHI"
                            } label: {
                                Label("Lập phiếu chi", systemImage: "minus.circle")
                            }
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                                .foregroundStyle(AppTheme.brandBlue)
                        }
                    }
                }
            }
            .refreshable { await loadData() }
            .sheet(item: Binding(get: { addType.map { VoucherTypeID(id: $0) } }, set: { addType = $0?.id })) { t in
                AddVoucherSheet(loai: t.id, groups: data?.nhom_phieu[t.id] ?? []) {
                    Task { await loadData() }
                }
            }
            .confirmationDialog(
                "Xóa phiếu thủ công \(deletingVoucher?.so_phieu ?? "")?",
                isPresented: Binding(get: { deletingVoucher != nil }, set: { if !$0 { deletingVoucher = nil } }),
                titleVisibility: .visible
            ) {
                Button("Xóa phiếu", role: .destructive) {
                    if let mp = deletingVoucher?.ma_phieu {
                        Task { await deleteVoucher(mp) }
                    }
                    deletingVoucher = nil
                }
            }
            .task {
                if data == nil { await loadData() }
            }
        }
    }

    private func loadData() async {
        isLoading = true
        errorMsg = ""
        defer { isLoading = false }
        let path = "/api/mobile/soquy?tu=\(Fmt.isoDate(fromDate))&den=\(Fmt.isoDate(toDate))"
        do {
            data = try await auth.request(path)
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func deleteVoucher(_ id: Int) async {
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/soquy/\(id)", method: "DELETE")
            Haptics.success()
            await loadData()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}

private struct VoucherTypeID: Identifiable { let id: String }

struct AddVoucherSheet: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let loai: String
    let groups: [String]
    let onSaved: () -> Void

    @State private var date = Date()
    @State private var amountText = ""
    @State private var group = ""
    @State private var person = ""
    @State private var note = ""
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
                Section("Thông tin phiếu \(loai == "THU" ? "thu" : "chi")") {
                    DatePicker("Ngày giờ", selection: $date)
                    TextField("Số tiền (VNĐ)", text: $amountText)
                        .keyboardType(.numberPad)
                        .font(.headline.monospacedDigit())
                        .onChange(of: amountText) { v in
                            let f = Fmt.formatInputMoney(v)
                            if f != v { amountText = f }
                        }
                    Picker("Nhóm / Lý do", selection: $group) {
                        ForEach(groups, id: \.self) { Text($0).tag($0) }
                    }
                    TextField(loai == "THU" ? "Người nộp tiền" : "Người nhận tiền", text: $person)
                    TextField("Ghi chú", text: $note)
                }
            }
            .navigationTitle(loai == "THU" ? "Lập phiếu thu" : "Lập phiếu chi")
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
                    .disabled(isSaving || amountText.isEmpty)
                }
            }
            .onAppear {
                if group.isEmpty, let first = groups.first { group = first }
            }
        }
    }

    private func save() async {
        isSaving = true
        errorMsg = ""
        defer { isSaving = false }
        let body: [String: Any] = [
            "loai": loai,
            "ngay": Fmt.isoDateTime(date),
            "so_tien": Fmt.digitsOnly(amountText),
            "nhom": group,
            "doi_tuong": person,
            "ghi_chu": note
        ]
        do {
            let _: SimpleResponse = try await auth.request("/api/mobile/soquy", method: "POST", body: body)
            Haptics.success()
            onSaved()
            dismiss()
        } catch {
            Haptics.error()
            errorMsg = error.localizedDescription
        }
    }
}
