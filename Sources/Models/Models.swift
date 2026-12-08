import Foundation

struct SimpleResponse: Codable {
    let ok: Bool?
    let error: String?
    let msg: String?
    let token: String?
    let ma_hd: Int?
    let ma_gd: Int?
    let ma_hop_dong: String?
}

struct LoginResponse: Codable {
    let ok: Bool
    let error: String?
    let token: String?
    let user: String?
    let ho_ten: String?
    let vai_tro: String?
    let ten_vai_tro: String?
    let quyen: [String]?
    let canh_bao_mk_mac_dinh: Bool?
    let shop_name: String?
    let shop_sdt: String?
    let shop_dia_chi: String?
}

struct CreditScore: Codable, Hashable {
    let diem: Int
    let hang: String
    let mau: String
    let so_hd: Int
    let qua_han: Int
}

struct DashboardResponse: Codable {
    let ok: Bool?
    let error: String?
    let kpi: DashboardKPI
    let qua_han: [OverdueItem]
    let tong_qua_han: Int
    let sap_den: [UpcomingItem]
    let nhom: [DebtGroup]
    let chart: [MonthlyPoint]
    let co_cau: [PortfolioMix]
    let top_khach: [TopCustomer]
    let cam_do: PawnSummary
    let gan_day: [RecentTx]
    let chi_phi: [ExpenseItem]
    let muon: LoanAssetStats?
    let cap_nhat: String
}

struct DashboardKPI: Codable {
    let du_no: Double
    let so_hd: Int
    let so_kh: Int
    let ton_quy: Double
    let dao_han: Int
    let lai_thang: Double
    let phi_thang: Double
    let lai_thang_truoc: Double
    let chi_phi: Double
    let loi_nhuan: Double
    let lai_du_thu: Double
    let so_hd_qua_han: Int
    let tong_thieu: Double
    let ty_le_no_xau: Double
}

struct OverdueItem: Codable, Identifiable {
    var id: Int { ma_hd }
    let ma_hd: Int
    let ma: String
    let ten: String
    let sdt: String
    let han_som: String
    let so_ky: Int
    let thieu: Double
    let du_no: Double
    let loai: String
    let tre: Int
}

struct UpcomingItem: Codable, Identifiable {
    var id: String { "\(ma_hd)-\(ky)" }
    let ma_hd: Int
    let ma: String
    let ten: String
    let sdt: String
    let ngay: String
    let con: Int
    let ky: Int
    let thieu: Double
}

struct DebtGroup: Codable, Identifiable {
    var id: String { ten }
    let ten: String
    let so_hd: Int
    let du_no: Double
}

struct MonthlyPoint: Codable, Identifiable {
    var id: String { nhan }
    let nhan: String
    let giai_ngan: Double
    let lai: Double
}

struct PortfolioMix: Codable, Identifiable {
    var id: String { loai }
    let loai: String
    let so_hd: Int
    let du_no: Double
}

struct TopCustomer: Codable, Identifiable {
    var id: String { ten }
    let ten: String
    let so_hd: Int
    let du_no: Double
}

struct PawnSummary: Codable {
    let so_ts: Int
    let gia_tri: Double
    let du_no: Double
    let ltv: Double
}

struct RecentTx: Codable, Identifiable {
    var id: String { "\(ngay)-\(ma)-\(loai)-\(thu)-\(chi)" }
    let ngay: String
    let loai: String
    let ma: String
    let ten: String
    let thu: Double
    let chi: Double
}

struct ExpenseItem: Codable, Identifiable {
    let id: Int
    let ngay: String
    let nd: String
    let nhom: String
    let tien: Double
}

struct LoanAssetStats: Codable {
    let dang: Int
    let qua_han: Int
    let sap_han: Int
    let gia_tri: Double
}

struct CustomersResponse: Codable {
    let ok: Bool
    let items: [CustomerItem]
}

struct CustomerItem: Codable, Identifiable {
    var id: Int { ma_kh }
    let ma_kh: Int
    let ho_ten: String
    let dien_thoai: String
    let cccd: String
    let ngay_tao: String
    let gioi_tinh: String
    let ngay_sinh: String
    let dia_chi: String
    let uy_tin: CreditScore
}

struct ContractsListResponse: Codable {
    let ok: Bool
    let tong: ContractTotals
    let items: [ContractSummary]
    let khach_hang: [SimpleCustomer]
    let goi_lai: [InterestPlan]
    let ds_dvt: [SimpleOption]
    let ds_dk: [TermOption]
    let ds_rac: [TrashContract]
}

struct ContractTotals: Codable {
    let du_no: Double
    let dang_vay: Int
    let qua_han: Int
    let sap_han: Int
    let lai_thu: Double
    let ts_giu: Int
    let gia_ts: Double
    let lai_hom_nay: Double
}

struct SimpleCustomer: Codable, Identifiable {
    var id: Int { ma_kh }
    let ma_kh: Int
    let ho_ten: String
    let cccd: String
}

struct InterestPlan: Codable, Identifiable {
    let id: Int
    let ten: String
    let kieu: String
    let muc: Double
}

struct SimpleOption: Codable, Identifiable {
    let id: Int
    let ten: String
}

struct TermOption: Codable, Identifiable {
    let id: Int
    let ten: String
    let loai: String
}

struct TrashContract: Codable, Identifiable {
    var id: Int { ma_rac }
    let ma_rac: Int
    let ma_hd: Int
    let ma_hop_dong: String
    let ten_kh: String
    let loai_hd: String
    let so_tien_vay: Double
    let so_giao_dich: Int
    let ngay_xoa: String
    let nguoi_xoa: String
}

struct ContractStats: Codable {
    let qua_han: Int
    let da_thu_lai: Double
    let da_thu_tong: Double
    let con_phai_thu: Double
    let ky_tiep_id: Int?
    let ky_tiep_so: Int?
    let han_tiep: String
    let tien_tiep: Double
    let ngay_ky_tiep: Int?
    let sap_han: Bool
    let tong_lai_dk: Double
    let da_tra_truoc: Double
    let phat_goi_y: Double
    let lai_nam: Double
    let vuot_tran: Bool
    let lai_hom_nay: Double
    let tat_toan_hom_nay: Double
    let ct_hom_nay: [String]
    let ngay_con: Int
    let tien_do: Int
}

struct ContractSummary: Codable, Identifiable {
    var id: Int { ma_hd }
    let ma_hd: Int
    let ma_hop_dong: String
    let ho_ten: String
    let ma_kh: Int
    let so_tien_vay: Double
    let du_no: Double
    let goi_lai: String
    let ngay_lap: String
    let ngay_hen_tra: String
    let ngay_hen_iso: String
    let trang_thai: String
    let cccd: String
    let dien_thoai: String
    let loai_hd: String
    let tai_san_ten: String
    let uy_tin: CreditScore?
    let tk: ContractStats
}

struct ContractDetailResponse: Codable {
    let ok: Bool
    let hd: ContractFull
    let tk: ContractStats
    let lich: [ScheduleRow]
    let giao_dich: [TransactionRow]
    let tai_san: [CollateralRow]
    let dieu_khoan: [ContractTermRow]
    let nhac_no: [ReminderRow]
}

struct ContractFull: Codable {
    let ma_hd: Int
    let ma_hop_dong: String
    let ho_ten: String
    let ma_kh: Int
    let so_tien_vay: Double
    let du_no: Double
    let goi_lai: String
    let kieu_lai: String
    let muc_lai: Double
    let ngay_lap: String
    let ngay_hen_tra: String
    let ngay_tat_toan: String
    let thoi_gian_vay: Int
    let dv_thoi_gian_vay: String
    let ky_dong_lai: Int
    let dv_ky_dong_lai: String
    let trang_thai: String
    let cccd: String
    let dien_thoai: String
    let loai_hd: String
    let phi_ho_so: Double
    let nguoi_bao_lanh: String
    let ghi_chu: String
    let uy_tin: CreditScore?
}

struct ScheduleRow: Codable, Identifiable {
    var id: Int { ma_ky }
    let ma_ky: Int
    let ky_thu: Int
    let tu_ngay: String
    let den_han: String
    let den_han_iso: String
    let so_ngay: Int
    let tien_goc: Double
    let tien_lai: Double
    let tong_tien: Double
    let da_tra: Double
    let con_thieu: Double
    let trang_thai: String
    let ngay_thu: String
    let loai_ky: String
    let cong_thuc: String
    let qua_han: Bool
}

struct TransactionRow: Codable, Identifiable {
    var id: Int { ma_gd }
    let ma_gd: Int
    let loai: String
    let ten_loai: String
    let ngay: String
    let goc_doi: Double
    let lai: Double
    let thu: Double
    let chi: Double
    let du_no_sau: Double
    let ghi_chu: String
    let link_phieu: String
}

struct CollateralRow: Codable, Identifiable {
    var id: Int { ma_ts }
    let ma_ts: Int
    let ten: String
    let so_luong: Double
    let dvt: String
    let seri: String
    let gia_tri: Double
    let mo_ta: String
    let trang_thai: String
}

struct ContractTermRow: Codable, Identifiable {
    let id: Int
    let ten: String
    let ghi_chu: String
}

struct ReminderRow: Codable, Identifiable {
    var id: Int { ma_nn }
    let ma_nn: Int
    let kenh: String
    let noi_dung: String
    let ngay_hen_moi: String
    let nguoi_tao: String
    let ngay_tao: String
}

struct SchedulePreviewResponse: Codable {
    let ok: Bool
    let error: String?
    let han: String?
    let lai_nam: Double?
    let vuot_tran: Bool?
    let tong_lai: Double?
    let tong_phai_tra: Double?
    let rows: [SchedulePreviewRow]?
}

struct SchedulePreviewRow: Codable, Identifiable {
    var id: Int { ky }
    let ky: Int
    let tu: String
    let den: String
    let so_ngay: Int
    let goc: Double
    let lai: Double
    let tong: Double
    let cong_thuc: String
}

struct OperationPreviewResponse: Codable {
    let ok: Bool
    let error: String?
    let loai: String?
    let tu_ngay: String?
    let ngay: String?
    let han_cu: String?
    let han_moi: String?
    let du_no: Double?
    let lai: Double?
    let giam_tru: Double?
    let lai_thu: Double?
    let goc_tra: Double?
    let tien_chi: Double?
    let goc_moi: Double?
    let tong_thu: Double?
    let da_tra_truoc: Double?
}

struct CashbookResponse: Codable {
    let ok: Bool
    let tu: String
    let den: String
    let ton_dau: Double
    let tong: CashbookTotals
    let items: [CashbookItem]
    let nhom_phieu: [String: [String]]
}

struct CashbookTotals: Codable {
    let thu: Double
    let chi: Double
    let lai: Double
    let phi: Double
    let thu_tay: Double
    let chi_tay: Double
    let ton_cuoi: Double
}

struct CashbookItem: Codable, Identifiable {
    var id: String { so_phieu }
    let ma_gd: Int?
    let ma_phieu: Int?
    let so_phieu: String
    let ngay: String
    let gio: String
    let nguon: String
    let loai: String
    let ma_hop_dong: String
    let ho_ten: String
    let nghiep_vu: String
    let thu: Double
    let chi: Double
    let ton: Double
    let ghi_chu: String
    let nguoi_lap: String
}

struct LoanAssetsResponse: Codable {
    let ok: Bool
    let kpi: LoanAssetKPI
    let items: [LoanAssetItem]
}

struct LoanAssetKPI: Codable {
    let dang: Int
    let qua_han: Int
    let sap_han: Int
    let gia_tri: Double
    let da_tra: Int
}

struct LoanAssetItem: Codable, Identifiable {
    var id: Int { ma_muon }
    let ma_muon: Int
    let ma_phieu: String
    let ten_nguoi: String
    let dien_thoai: String
    let ten_tai_san: String
    let so_luong: Double
    let so_seri: String
    let gia_tri: Double
    let tinh_trang_muon: String
    let giu_lai: String
    let ngay_muon: String
    let ngay_muon_iso: String
    let han_tra: String
    let han_tra_iso: String
    let ngay_tra: String
    let tinh_trang_tra: String
    let tien_den_bu: Double
    let trang_thai: String
    let ghi_chu: String
    let con_ngay: Int?
}

struct CategoriesResponse: Codable {
    let ok: Bool
    let items: [CategoryItem]
}

struct CategoryItem: Codable, Identifiable {
    let id: Int
    let loai: String
    let ten: String
    let ghichu: String
    let kieu_tinh_lai: String
    let muc_lai: Double?
}

struct AuditLogResponse: Codable {
    let ok: Bool
    let items: [AuditLogItem]
}

struct AuditLogItem: Codable, Identifiable {
    var id: Int { ma_nk }
    let ma_nk: Int
    let thoi_gian: String
    let nguoi_dung: String
    let hanh_dong: String
    let doi_tuong: String
    let chi_tiet: String
    let ip: String
    let ket_qua: String
}

struct PermissionsResponse: Codable {
    let ok: Bool
    let me: String
    let users: [UserAccount]
    let vai_tro: [String: String]
}

struct UserAccount: Codable, Identifiable {
    let id: Int
    let ten: String
    let ho_ten: String
    let vai_tro: String
    let ten_vai_tro: String
    let kich_hoat: Bool
}

struct ShopSettingsResponse: Codable {
    let ok: Bool
    let ten_cua_hang: String
    let chu_cua_hang: String
    let dien_thoai: String
    let dia_chi: String
}

struct BackupInfoResponse: Codable {
    let ok: Bool
    let co_aesgcm: Bool
    let bang: [BackupTableCount]
}

struct BackupTableCount: Codable, Identifiable {
    var id: String { bang }
    let bang: String
    let so_dong: Int
}

struct BackupExportResponse: Codable {
    let ok: Bool
    let error: String?
    let filename: String?
    let backup: BackupPayload?
}

struct BackupPayload: Codable {
    let format: String
    let cipher: String
    let sha256_plain: String
    let payload: String
}
