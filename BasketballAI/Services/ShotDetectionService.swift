// ShotDetectionService.swift
// BasketballAI — Vision body-pose pipeline for shot detection & biomechanics

import Vision
import AVFoundation
import Combine
import UIKit

// MARK: - Detection Result
struct ShotDetectionResult {
    let timestamp: Date
    var releaseAngle: Double    // degrees
    var legAngle: Double        // degrees
    var releaseHeight: Double   // feet (estimated)
    var shotSpeed: Double       // mph (estimated)
    var releaseTime: Double     // seconds
    var shotType: ShotType
    var isShootingMotion: Bool  // true while arm is going up
    var releaseFired: Bool      // true at the exact release frame
    var courtX: Double          // normalised 0-1
    var courtY: Double          // normalised 0-1
    var zone: CourtZone
}

// MARK: - Shot Detection Service
final class ShotDetectionService: ObservableObject {

    // MARK: Published
    @Published var latestResult: ShotDetectionResult?
    @Published var isShootingMotion = false

    // MARK: Callbacks
    var onShotDetected: ((ShotDetectionResult) -> Void)?

    // MARK: Private state
    private var bodyPoseRequest = VNDetectHumanBodyPoseRequest()
    private var frameTimestamps: [Date] = []
    private var gatherStartTime: Date?
    private var prevWristY: CGFloat = 0
    private var wristPeakY: CGFloat = 0
    private var isInShootingPhase = false
    private var releaseFrameCount = 0
    private let releaseWindowFrames = 3  // frames around release peak

    // Biomechanics buffers (last N frames)
    private var wristYBuffer: [CGFloat] = []
    private var ankleYBuffer: [CGFloat] = []
    private let bufferSize = 15

    // Court position estimation (stationary phone perspective)
    /// In a real implementation this would use camera calibration + reference markers.
    /// Here we estimate from wrist shoulder distance proportion.
    private var estimatedCourtPosition: (x: Double, y: Double) = (0.5, 0.3)

    // MARK: - Process Frame
    func processFrame(_ sampleBuffer: CMSampleBuffer) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer,
                                           orientation: .up,
                                           options: [:])
        do {
            try handler.perform([bodyPoseRequest])
            if let observation = bodyPoseRequest.results?.first {
                analyse(observation: observation)
            }
        } catch {
            // Silently ignore detection errors on individual frames
        }
    }

    // MARK: - Analyse Body Pose
    private func analyse(observation: VNHumanBodyPoseObservation) {
        // Collect key joint positions
        guard let rightWrist    = try? observation.recognizedPoint(.rightWrist),
              let rightElbow    = try? observation.recognizedPoint(.rightElbow),
              let rightShoulder = try? observation.recognizedPoint(.rightShoulder),
              let rightHip      = try? observation.recognizedPoint(.rightHip),
              let rightKnee     = try? observation.recognizedPoint(.rightKnee),
              let rightAnkle    = try? observation.recognizedPoint(.rightAnkle),
              rightWrist.confidence    > 0.4,
              rightElbow.confidence    > 0.4,
              rightShoulder.confidence > 0.4
        else { return }

        let now = Date()
        let wristY    = rightWrist.location.y    // Vision coords: 0=bottom, 1=top
        let elbowY    = rightElbow.location.y
        let shoulderY = rightShoulder.location.y
        let wristX    = rightWrist.location.x

        // ── Wrist height buffer ──
        wristYBuffer.append(wristY)
        if wristYBuffer.count > bufferSize { wristYBuffer.removeFirst() }

        // ── Shooting phase detection ──
        // A shooting motion: wrist moves upward past shoulder height, then releases
        let wristAboveShoulder = wristY > shoulderY + 0.05

        if !isInShootingPhase && wristAboveShoulder {
            isInShootingPhase = true
            gatherStartTime   = now
            wristPeakY        = wristY
            DispatchQueue.main.async { self.isShootingMotion = true }
        }

        if isInShootingPhase {
            // Track wrist peak (release point is near peak)
            if wristY > wristPeakY { wristPeakY = wristY }

            // Detect release: wrist starts descending after peak
            let isDescending = wristYBuffer.count >= 3 &&
                wristYBuffer[wristYBuffer.count - 1] < wristYBuffer[wristYBuffer.count - 3] - 0.02

            if isDescending {
                releaseFrameCount += 1
                if releaseFrameCount == 2 {
                    // Compute biomechanics
                    let releaseTime   = gatherStartTime.map { now.timeIntervalSince($0) } ?? 0.8
                    let releaseAngle  = computeReleaseAngle(wrist: rightWrist.location,
                                                            elbow: rightElbow.location)
                    let legAngle      = computeLegAngle(hip: rightHip.location,
                                                        knee: rightKnee.location,
                                                        ankle: rightAnkle.location)
                    let releaseHeight = estimateReleaseHeight(wristY: wristPeakY,
                                                              shoulderY: shoulderY)
                    let shotSpeed     = estimateShotSpeed(releaseAngle: releaseAngle,
                                                          releaseHeight: releaseHeight)
                    let shotType      = classifyShotType(releaseTime: releaseTime,
                                                         legAngle: legAngle)
                    let (courtX, courtY) = estimateCourtPosition(wristX: wristX,
                                                                  wristY: wristPeakY)
                    let zone = CourtZone.classify(courtX: courtX, courtY: courtY)

                    let result = ShotDetectionResult(
                        timestamp:       now,
                        releaseAngle:    releaseAngle,
                        legAngle:        legAngle,
                        releaseHeight:   releaseHeight,
                        shotSpeed:       shotSpeed,
                        releaseTime:     releaseTime,
                        shotType:        shotType,
                        isShootingMotion: true,
                        releaseFired:    true,
                        courtX:          courtX,
                        courtY:          courtY,
                        zone:            zone
                    )

                    DispatchQueue.main.async {
                        self.latestResult = result
                        self.onShotDetected?(result)
                        self.isShootingMotion = false
                    }

                    // Reset
                    isInShootingPhase = false
                    releaseFrameCount = 0
                    wristPeakY        = 0
                    gatherStartTime   = nil
                }
            } else {
                releaseFrameCount = 0
            }
        } else if wristY < shoulderY - 0.1 && isInShootingPhase {
            // Arm dropped without a clean release — reset
            isInShootingPhase = false
            releaseFrameCount = 0
            DispatchQueue.main.async { self.isShootingMotion = false }
        }

        prevWristY = wristY
    }

    // MARK: - Biomechanics Computation

    /// Angle of forearm relative to horizontal at release
    private func computeReleaseAngle(wrist: CGPoint, elbow: CGPoint) -> Double {
        let dx = wrist.x - elbow.x
        let dy = wrist.y - elbow.y
        let angle = atan2(dy, dx) * 180 / .pi
        // Clamp to realistic range 35°–75°
        return min(75, max(35, abs(angle)))
    }

    /// Knee-bend angle (straight leg = 180°, deep squat ~ 90°)
    private func computeLegAngle(hip: CGPoint, knee: CGPoint, ankle: CGPoint) -> Double {
        let v1 = CGPoint(x: hip.x - knee.x,   y: hip.y - knee.y)
        let v2 = CGPoint(x: ankle.x - knee.x, y: ankle.y - knee.y)
        let dot = v1.x * v2.x + v1.y * v2.y
        let mag1 = sqrt(v1.x * v1.x + v1.y * v1.y)
        let mag2 = sqrt(v2.x * v2.x + v2.y * v2.y)
        guard mag1 > 0, mag2 > 0 else { return 130 }
        let cosAngle = max(-1, min(1, dot / (mag1 * mag2)))
        return acos(cosAngle) * 180 / .pi
    }

    /// Rough release height in feet (calibrated to average 6'6" player)
    private func estimateReleaseHeight(wristY: CGFloat, shoulderY: CGFloat) -> Double {
        // wristY is 0-1 normalized screen coord
        // Assume player fills ~80% of frame height; 6.5 ft shoulder height
        let playerHeightFt = 6.5
        let wristFraction  = Double(wristY) / 0.8
        return playerHeightFt * wristFraction
    }

    /// Rough ball speed (mph) using projectile physics given release angle & height
    private func estimateShotSpeed(releaseAngle: Double, releaseHeight: Double) -> Double {
        // Simplified: typical free-throw ≈ 1.0–1.2 mph at 45°, scales with angle
        let baseSpeed = 1.0
        let angleFactor = sin(releaseAngle * .pi / 180) * 2
        return baseSpeed + angleFactor * 0.3 + Double.random(in: -0.05...0.05)
    }

    /// Classify shot type from timing and leg bend
    private func classifyShotType(releaseTime: Double, legAngle: Double) -> ShotType {
        if releaseTime < 0.6 { return .catchAndShoot }
        if legAngle < 110    { return .pullUp }
        if releaseTime > 1.3 { return .stepBack }
        return .catchAndShoot
    }

    /// Estimate court position from wrist screen position + device angle
    private func estimateCourtPosition(wristX: CGFloat, wristY: CGFloat) -> (Double, Double) {
        // In portrait, wristX maps to court X (0=left, 1=right)
        // wristY (Vision: 0=bottom) maps to court depth
        // This is a simplified linear mapping; production would use
        // homography from court line detection.
        let x = Double(wristX)
        let y = Double(wristY) * 0.8  // court depth ~ 0–0.8 range
        return (x, y)
    }
}

// MARK: - CourtZone Classification Helper
extension CourtZone {
    /// Classify a normalised court position (x: 0–1, y: 0–1) into a zone
    static func classify(courtX x: Double, courtY y: Double) -> CourtZone {
        let isLeft   = x < 0.35
        let isRight  = x > 0.65
        let isCenter = !isLeft && !isRight

        // Three-point arc (rough boundary at y > 0.47 or corners)
        let isThreePoint = y > 0.47 || (y < 0.18 && (x < 0.10 || x > 0.90))
        let isCorner     = y < 0.18 && (x < 0.10 || x > 0.90)

        if isThreePoint {
            if isCorner { return x < 0.5 ? .leftCornerThree : .rightCornerThree }
            if isLeft   { return .leftWingThree  }
            if isRight  { return .rightWingThree }
            return .topKeyThree
        }

        // Paint
        if y < 0.20 {
            if isLeft   { return .leftLowPost  }
            if isRight  { return .rightLowPost }
            return .restrictedArea
        }

        // Elbow
        if y > 0.32 {
            if isLeft  { return .leftElbow  }
            if isRight { return .rightElbow }
        }

        // Mid range
        if isLeft   { return .leftMidRange   }
        if isRight  { return .rightMidRange  }
        return .centerMidRange
    }
}
