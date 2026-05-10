// HomeView.swift
// BasketballAI — App home screen / tab root

import SwiftUI

struct HomeView: View {
    @StateObject private var store = SessionStore()
    @State private var startTraining = false

    var body: some View {
        TabView {
            // ── Training Tab ──
            trainingTab
                .tabItem {
                    Label("训练", systemImage: "basketball.fill")
                }

            // ── History Tab ──
            HistoryView(store: store)
                .tabItem {
                    Label("历史", systemImage: "chart.bar.fill")
                }
        }
        .accentColor(.orange)
        .fullScreenCover(isPresented: $startTraining) {
            let vm = SessionViewModel(store: store)
            CameraSessionView(vm: vm)
        }
    }

    // MARK: - Training Tab
    private var trainingTab: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // ── Hero Banner ──
                    heroBanner

                    // ── Quick Stats ──
                    if !store.sessions.isEmpty {
                        quickStatsSection
                    }

                    // ── Start Training Button ──
                    Button(action: { startTraining = true }) {
                        HStack(spacing: 12) {
                            Image(systemName: "camera.fill")
                                .font(.title2)
                            Text("开始训练")
                                .font(.title2.bold())
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                        .background(
                            LinearGradient(
                                colors: [Color.orange, Color(red: 0.9, green: 0.4, blue: 0.1)],
                                startPoint: .leading, endPoint: .trailing
                            )
                        )
                        .cornerRadius(18)
                        .shadow(color: .orange.opacity(0.4), radius: 12, y: 4)
                    }
                    .padding(.horizontal, 20)

                    // ── Feature Cards ──
                    featureGrid

                    // ── Recent Session ──
                    if let recent = store.sessions.first {
                        recentSession(recent)
                    }

                    Spacer(minLength: 30)
                }
                .padding(.top, 10)
            }
            .navigationTitle("BasketballAI")
            .navigationBarTitleDisplayMode(.large)
            .background(Color(uiColor: .systemGroupedBackground))
        }
    }

    // MARK: - Hero Banner
    private var heroBanner: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.08, green: 0.10, blue: 0.22),
                         Color(red: 0.12, green: 0.06, blue: 0.18)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )

            VStack(spacing: 10) {
                Text("🏀")
                    .font(.system(size: 52))
                Text("AI 篮球训练助手")
                    .font(.system(size: 22, weight: .black))
                    .foregroundColor(.white)
                Text("实时检测 · 热区分析 · 智能建议")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding(.vertical, 30)
        }
        .cornerRadius(20)
        .padding(.horizontal, 16)
    }

    // MARK: - Quick Stats
    private var quickStatsSection: some View {
        let allShots = store.sessions.flatMap(\.shots)
        let totalAttempts = allShots.count
        let totalMakes    = allShots.filter(\.isMade).count
        let pct = totalAttempts > 0 ? Double(totalMakes) / Double(totalAttempts) : 0

        return HStack(spacing: 0) {
            quickStat(label: "总出手", value: "\(totalAttempts)")
            Divider().frame(height: 40)
            quickStat(label: "总进球", value: "\(totalMakes)")
            Divider().frame(height: 40)
            quickStat(label: "命中率",
                      value: totalAttempts > 0 ? "\(Int(pct * 100))%" : "—",
                      color: pct >= 0.45 ? .green : .orange)
            Divider().frame(height: 40)
            quickStat(label: "训练次数", value: "\(store.sessions.count)")
        }
        .padding(.vertical, 14)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private func quickStat(label: String, value: String, color: Color = .primary) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(color)
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Feature Grid
    private var featureGrid: some View {
        LazyVGrid(
            columns: [GridItem(.flexible()), GridItem(.flexible())],
            spacing: 12
        ) {
            featureCard(icon: "figure.basketball",  color: .orange,
                        title: "姿态检测",  desc: "Vision AI 分析投篮动作")
            featureCard(icon: "map.fill",            color: .blue,
                        title: "热区地图",  desc: "可视化各区域投篮效率")
            featureCard(icon: "timer",               color: .purple,
                        title: "出手时间",  desc: "精准测量每次出手速率")
            featureCard(icon: "sparkles",            color: .green,
                        title: "AI 建议",   desc: "基于数据的训练指导")
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private func featureCard(icon: String, color: Color, title: String, desc: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .padding(10)
                .background(color.opacity(0.12))
                .cornerRadius(10)
            Text(title).font(.subheadline.bold())
            Text(desc).font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(14)
    }

    // MARK: - Recent Session
    @ViewBuilder
    private func recentSession(_ session: TrainingSession) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("最近训练")
                .font(.headline)
                .padding(.horizontal, 16)
            SessionRowView(session: session)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color(uiColor: .secondarySystemGroupedBackground))
                .cornerRadius(16)
                .padding(.horizontal, 16)
        }
    }
}

#Preview {
    HomeView()
}
