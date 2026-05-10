// StatisticsService.swift
// BasketballAI — Aggregation, trends, and recommendations

import Foundation
import Combine

final class StatisticsService {

    // MARK: - Per-session summary
    func summary(for session: TrainingSession) -> SessionSummary {
        SessionSummary(session: session)
    }

    // MARK: - Trend across sessions
    func shootingTrend(sessions: [TrainingSession]) -> [TrendPoint] {
        sessions
            .sorted { $0.startTime < $1.startTime }
            .map { session in
                TrendPoint(
                    date:       session.startTime,
                    percentage: session.shootingPercentage,
                    attempts:   session.totalAttempts,
                    makes:      session.totalMakes
                )
            }
    }

    // MARK: - AI Coaching tips
    func coachingTips(for session: TrainingSession) -> [CoachingTip] {
        var tips: [CoachingTip] = []

        // Release angle
        let angle = session.avgReleaseAngle
        if angle < 42 {
            tips.append(CoachingTip(
                icon: "arrow.up.right",
                title: "出手角度偏低",
                body: "当前平均出手角度 \(String(format: "%.0f", angle))°，建议提高至 45°–55° 之间，以获得更好的投篮弧线。",
                priority: .high
            ))
        } else if angle > 58 {
            tips.append(CoachingTip(
                icon: "arrow.down.right",
                title: "出手角度偏高",
                body: "当前平均出手角度 \(String(format: "%.0f", angle))°，弧线过高容易受风影响，建议控制在 45°–55°。",
                priority: .medium
            ))
        } else {
            tips.append(CoachingTip(
                icon: "checkmark.circle",
                title: "出手角度优秀",
                body: "出手角度 \(String(format: "%.0f", angle))° 处于理想范围，继续保持。",
                priority: .low
            ))
        }

        // Release time
        let rt = session.avgReleaseTime
        if rt > 1.2 {
            tips.append(CoachingTip(
                icon: "timer",
                title: "出手速度较慢",
                body: "平均出手时间 \(String(format: "%.2f", rt))s，比赛中易被干扰。练习接球后快速发力。",
                priority: .high
            ))
        } else if rt < 0.5 {
            tips.append(CoachingTip(
                icon: "hare",
                title: "出手过快",
                body: "出手时间 \(String(format: "%.2f", rt))s 过短，可能影响动作稳定性和准确性。",
                priority: .medium
            ))
        }

        // Three-point percentage
        let threePct = session.threePointPercentage
        if session.threePointAttempts >= 5 && threePct < 0.30 {
            tips.append(CoachingTip(
                icon: "3.circle",
                title: "三分命中率偏低",
                body: "三分命中率 \(String(format: "%.0f", threePct * 100))%，建议在弧顶多做定点三分专项练习。",
                priority: .medium
            ))
        }

        // Hot zone suggestions
        let coldZones = session.coldZones
        if let coldest = coldZones.first, session.totalAttempts > 10 {
            tips.append(CoachingTip(
                icon: "snowflake",
                title: "冷区需要加强",
                body: "\(coldest.rawValue) 是本次训练表现最差的区域，建议下次针对性练习。",
                priority: .medium
            ))
        }

        // Leg angle (jump power)
        let leg = session.avgLegAngle
        if leg > 155 {
            tips.append(CoachingTip(
                icon: "figure.walk",
                title: "腿部弯曲不足",
                body: "膝关节角度 \(String(format: "%.0f", leg))° 偏大，蓄力不足。尝试加深蹲低，利用腿部力量带动投篮。",
                priority: .medium
            ))
        }

        return tips.sorted { $0.priority.rawValue < $1.priority.rawValue }
    }
}

// MARK: - Supporting types
struct SessionSummary {
    let session: TrainingSession

    var headline: String {
        let pct = Int(session.shootingPercentage * 100)
        let grade = pct >= 50 ? "好状态 🔥" : (pct >= 35 ? "继续努力 💪" : "需要加强 📈")
        return "\(session.totalMakes)/\(session.totalAttempts) · \(grade)"
    }
}

struct TrendPoint: Identifiable {
    let id = UUID()
    let date: Date
    let percentage: Double
    let attempts: Int
    let makes: Int
}

struct CoachingTip: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let body: String
    let priority: Priority

    enum Priority: Int {
        case high   = 0
        case medium = 1
        case low    = 2

        var color: String {
            switch self {
            case .high:   return "red"
            case .medium: return "orange"
            case .low:    return "green"
            }
        }
    }
}
