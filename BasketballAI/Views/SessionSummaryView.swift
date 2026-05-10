// SessionSummaryView.swift
// BasketballAI — Post-session report with heatmap + coaching tips

import SwiftUI
import Charts

struct SessionSummaryView: View {
    let session: TrainingSession
    let statisticsService = StatisticsService()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // ── Hero Score Card ──
                    heroCard

                    // ── Key Metrics Row ──
                    metricsGrid

                    // ── Heatmap ──
                    sectionCard(title: "投篮热区") {
                        CourtHeatmapView(session: session, showLegend: true, interactive: true)
                            .padding(.top, 8)
                            .frame(height: UIScreen.main.bounds.width - 40)
                    }

                    // ── Shot Distribution Chart ──
                    if session.totalAttempts > 0 {
                        sectionCard(title: "区域分布") {
                            ZoneBarChart(session: session)
                        }
                    }

                    // ── Coaching Tips ──
                    let tips = statisticsService.coachingTips(for: session)
                    if !tips.isEmpty {
                        sectionCard(title: "AI 训练建议") {
                            VStack(spacing: 10) {
                                ForEach(tips) { tip in
                                    CoachingTipRow(tip: tip)
                                }
                            }
                        }
                    }

                    // ── Shot Timeline ──
                    if !session.shots.isEmpty {
                        sectionCard(title: "投篮时间线") {
                            ShotTimeline(shots: session.shots)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .navigationTitle(session.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .background(Color(uiColor: .systemGroupedBackground))
        }
    }

    // MARK: - Hero Card
    private var heroCard: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.1, green: 0.15, blue: 0.3),
                         Color(red: 0.05, green: 0.07, blue: 0.18)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )

            VStack(spacing: 12) {
                Text(session.title)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
                    .kerning(1)

                HStack(alignment: .lastTextBaseline, spacing: 8) {
                    Text("\(session.totalMakes)")
                        .font(.system(size: 72, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Text("/\(session.totalAttempts)")
                        .font(.system(size: 32, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                }

                HStack(spacing: 24) {
                    miniStat(label: "命中率",
                             value: session.totalAttempts > 0
                                ? "\(Int(session.shootingPercentage * 100))%" : "—")
                    miniStat(label: "三分",
                             value: session.threePointAttempts > 0
                                ? "\(session.threePointMakes)/\(session.threePointAttempts)" : "—")
                    miniStat(label: "总得分",
                             value: "\(session.totalPoints)分")
                    miniStat(label: "时长",
                             value: durationString(session.duration))
                }

                // Streak badges
                HStack(spacing: 12) {
                    streakBadge(label: "最佳连续进球", value: session.bestMakeStreak, emoji: "🔥")
                    streakBadge(label: "出手频率", value: nil, rate: session.shotRate, emoji: "⚡")
                }
            }
            .padding(20)
        }
        .cornerRadius(18)
    }

    @ViewBuilder
    private func miniStat(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text(label)
                .font(.caption2)
                .foregroundColor(.white.opacity(0.6))
        }
    }

    @ViewBuilder
    private func streakBadge(label: String, value: Int?, rate: Double? = nil, emoji: String) -> some View {
        HStack(spacing: 6) {
            Text(emoji)
            VStack(alignment: .leading, spacing: 0) {
                if let v = value {
                    Text("\(v) 次").font(.system(size: 13, weight: .bold)).foregroundColor(.white)
                } else if let r = rate {
                    Text(String(format: "%.1f 次/分", r))
                        .font(.system(size: 13, weight: .bold)).foregroundColor(.white)
                }
                Text(label).font(.caption2).foregroundColor(.white.opacity(0.6))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.1))
        .cornerRadius(10)
    }

    // MARK: - Metrics Grid
    private var metricsGrid: some View {
        LazyVGrid(
            columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
            spacing: 12
        ) {
            metricCard(label: "平均出手时间",  value: String(format: "%.2fs", session.avgReleaseTime))
            metricCard(label: "平均出手角度",  value: String(format: "%.0f°", session.avgReleaseAngle))
            metricCard(label: "平均腿部角度",  value: String(format: "%.0f°", session.avgLegAngle))
            metricCard(label: "平均出手高度",  value: String(format: "%.1f ft", session.avgReleaseHeight))
            metricCard(label: "平均球速",      value: String(format: "%.1f mph", session.avgShotSpeed))
            metricCard(label: "三分命中率",    value: session.threePointAttempts > 0
                ? "\(Int(session.threePointPercentage * 100))%" : "—")
        }
    }

    @ViewBuilder
    private func metricCard(label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(12)
    }

    // MARK: - Section Card Wrapper
    @ViewBuilder
    private func sectionCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .padding(.horizontal, 4)
            content()
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    // MARK: - Helpers
    private func durationString(_ t: TimeInterval) -> String {
        let m = Int(t) / 60
        let s = Int(t) % 60
        return String(format: "%d:%02d", m, s)
    }
}

// MARK: - Zone Bar Chart
struct ZoneBarChart: View {
    let session: TrainingSession

    private var topZones: [ZoneStats] {
        session.allZoneStats
            .filter { $0.attempts > 0 }
            .sorted { $0.attempts > $1.attempts }
            .prefix(6)
            .map { $0 }
    }

    var body: some View {
        VStack(spacing: 8) {
            ForEach(topZones, id: \.zone) { stats in
                HStack(spacing: 8) {
                    Text(stats.zone.rawValue)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(width: 80, alignment: .trailing)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.secondary.opacity(0.15))
                                .frame(height: 22)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(barColor(stats))
                                .frame(width: geo.size.width * CGFloat(stats.percentage), height: 22)
                        }
                    }
                    .frame(height: 22)

                    Text(stats.attempts > 0 ? "\(Int(stats.percentage * 100))%" : "—")
                        .font(.caption.bold())
                        .frame(width: 36, alignment: .trailing)
                }
            }
        }
    }

    private func barColor(_ stats: ZoneStats) -> Color {
        if stats.percentage >= 0.50 { return .green   }
        if stats.percentage >= 0.35 { return .orange  }
        return .red
    }
}

// MARK: - Coaching Tip Row
struct CoachingTipRow: View {
    let tip: CoachingTip

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: tip.icon)
                .font(.system(size: 20))
                .foregroundColor(priorityColor)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(tip.title)
                    .font(.subheadline.bold())
                Text(tip.body)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(priorityColor.opacity(0.08))
        .cornerRadius(10)
    }

    private var priorityColor: Color {
        switch tip.priority {
        case .high:   return .red
        case .medium: return .orange
        case .low:    return .green
        }
    }
}

// MARK: - Shot Timeline
struct ShotTimeline: View {
    let shots: [Shot]

    private let circleSize: CGFloat = 20
    private let spacing: CGFloat    = 6

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: spacing) {
                ForEach(Array(shots.enumerated()), id: \.element.id) { idx, shot in
                    VStack(spacing: 3) {
                        Circle()
                            .fill(shot.isMade ? Color.green : Color.red.opacity(0.7))
                            .frame(width: circleSize, height: circleSize)
                            .overlay(
                                Text("\(idx + 1)")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundColor(.white)
                            )
                        Text(shot.zone.rawValue.prefix(2))
                            .font(.system(size: 8))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.horizontal, 4)
        }
    }
}
