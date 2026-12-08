import Foundation
import SwiftUI

enum Fmt {
    private static let vndFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = "."
        f.maximumFractionDigits = 0
        return f
    }()

    static func vnd(_ value: Double) -> String {
        let num = NSNumber(value: round(value))
        return (vndFormatter.string(from: num) ?? "0") + " đ"
    }

    static func shortVND(_ value: Double) -> String {
        let absVal = abs(value)
        if absVal >= 1_000_000_000 {
            return String(format: "%.2f tỷ", value / 1_000_000_000).replacingOccurrences(of: ".", with: ",")
        }
        if absVal >= 1_000_000 {
            return String(format: "%.1f tr", value / 1_000_000).replacingOccurrences(of: ".", with: ",")
        }
        return vnd(value)
    }

    static func isoDate(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.locale = Locale(identifier: "en_US_POSIX")
        return df.string(from: date)
    }

    static func isoDateTime(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd'T'HH:mm"
        df.locale = Locale(identifier: "en_US_POSIX")
        return df.string(from: date)
    }

    static func digitsOnly(_ text: String) -> String {
        text.filter { $0.isNumber }
    }

    static func formatInputMoney(_ text: String) -> String {
        let digits = digitsOnly(text)
        guard let val = Double(digits), val > 0 else { return "" }
        return vndFormatter.string(from: NSNumber(value: val)) ?? digits
    }

    static func colorFromBootstrap(_ name: String) -> Color {
        switch name {
        case "success": return .green
        case "primary": return .blue
        case "warning": return .orange
        case "danger": return .red
        case "info": return .cyan
        default: return .secondary
        }
    }

    static func statusLabel(_ status: String) -> (String, Color) {
        switch status {
        case "DANG_VAY": return ("Đang vay", .orange)
        case "DA_TAT_TOAN": return ("Đã tất toán", .green)
        case "DA_THANH_LY": return ("Đã thanh lý", .gray)
        case "DA_DONG": return ("Đã đóng", .green)
        default: return (status, .secondary)
        }
    }

    static func callPhone(_ phone: String) {
        let cleaned = phone.filter { $0.isNumber || $0 == "+" }
        if let url = URL(string: "tel://\(cleaned)") {
            UIApplication.shared.open(url)
        }
    }

    static func openZalo(_ phone: String) {
        let cleaned = phone.filter { $0.isNumber }
        if let url = URL(string: "https://zalo.me/\(cleaned)") {
            UIApplication.shared.open(url)
        }
    }
}
