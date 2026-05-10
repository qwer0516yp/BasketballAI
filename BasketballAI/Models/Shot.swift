// Shot.swift
// BasketballAI — Core shot data model

import Foundation
import CoreLocation

// MARK: - Court Zone
/// Divides the basketball half-court into named zones for heatmap display
enum CourtZone: String, CaseIterable, Codable, Identifiable {
    // Paint / restricted area
    case restrictedArea    = "限制区"
    case leftLowPost       = "左低位"
    case rightLowPost      = "右低位"
    // Mid-range
    case leftMidRange      = "左中距离"
    case centerMidRange    = "中路中距离"
    case rightMidRange     = "右中距离"
    // Elbow
    case leftElbow         = "左肘区"
    case rightElbow        = "右肘区"
    // Three-point
    case leftCornerThree   = "左底角三分"
    case leftWingThree     = "左翼三分"
    case topKeyThree       = "弧顶三分"
    case rightWingThree    = "右翼三分"
    case rightCornerThree  = "右底角三分"

    var id: String { rawValue }

    /// Normalized court position (0,0 = bottom-left, 1,1 = top-right of half-court)
    var courtPosition: CGPoint {
        switch self {
        case .restrictedArea:   return CGPoint(x: 0.5,  y: 0.10)
        case .leftLowPost:      return CGPoint(x: 0.28, y: 0.12)
        case .rightLowPost:     return CGPoint(x: 0.72, y: 0.12)
        case .leftMidRange:     return CGPoint(x: 0.25, y: 0.30)
        case .centerMidRange:   return CGPoint(x: 0.50, y: 0.28)
        case .rightMidRange:    return CGPoint(x: 0.75, y: 0.30)
        case .leftElbow:        return CGPoint(x: 0.28, y: 0.38)
        case .rightElbow:       return CGPoint(x: 0.72, y: 0.38)
        case .leftCornerThree:  return CGPoint(x: 0.06, y: 0.14)
        case .leftWingThree:    return CGPoint(x: 0.16, y: 0.52)
        case .topKeyThree:      return CGPoint(x: 0.50, y: 0.60)
        case .rightWingThree:   return CGPoint(x: 0.84, y: 0.52)
        case .rightCornerThree: return CGPoint(x: 0.94, y: 0.14)
        }
    }

    var isThreePoint: Bool {
        switch self {
        case .leftCornerThree, .leftWingThree, .topKeyThree,
             .rightWingThree, .rightCornerThree: return true
        default: return false
        }
    }

    var pointValue: Int { isThreePoint ? 3 : 2 }
}

// MARK: - Shot Type
enum ShotType: String, Codable, CaseIterable {
    case catchAndShoot  = "接球即投"
    case pullUp         = "急停跳投"
    case stepBack       = "后撤步"
    case floater        = "抛投"
    case layup          = "上篮"
    case dunk           = "暴扣"
    case unknown        = "未知"
}

// MARK: - Shot Result
enum ShotResult: String, Codable {
    case made   = "进球"
    case missed = "未进"
}

// MARK: - Shot
/// Represents a single shot attempt with all measured metrics
struct Shot: Identifiable, Codable {
    let id: UUID
    let timestamp: Date
    let result: ShotResult
    let zone: CourtZone
    let type: ShotType

    // Biomechanics (measured by Vision body-pose)
    let releaseTime: Double       // seconds from gather to release
    let releaseAngle: Double      // degrees above horizontal at release point
    let legAngle: Double          // knee bend angle at jump peak (degrees)
    let releaseHeight: Double     // estimated release height in feet
    let shotSpeed: Double         // mph — estimated from arc trajectory

    // Court location (normalized 0–1 on half-court)
    let courtX: Double
    let courtY: Double

    // Session reference
    let sessionID: UUID

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        result: ShotResult,
        zone: CourtZone,
        type: ShotType = .unknown,
        releaseTime: Double = 0,
        releaseAngle: Double = 0,
        legAngle: Double = 0,
        releaseHeight: Double = 0,
        shotSpeed: Double = 0,
        courtX: Double = 0.5,
        courtY: Double = 0.5,
        sessionID: UUID
    ) {
        self.id            = id
        self.timestamp     = timestamp
        self.result        = result
        self.zone          = zone
        self.type          = type
        self.releaseTime   = releaseTime
        self.releaseAngle  = releaseAngle
        self.legAngle      = legAngle
        self.releaseHeight = releaseHeight
        self.shotSpeed     = shotSpeed
        self.courtX        = courtX
        self.courtY        = courtY
        self.sessionID     = sessionID
    }

    var isMade: Bool { result == .made }
    var points: Int { isMade ? zone.pointValue : 0 }
}

// MARK: - Zone Stats
struct ZoneStats {
    let zone: CourtZone
    var attempts: Int = 0
    var makes: Int = 0

    var percentage: Double {
        guard attempts > 0 else { return 0 }
        return Double(makes) / Double(attempts)
    }

    /// Heat intensity 0–1 for colour mapping
    var heatIntensity: Double {
        guard attempts > 0 else { return 0 }
        // Weighted: volume matters, but efficiency too
        let volumeFactor  = min(Double(attempts) / 20.0, 1.0)
        let efficiencyFactor = percentage
        return (volumeFactor * 0.6 + efficiencyFactor * 0.4)
    }
}
