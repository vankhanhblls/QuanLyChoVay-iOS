import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case unauthorized
    case notFound(String)
    case server(String)
    case decoding(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Địa chỉ máy chủ không hợp lệ."
        case .unauthorized:
            return "Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại."
        case .notFound(let url):
            return "Không tìm thấy API đăng nhập (HTTP 404) tại \(url). Kiểm tra lại địa chỉ máy chủ (không kèm /login) hoặc đảm bảo máy chủ đã chạy bản app.py mới nhất có /api/mobile/login."
        case .server(let msg):
            return msg
        case .decoding(let msg):
            return "Lỗi đọc dữ liệu: \(msg)"
        }
    }
}

@MainActor
final class AuthStore: ObservableObject {
    @Published var isAuthenticated = false
    @Published var isRestoring = true
    @Published var serverURL: String
    @Published var username = ""
    @Published var fullName = ""
    @Published var role = ""
    @Published var roleName = ""
    @Published var shopName = "Quản Lý Cho Vay"
    @Published var shopPhone = ""
    @Published var shopAddress = ""
    @Published var permissions: Set<String> = []
    @Published var defaultPasswordWarning = false

    private(set) var token: String = ""

    private static let knownWebSuffixes = [
        "/api/mobile/login",
        "/api/mobile/me",
        "/api/mobile",
        "/login",
        "/logout",
        "/dashboard",
        "/hopdong",
        "/khachhang",
        "/soquy",
        "/muontaisan",
        "/danhmuc",
        "/caidat",
        "/phanquyen",
        "/nhatky",
        "/saoluu",
        "/tra_cuu",
        "/index.html"
    ]

    init() {
        self.serverURL = KeychainHelper.read(forKey: "server_url") ?? "http://192.168.1.177:5052"
        self.token = KeychainHelper.read(forKey: "auth_token") ?? ""
    }

    func hasPermission(_ code: String) -> Bool {
        role == "ADMIN" || permissions.contains(code)
    }

    static func sanitizeServerURL(_ raw: String) -> String {
        var u = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        u = u.replacingOccurrences(of: " ", with: "")
        guard !u.isEmpty else { return "" }
        if !u.lowercased().hasPrefix("http://") && !u.lowercased().hasPrefix("https://") {
            u = "http://" + u
        }
        if var comps = URLComponents(string: u) {
            comps.query = nil
            comps.fragment = nil
            var path = comps.path
            while path.hasSuffix("/") {
                path.removeLast()
            }
            let lowerPath = path.lowercased()
            for suffix in knownWebSuffixes {
                if lowerPath.hasSuffix(suffix) {
                    path = String(path.dropLast(suffix.count))
                    while path.hasSuffix("/") {
                        path.removeLast()
                    }
                    break
                }
            }
            comps.path = path
            if let cleaned = comps.string {
                var result = cleaned
                while result.hasSuffix("/") {
                    result.removeLast()
                }
                return result
            }
        }
        while u.hasSuffix("/") { u.removeLast() }
        return u
    }

    private static func rootOrigin(of urlString: String) -> String? {
        guard var comps = URLComponents(string: urlString),
              comps.scheme != nil,
              comps.host != nil,
              !comps.path.isEmpty,
              comps.path != "/" else {
            return nil
        }
        comps.path = ""
        comps.query = nil
        comps.fragment = nil
        return comps.string
    }

    func normalizedBaseURL() -> String {
        Self.sanitizeServerURL(serverURL)
    }

    func testConnection(server: String) async -> (ok: Bool, message: String) {
        let cleaned = Self.sanitizeServerURL(server)
        guard !cleaned.isEmpty, let url = URL(string: cleaned + "/api/mobile/me") else {
            return (false, "Địa chỉ máy chủ không hợp lệ.")
        }
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.timeoutInterval = 12
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        do {
            let (_, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse else {
                return (false, "Không nhận được phản hồi HTTP từ máy chủ.")
            }
            if http.statusCode == 200 || http.statusCode == 401 {
                return (true, "Kết nối thành công tới \(cleaned)")
            }
            if http.statusCode == 404 {
                if let origin = Self.rootOrigin(of: cleaned),
                   let originURL = URL(string: origin + "/api/mobile/me") {
                    var fallbackReq = URLRequest(url: originURL)
                    fallbackReq.httpMethod = "GET"
                    fallbackReq.timeoutInterval = 12
                    if let (_, fbResp) = try? await URLSession.shared.data(for: fallbackReq),
                       let fbHttp = fbResp as? HTTPURLResponse,
                       fbHttp.statusCode == 200 || fbHttp.statusCode == 401 {
                        return (true, "Tìm thấy máy chủ tại \(origin) (sẽ tự động dùng địa chỉ này).")
                    }
                }
                return (false, "Máy chủ phản hồi HTTP 404 tại \(url.absoluteString). Hãy kiểm tra máy chủ đã chạy bản app.py có /api/mobile/ chưa.")
            }
            return (false, "Máy chủ phản hồi HTTP \(http.statusCode) tại \(url.absoluteString).")
        } catch {
            return (false, "Không thể kết nối: \(error.localizedDescription)")
        }
    }

    func restoreSession() async {
        isRestoring = true
        defer { isRestoring = false }
        guard !token.isEmpty else {
            isAuthenticated = false
            return
        }
        do {
            let res: LoginResponse = try await request("/api/mobile/me")
            if res.ok {
                applySession(res, newToken: nil)
            } else {
                clearSession()
            }
        } catch {
            clearSession()
        }
    }

    func login(server: String, user: String, pass: String) async throws {
        let cleaned = Self.sanitizeServerURL(server)
        guard !cleaned.isEmpty else { throw APIError.invalidURL }
        serverURL = cleaned
        KeychainHelper.save(cleaned, forKey: "server_url")
        let body: [String: Any] = ["username": user, "password": pass]
        do {
            let res: LoginResponse = try await request("/api/mobile/login", method: "POST", body: body, requiresAuth: false)
            if !res.ok {
                throw APIError.server(res.error ?? "Đăng nhập thất bại.")
            }
            applySession(res, newToken: res.token)
        } catch APIError.notFound(let failedURL) {
            if let origin = Self.rootOrigin(of: cleaned) {
                serverURL = origin
                KeychainHelper.save(origin, forKey: "server_url")
                let res: LoginResponse = try await request("/api/mobile/login", method: "POST", body: body, requiresAuth: false)
                if !res.ok {
                    throw APIError.server(res.error ?? "Đăng nhập thất bại.")
                }
                applySession(res, newToken: res.token)
                return
            }
            throw APIError.notFound(failedURL)
        }
    }

    func logout() async {
        if !token.isEmpty {
            let _: SimpleResponse? = try? await request("/api/mobile/logout", method: "POST")
        }
        clearSession()
    }

    func updateToken(_ newToken: String) {
        token = newToken
        KeychainHelper.save(newToken, forKey: "auth_token")
        defaultPasswordWarning = false
    }

    func clearSession() {
        token = ""
        KeychainHelper.delete(forKey: "auth_token")
        isAuthenticated = false
        username = ""
        fullName = ""
        role = ""
        roleName = ""
        permissions = []
        defaultPasswordWarning = false
    }

    private func applySession(_ res: LoginResponse, newToken: String?) {
        if let tk = newToken, !tk.isEmpty {
            token = tk
            KeychainHelper.save(tk, forKey: "auth_token")
        }
        username = res.user ?? username
        fullName = res.ho_ten ?? username
        role = res.vai_tro ?? ""
        roleName = res.ten_vai_tro ?? ""
        shopName = res.shop_name ?? "Quản Lý Cho Vay"
        shopPhone = res.shop_sdt ?? ""
        shopAddress = res.shop_dia_chi ?? ""
        permissions = Set(res.quyen ?? [])
        if let warn = res.canh_bao_mk_mac_dinh {
            defaultPasswordWarning = warn
        }
        isAuthenticated = true
    }

    func request<T: Decodable>(
        _ path: String,
        method: String = "GET",
        body: [String: Any]? = nil,
        requiresAuth: Bool = true
    ) async throws -> T {
        let base = normalizedBaseURL()
        guard !base.isEmpty, let url = URL(string: base + path) else { throw APIError.invalidURL }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 25
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if requiresAuth && !token.isEmpty {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body = body {
            req.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.server("Không nhận được phản hồi từ máy chủ.")
        }
        if http.statusCode == 401 {
            if requiresAuth { clearSession() }
            if let errObj = try? JSONDecoder().decode(SimpleResponse.self, from: data), let msg = errObj.error {
                throw APIError.server(msg)
            }
            throw APIError.unauthorized
        }
        if http.statusCode == 404 {
            if let errObj = try? JSONDecoder().decode(SimpleResponse.self, from: data), let msg = errObj.error ?? errObj.msg {
                throw APIError.server(msg)
            }
            throw APIError.notFound(url.absoluteString)
        }
        if http.statusCode >= 400 {
            if let errObj = try? JSONDecoder().decode(SimpleResponse.self, from: data), let msg = errObj.error ?? errObj.msg {
                throw APIError.server(msg)
            }
            throw APIError.server("Lỗi máy chủ (HTTP \(http.statusCode)).")
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.decoding(error.localizedDescription)
        }
    }
}
