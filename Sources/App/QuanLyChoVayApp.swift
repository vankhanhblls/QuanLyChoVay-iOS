import SwiftUI

@main
struct QuanLyChoVayApp: App {
    @StateObject private var auth = AuthStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(auth)
                .tint(AppTheme.brandBlue)
                .task {
                    await auth.restoreSession()
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var pulse = false

    var body: some View {
        Group {
            if auth.isRestoring {
                ZStack {
                    AppTheme.heroGradient
                        .ignoresSafeArea()

                    VStack(spacing: 20) {
                        ZStack {
                            Circle()
                                .fill(.white.opacity(0.12))
                                .frame(width: 112, height: 112)
                                .scaleEffect(pulse ? 1.12 : 0.94)
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .fill(.white.opacity(0.18))
                                .frame(width: 82, height: 82)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                                        .strokeBorder(.white.opacity(0.32), lineWidth: 1)
                                )
                            Image(systemName: "building.columns.fill")
                                .font(.system(size: 36, weight: .semibold))
                                .foregroundStyle(.white)
                        }

                        VStack(spacing: 6) {
                            Text("Quản Lý Cho Vay")
                                .font(.title2.weight(.bold))
                                .foregroundStyle(.white)
                            Text("Đang xác thực phiên bảo mật...")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.8))
                        }

                        ProgressView()
                            .tint(.white)
                            .scaleEffect(1.1)
                            .padding(.top, 4)
                    }
                }
                .onAppear {
                    withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                        pulse = true
                    }
                }
            } else if auth.isAuthenticated {
                MainTabView()
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            } else {
                LoginView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.28), value: auth.isAuthenticated)
        .animation(.easeInOut(duration: 0.25), value: auth.isRestoring)
    }
}

struct MainTabView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            if auth.hasPermission("dashboard") {
                DashboardView()
                    .tabItem {
                        Label("Tổng quan", systemImage: selectedTab == 0 ? "chart.pie.fill" : "chart.pie")
                    }
                    .tag(0)
            }
            if auth.hasPermission("hopdong_xem") {
                ContractsView()
                    .tabItem {
                        Label("Khoản vay", systemImage: selectedTab == 1 ? "doc.text.fill" : "doc.text")
                    }
                    .tag(1)
            }
            if auth.hasPermission("khachhang_xem") {
                CustomersView()
                    .tabItem {
                        Label("Khách hàng", systemImage: selectedTab == 2 ? "person.2.fill" : "person.2")
                    }
                    .tag(2)
            }
            if auth.hasPermission("baocao") {
                CashbookView()
                    .tabItem {
                        Label("Sổ quỹ", systemImage: selectedTab == 3 ? "wallet.pass.fill" : "wallet.pass")
                    }
                    .tag(3)
            }
            MoreView()
                .tabItem {
                    Label("Mở rộng", systemImage: selectedTab == 4 ? "square.grid.2x2.fill" : "square.grid.2x2")
                }
                .tag(4)
        }
        .onChange(of: selectedTab) { _ in
            Haptics.light()
        }
    }
}
