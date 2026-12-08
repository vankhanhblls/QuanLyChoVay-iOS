import SwiftUI

@main
struct QuanLyChoVayApp: App {
    @StateObject private var auth = AuthStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(auth)
                .task {
                    await auth.restoreSession()
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var auth: AuthStore

    var body: some View {
        Group {
            if auth.isRestoring {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Đang kết nối hệ thống...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else if auth.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .animation(.easeInOut(duration: 0.25), value: auth.isAuthenticated)
    }
}

struct MainTabView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            if auth.hasPermission("dashboard") {
                DashboardView()
                    .tabItem { Label("Tổng quan", systemImage: "chart.pie.fill") }
                    .tag(0)
            }
            if auth.hasPermission("hopdong_xem") {
                ContractsView()
                    .tabItem { Label("Khoản vay", systemImage: "doc.text.fill") }
                    .tag(1)
            }
            if auth.hasPermission("khachhang_xem") {
                CustomersView()
                    .tabItem { Label("Khách hàng", systemImage: "person.2.fill") }
                    .tag(2)
            }
            if auth.hasPermission("baocao") {
                CashbookView()
                    .tabItem { Label("Sổ quỹ", systemImage: "wallet.pass.fill") }
                    .tag(3)
            }
            MoreView()
                .tabItem { Label("Mở rộng", systemImage: "square.grid.2x2.fill") }
                .tag(4)
        }
    }
}
