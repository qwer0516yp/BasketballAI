// HistoryView.swift
// BasketballAI — Training history list + trend chart

import SwiftUI

struct HistoryView: View {
    @ObservedObject var store: SessionStore
    @State private var selectedSession: TrainingSession?
    @State private var showDeleteAlert = false
    @State private var pendingDelete: TrainingSession?

    var body: some View {
        NavigationView {
            Group {
                if store.sessions.isEmpty {
                    emptyState
                } else {
                    List {
                        // ── Trend Summary ──
                        if store.sessions.count >= 2 {
                            Section("投篮趋势") {
                                TrendChartView(sessions: store.sessions)
                                    .frame(height: 140)
                                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                            }
                        }

                        // ── Session Cards ──
                        Section("历史训练（\(store.sessions.count) 次）") {
                            ForEach(store.sessions) { session in
                                SessionRowView(session: session)
                                    .contentShape(Rectangle())
                                    .onTapGesture { selectedSession = session }
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        Button(role: .destructive) {
                                            pendingDelete = session
                                            showDeleteAlert = true
                                        } label: {
                                            Label("删除", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("训练历史")
            .sheet(item: $selectedSession) { session in
                SessionSummaryView(session: session)
            }
            .alert("确认删除？", isPresented: $showDeleteAlert, presenting: pendingDelete) { session in
                Button("删除", role: .destructive) { store.delete(id: session.id) }
                Button("取消", role: .cancel) {}
            } message: { session in
                Text("将永久删除「\(session.title)」的所有数据。")
            }
        }
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "basketball")
                .font(.system(size: 60))
                .foregroundColor(.orange.opacity(0.6))
            Text("暂无训练记录")
                .font(.title2.bold())
            Text("开始第一次训练，记录你的投篮数据！")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(40)
    }
}

// MARK: - Session Row
struct SessionRowView: View {
    let session: TrainingSession

    var body: some View {
        HStack(spacing: 14) {
            // Mini heatmap
            MiniHeatmapView(session: session, size: 70)
                .cornerRadius(8)
                .shadow(color: .black.opacity(0.15), radius: 4)

            VStack(alignment: .leading, spacing: 4) {
                Text(session.title)
                    .font(.subheadline.bold())
                    .lineLimit(1)

                HStack(spacing: 12) {
                    statLabel(value: "\(session.totalMakes)/\(session.totalAttempts)",
                              label: "进球/出手")
                    if session.totalAttempts > 0 {
                        statLabel(value: "\(Int(session.shootingPercentage * 100))%",
                                  label: "命中率",
                                  color: percentColor(session.shootingPercentage))
                    }
                    if session.threePointAttempts > 0 {
                        statLabel(value: "\(Int(session.threePointPercentage * 100))%",
                                  label: "三分率")
                    }
                }

                Text(formattedDate(session.startTime))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Chevron
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private func statLabel(value: String, label: String, color: Color = .primary) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 9))
                .foregroundColor(.secondary)
        }
    }

    private func percentColor(_ pct: Double) -> Color {
        if pct >= 0.50 { return .green   }
        if pct >= 0.35 { return .orange  }
        return .red
    }

    private func formattedDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Trend Chart
struct TrendChartView: View {
    let sessions: [TrainingSession]

    private var points: [(index: Int, pct: Double, attempts: Int)] {
        Array(sessions.reversed().prefix(10).enumerated()).map { i, s in
            (index: i, pct: s.shootingPercentage, attempts: s.totalAttempts)
        }
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let maxPct = max(points.map(\.pct).max() ?? 1, 0.01)

            ZStack(alignment: .bottomLeading) {
                // Grid lines
                ForEach([0.25, 0.5, 0.75], id: \.self) { pct in
                    Path { p in
                        let y = h - h * CGFloat(pct / maxPct)
                        p.move(to:    CGPoint(x: 0, y: y))
                        p.addLine(to: CGPoint(x: w, y: y))
                    }
                    .stroke(Color.secondary.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [4]))
                }

                // Line path
                if points.count >= 2 {
                    let step = w / CGFloat(points.count - 1)
                    Path { p in
                        for (i, point) in points.enumerated() {
                            let x = CGFloat(i) * step
                            let y = h - h * CGFloat(point.pct / maxPct)
                            if i == 0 { p.move(to: CGPoint(x: x, y: y)) }
                            else       { p.addLine(to: CGPoint(x: x, y: y)) }
                        }
                    }
                    .stroke(Color.orange, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))

                    // Dots
                    ForEach(points, id: \.index) { point in
                        let x = CGFloat(point.index) * step
                        let y = h - h * CGFloat(point.pct / maxPct)
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 8, height: 8)
                            .position(x: x, y: y)
                        Text("\(Int(point.pct * 100))%")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.secondary)
                            .position(x: x, y: y - 12)
                    }
                }
            }
        }
    }
}
