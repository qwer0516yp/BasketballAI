// SessionViewModel.swift
// BasketballAI — Drives the live training session screen

import SwiftUI
import Combine
import AVFoundation

@MainActor
final class SessionViewModel: ObservableObject {

    // MARK: - Published UI state
    @Published var session: TrainingSession
    @Published var latestDetection: ShotDetectionResult?
    @Published var isRecording = false
    @Published var isShootingMotion = false
    @Published var showShotConfirmation = false
    @Published var lastShotResult: ShotResult = .missed

    // Live stat display
    @Published var overlayStats = OverlayStats()

    // MARK: - Services
    let cameraService      = CameraService()
    let detectionService   = ShotDetectionService()
    let statisticsService  = StatisticsService()

    private let sessionStore: SessionStore
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Init
    init(store: SessionStore) {
        self.sessionStore = store
        self.session = TrainingSession()
        setupBindings()
    }

    // MARK: - Bindings
    private func setupBindings() {
        // Camera frames → detection service
        cameraService.frameHandler = { [weak self] buffer in
            self?.detectionService.processFrame(buffer)
        }

        // Detection results → session + overlay
        detectionService.onShotDetected = { [weak self] result in
            guard let self else { return }
            // This callback may come on a background queue; hop to main
            Task { @MainActor in
                self.latestDetection = result
                self.overlayStats.update(from: result)
                // Show confirmation UI (user confirms make/miss)
                self.showShotConfirmation = true
                // Auto-dismiss after 4 s if user doesn't tap
                Task {
                    try? await Task.sleep(nanoseconds: 4_000_000_000)
                    if self.showShotConfirmation {
                        // Default to missed if no response
                        self.recordShot(result: result, outcome: .missed)
                        self.showShotConfirmation = false
                    }
                }
            }
        }

        // Propagate shooting motion state
        detectionService.$isShootingMotion
            .receive(on: RunLoop.main)
            .assign(to: &$isShootingMotion)
    }

    // MARK: - Session Control
    func startSession() {
        session = TrainingSession(title: "")
        isRecording = true
        cameraService.configure()
        cameraService.start()
    }

    func stopSession() {
        var finished = session
        finished.endTime = Date()
        sessionStore.save(finished)
        session = finished
        isRecording = false
        cameraService.stop()
    }

    // MARK: - Shot Recording
    /// Called when user taps Made / Missed on the confirmation overlay
    func confirmShot(made: Bool) {
        guard let detection = latestDetection else { return }
        showShotConfirmation = false
        recordShot(result: detection, outcome: made ? .made : .missed)
    }

    /// Record a shot manually (no detection result)
    func recordManualShot(made: Bool, zone: CourtZone) {
        let shot = Shot(
            result:        made ? .made : .missed,
            zone:          zone,
            type:          .unknown,
            releaseTime:   overlayStats.releaseTime,
            releaseAngle:  overlayStats.releaseAngle,
            legAngle:      overlayStats.legAngle,
            releaseHeight: overlayStats.releaseHeight,
            shotSpeed:     overlayStats.shotSpeed,
            courtX:        zone.courtPosition.x,
            courtY:        zone.courtPosition.y,
            sessionID:     session.id
        )
        appendShot(shot)
    }

    private func recordShot(result: ShotDetectionResult, outcome: ShotResult) {
        let shot = Shot(
            result:        outcome,
            zone:          result.zone,
            type:          result.shotType,
            releaseTime:   result.releaseTime,
            releaseAngle:  result.releaseAngle,
            legAngle:      result.legAngle,
            releaseHeight: result.releaseHeight,
            shotSpeed:     result.shotSpeed,
            courtX:        result.courtX,
            courtY:        result.courtY,
            sessionID:     session.id
        )
        appendShot(shot)
    }

    private func appendShot(_ shot: Shot) {
        session.shots.append(shot)
        lastShotResult = shot.result
        // Persist partial session
        sessionStore.save(session)
    }

    // MARK: - Coaching Tips
    var coachingTips: [CoachingTip] {
        statisticsService.coachingTips(for: session)
    }

    // MARK: - Convenience
    var scoreString: String { "\(session.totalMakes)/\(session.totalAttempts)" }

    var shootingPctString: String {
        guard session.totalAttempts > 0 else { return "—" }
        return "\(Int(session.shootingPercentage * 100))%"
    }
}

// MARK: - Overlay Stats (real-time HUD data)
struct OverlayStats {
    var releaseTime:   Double = 0
    var releaseAngle:  Double = 0
    var legAngle:      Double = 0
    var releaseHeight: Double = 0
    var shotSpeed:     Double = 0
    var shotType:      ShotType = .unknown

    mutating func update(from d: ShotDetectionResult) {
        releaseTime   = d.releaseTime
        releaseAngle  = d.releaseAngle
        legAngle      = d.legAngle
        releaseHeight = d.releaseHeight
        shotSpeed     = d.shotSpeed
        shotType      = d.shotType
    }
}
