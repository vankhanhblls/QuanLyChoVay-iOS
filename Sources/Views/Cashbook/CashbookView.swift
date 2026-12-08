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
            List {
                if !errorMsg.isEmpty {
                    Text(errorMsg).foregroundStyle(.red).font(.footnote)
                }

                Section {
                    HStack {
                        DatePicker("Từ", selection: $fromDate, displayedComponents: .date).labelsHidden()
                        Text("→").foregroundStyle(.secondary)
                        DatePicker("Đến", selection: $toDate, displayedComponents: .date).labelsHidden()
                        Spacer()
                        Button("Xem") { Task { await loadData() } }
                            .buttonStyle(.borderedProminent).controlSize(.small)
                    }
                }

                if let d = data {
                    Section {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            MetricCard(title: "Tồn đầu kỳ", value: Fmt.shortVND(d.ton_dau), subtitle: "", icon: "clock.fill", tint: .secondary)
                            MetricCard(title: "Tồn cuối kỳ", value: Fmt.shortVND(d.tong.ton_cuoi), subtitle: "", icon: "wallet.pass.fill", tint: .blue)
                            MetricCard(title: "Tổng thu", value: Fmt.shortVND(d.tong.thu), subtitle: "Lãi: \(Fmt.shortVND(d.tong.lai))", icon: "arrow.down.left.circle.fill", tint: .green)
                            MetricCard(title: "Tổng chi", value: Fmt.shortVND(d.tong.chi), subtitle: "Thủ công: \(Fmt.shortVND(d.tong.chi_tay))", icon: "arrow.up.right.circle.fill", tint: .red)
                        }
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .listRowBackground(Color.clear)
                    }
                }

                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterChip(title: "Tất cả", selected: filter == "ALL") { filter = "ALL" }
                            FilterChip(title: "Thu", selected: filter == "THU") { filter = "THU" }
                            FilterChip(title: "Chi", selected: filter == "CHI") { filter = "CHI" }
                            FilterChip(title: "Hệ thống", selected: filter == "HT") { filter = "HT" }
                            FilterChip(title: "Thủ công", selected: filter == "TAY") { filter = "TAY" }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    .listRowBackground(Color.clear)
                }

                Section("Phát sinh trong kỳ (\(filteredItems.count))") {
                    if isLoading && data == nil {
                        ProgressView("Đang tải sổ quỹ...").frame(maxWidth: .infinity)
                    } else if filteredItems.isEmpty {
                        EmptyStateBox(icon: "doc.plaintext", message: "Không có phiếu thu/chi nào trong khoảng ngày này.")
                    } else {
                        ForEach(filteredItems) { r in
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Text(r.so_phieu).font(.subheadline.weight(.bold))
                                    PillBadge(text: r.nguon == "HT" ? "Hệ thống" : "Thủ công", color: r.nguon == "HT" ? .secondary : .cyan)
                                    Spacer()
                                    if r.thu > 0 {
                                        Text("+\(Fmt.vnd(r.thu))").font(.subheadline.weight(.bold)).foregroundStyle(.green)
                                    } else {
                                        Text("-\(Fmt.vnd(r.chi))").font(.subheadline.weight(.bold)).foregroundStyle(.red)
                                    }
                                }
                                Text("\(r.nghiep_vu)\(r.ho_ten.isEmpty ? "" : " · \(r.ho_ten)")")
                                    .font(.caption.weight(.medium))
                                HStack {
                                    Text("\(r.ngay) \(r.gio)").font(.caption2).foregroundStyle(.secondary)
                                    Spacer()
                                    Text("Tồn: \(Fmt.vnd(r.ton))").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                                }
                                if !r.ghi_chu.isEmpty {
                                    Text(r.ghi_chu).font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 3)
                            .swipeActions(edge: .trailing) {
                                if r.nguon == "TAY", let mp = r.ma_phieu, auth.hasPermission("soquy_xoa") {
                                    Button(role: .destructive) {
                                        Task { await deleteVoucher(mp) }
                                    } label: {
                                        Label("Xóa", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Sổ quỹ")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if auth.hasPermission("soquy_ghi") {
                        Menu {
                            Button { addType = "THU" } label: { Label("Lập phiếu thu", systemImage: "plus.circle") }
                            Button { addType = "CHI" } label: { Label("Lập phiếu chi", systemImage: "minus.circle") }
                        } label: {
                            Image(systemName: "plus.circle.fill")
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
            await loadData()
        } catch {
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
                if !errorMsg.isEmpty { Text(errorMsg).foregroundStyle(.red).font(.footnote) }
                DatePicker("Ngày giờ", selection: $date)
                TextField("Số tiền (VNĐ)", text: $amountText)
                    .keyboardType(.numberPad)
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
            .navigationTitle(loai == "THU" ? "Lập phiếu thu" : "Lập phiếu chi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") { Task { await save() } }.disabled(isSaving || amountText.isEmpty)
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
            onSaved()
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
