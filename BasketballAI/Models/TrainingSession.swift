// TrainingSession.swift
// BasketballAI — Training session aggregate model

import Foundation

// MARK: - Training Session
struct TrainingSession: Identifiable, Codable {
    let id: UUID
    var startTime: Date
    var endTime: Date?
    var shots: [Shot]
    var title: String

    init(id: UUID = UUID(), startTime: Date = Date(), title: String = "") {
        self.id        = id
        self.startTime = startTime
        self.endTime   = nil
        self.shots     = []
        self.title     = title.isEmpty ? Self.defaultTitle(for: startTime) : title
    }

    static func defaultTitle(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM月dd日 HH:mm"
        return "训练 · \(formatter.string(from: date))"
    }

    // MARK: - Computed stats
    var duration: TimeInterval {
        guard let end = endTime else { return Date().timeIntervalSince(startTime) }
        return end.timeIntervalSince(startTime)
    }

    var totalAttempts: Int { shots.count }
    var totalMakes: Int    { shots.filter(\.isMade).count }

    var shootingPercentage: Double {
        guard totalAttempts > 0 else { return 0 }
        return Double(totalMakes) / Double(totalAttempts)
    }

    var totalPoints: Int { shots.reduce(0) { $0 + $1.points } }

    // Three-point stats
    var threePointAttempts: Int { shots.filter { $0.zone.isThreePoint }.count }
    var threePointMakes: Int    { shots.filter { $0.zone.isThreePoint && $0.isMade }.count }
    var threePointPercentage: Double {
        guard threePointAttempts > 0 else { return 0 }
        return Double(threePointMakes) / Double(threePointAttempts)
    }

    // Two-point stats
    var twoPointAttempts: Int { totalAttempts - threePointAttempts }
    var twoPointMakes: Int    { totalMakes - threePointMakes }

    // Average shot metrics
    var avgReleaseTime: Double {
        guard !shots.isEmpty else { return 0 }
        return shots.map(\.releaseTime).reduce(0, +) / Double(shots.count)
    }

    var avgReleaseAngle: Double {
        guard !shots.isEmpty else { return 0 }
        return shots.map(\.releaseAngle).reduce(0, +) / Double(shots.count)
    }

    var avgLegAngle: Double {
        guard !shots.isEmpty else { return 0 }
        return shots.map(\.legAngle).reduce(0, +) / Double(shots.count)
    }

    var avgReleaseHeight: Double {
        guard !shots.isEmpty else { return 0 }
        return shots.map(\.releaseHeight).reduce(0, +) / Double(shots.count)
    }

    var avgShotSpeed: Double {
        guard !shots.isEmpty else { return 0 }
        return shots.map(\.shotSpeed).reduce(0, +) / Double(shots.count)
    }

    /// Shots per minute
    var shotRate: Double {
        let minutes = duration / 60
        guard minutes > 0 else { return 0 }
        return Double(totalAttempts) / minutes
    }

    // Streak tracking
    var currentMakeStreak: Int {
        var streak = 0
        for shot in shots.reversed() {
            if shot.isMade { streak += 1 } else { break }
        }
        return streak
    }

    var bestMakeStreak: Int {
        var best = 0, current = 0
        for shot in shots {
            if shot.isMade { current += 1; best = max(best, current) }
            else { current = 0 }
        }
        return best
    }

    // Zone breakdown
    func zoneStats(for zone: CourtZone) -> ZoneStats {
        let zoneShots = shots.filter { $0.zone == zone }
        var stats = ZoneStats(zone: zone)
        stats.attempts = zoneShots.count
        stats.makes    = zoneShots.filter(\.isMade).count
        return stats
    }

    var allZoneStats: [ZoneStats] {
        CourtZone.allCases.map { zoneStats(for: $0) }
    }

    // Hot/Cold zones (top 3 / bottom 3 by attempts + efficiency)
    var hotZones: [CourtZone] {
        allZoneStats
            .filter { $0.attempts >= 3 }
            .sorted { $0.heatIntensity > $1.heatIntensity }
            .prefix(3)
            .map(\.zone)
    }

    var coldZones: [CourtZone] {
        allZoneStats
            .filter { $0.attempts >= 3 }
            .sorted { $0.heatIntensity < $1.heatIntensity }
            .prefix(3)
            .map(\.zone)
    }
}

// MARK: - Session Store (persistence)
final class SessionStore: ObservableObject {
    @Published private(set) var sessions: [TrainingSession] = []

    private let storageKey = "basketball_ai_sessions"

    init() { load() }

    func save(_ session: TrainingSession) {
        if let idx = sessions.firstIndex(where: { $0.id == session.id }) {
            sessions[idx] = session
        } else {
            sessions.insert(session, at: 0)
        }
        persist()
    }

    func delete(id: UUID) {
        sessions.removeAll { $0.id == id }
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(sessions) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([TrainingSession].self, from: data)
        else { return }
        sessions = saved
    }
}
