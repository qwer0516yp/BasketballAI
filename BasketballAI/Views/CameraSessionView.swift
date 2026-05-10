// CameraSessionView.swift
// BasketballAI — Main live-training screen (camera + HUD overlay)

import SwiftUI
import AVFoundation

struct CameraSessionView: View {
    @ObservedObject var vm: SessionViewModel
    @State private var showFlash = false
    @State private var showEndConfirm = false
    @State private var showManualZonePicker = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            // ── Camera Feed ──
            CameraPreviewView(session: vm.cameraService.session)
                .ignoresSafeArea()

            // ── Shot Result Flash ──
            ShotResultFlash(result: vm.lastShotResult, visible: $showFlash)

            // ── Top HUD ──
            VStack {
                topBar
                    .padding(.top, 8)
                    .padding(.horizontal, 16)

                Spacer()

                // ── Biomechanics Overlay (slides in after shot) ──
                if vm.latestDetection != nil {
                    biomechanicsHUD
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                // ── Bottom Controls ──
                bottomBar
                    .padding(.bottom, 16)
                    .padding(.horizontal, 20)
            }

            // ── Shooting Motion Pulse ──
            if vm.isShootingMotion {
                VStack {
                    HStack {
                        Spacer()
                        ShootingMotionIndicator()
                            .padding(16)
                    }
                    Spacer()
                }
            }

            // ── Shot Confirmation Sheet ──
            if vm.showShotConfirmation {
                ShotConfirmationOverlay(
                    onMade: {
                        withAnimation { showFlash = true }
                        vm.confirmShot(made: true)
                    },
                    onMissed: {
                        vm.confirmShot(made: false)
                    }
                )
                .zIndex(10)
            }

            // ── Manual Zone Picker ──
            if showManualZonePicker {
                ManualZonePickerOverlay(
                    onSelect: { zone, made in
                        vm.recordManualShot(made: made, zone: zone)
                        if made { withAnimation { showFlash = true } }
                        showManualZonePicker = false
                    },
                    onDismiss: { showManualZonePicker = false }
                )
                .zIndex(9)
            }
        }
        .statusBar(hidden: true)
        .onAppear { vm.startSession() }
        .onDisappear { vm.stopSession() }
        .confirmationDialog("结束训练？", isPresented: $showEndConfirm) {
            Button("结束并保存", role: .destructive) {
                vm.stopSession()
                dismiss()
            }
            Button("继续训练", role: .cancel) {}
        }
    }

    // MARK: - Top Bar
    private var topBar: some View {
        HStack(alignment: .top) {
            // Score counter
            ShotCounterBadge(
                makes:      vm.session.totalMakes,
                attempts:   vm.session.totalAttempts,
                percentage: vm.session.shootingPercentage
            )

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                // Close button
                Button(action: { showEndConfirm = true }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(.white.opacity(0.8), .black.opacity(0.4))
                }

                // Shot rate badge
                if vm.session.totalAttempts > 0 {
                    Text(String(format: "%.1f 次/分钟", vm.session.shotRate))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.5))
                        .cornerRadius(8)
                }
            }
        }
    }

    // MARK: - Biomechanics HUD
    private var biomechanicsHUD: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Shot type pill
            HStack {
                ShotTypeBadge(shotType: vm.overlayStats.shotType)
                Spacer()
            }

            // Stats grid (2 rows × 3 cols)
            let stats = vm.overlayStats
            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                spacing: 8
            ) {
                StatBadgeView(label: "出手时间", value: String(format: "%.1f", stats.releaseTime),   unit: "s")
                StatBadgeView(label: "腿部角度", value: String(format: "%.0f", stats.legAngle),      unit: "°")
                StatBadgeView(label: "速度",     value: String(format: "%.1f", stats.shotSpeed),     unit: "mph")
                StatBadgeView(label: "出手角度", value: String(format: "%.0f", stats.releaseAngle),  unit: "°")
                StatBadgeView(label: "出手高度", value: heightString(stats.releaseHeight),           unit: "")
                StatBadgeView(label: "连续命中", value: "\(vm.session.currentMakeStreak)",           unit: "连")
            }
        }
    }

    // MARK: - Bottom Bar
    private var bottomBar: some View {
        HStack(spacing: 20) {
            // Manual add button
            Button(action: { showManualZonePicker = true }) {
                VStack(spacing: 4) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.white.opacity(0.9))
                    Text("手动记录")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.7))
                }
            }

            Spacer()

            // Record button (big center)
            Button(action: { showEndConfirm = true }) {
                ZStack {
                    Circle()
                        .fill(.red)
                        .frame(width: 70, height: 70)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(.white)
                        .frame(width: 22, height: 22)
                }
                .shadow(color: .red.opacity(0.5), radius: 10)
            }

            Spacer()

            // Streak badge
            VStack(spacing: 4) {
                Text("🔥 \(vm.session.bestMakeStreak)")
                    .font(.system(size: 22, weight: .black))
                    .foregroundColor(.white)
                Text("最佳连续")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .padding(.horizontal, 10)
    }

    // MARK: - Helpers
    private func heightString(_ feet: Double) -> String {
        let wholeFeet = Int(feet)
        let inches    = Int((feet - Double(wholeFeet)) * 12)
        return "\(wholeFeet)'\(inches)\""
    }
}

// MARK: - Manual Zone Picker
struct ManualZonePickerOverlay: View {
    let onSelect: (CourtZone, Bool) -> Void
    let onDismiss: () -> Void

    @State private var selectedZone: CourtZone? = nil
    @State private var appeared = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 16) {
                Text("手动记录投篮")
                    .font(.headline).foregroundColor(.white)

                // Mini court zone picker
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = w * 0.95
                    ZStack {
                        CourtDiagram(width: w, height: h)
                        ForEach(CourtZone.allCases) { zone in
                            Button(action: { selectedZone = zone }) {
                                Circle()
                                    .fill(selectedZone == zone
                                          ? Color.yellow.opacity(0.8)
                                          : Color.white.opacity(0.25))
                                    .frame(width: w * 0.10, height: w * 0.10)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(
                                                selectedZone == zone ? .yellow : .white.opacity(0.5),
                                                lineWidth: 1.5
                                            )
                                    )
                            }
                            .position(
                                x: zone.courtPosition.x * w,
                                y: (1 - zone.courtPosition.y) * h
                            )
                        }
                    }
                    .frame(width: w, height: h)
                }
                .frame(height: UIScreen.main.bounds.width * 0.5 * 0.95)
                .padding(.horizontal, 20)

                if let zone = selectedZone {
                    Text("已选：\(zone.rawValue)")
                        .font(.subheadline.bold())
                        .foregroundColor(.yellow)
                    HStack(spacing: 20) {
                        Button(action: { onSelect(zone, false) }) {
                            Text("❌ 未进")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(width: 120, height: 46)
                                .background(Color.red.opacity(0.8))
                                .cornerRadius(12)
                        }
                        Button(action: { onSelect(zone, true) }) {
                            Text("✅ 进球")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(width: 120, height: 46)
                                .background(Color.green.opacity(0.8))
                                .cornerRadius(12)
                        }
                    }
                }

                Button("取消", action: onDismiss)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding(24)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(uiColor: .systemBackground).opacity(0.15))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
            )
            .padding(.horizontal, 20)
            .offset(y: appeared ? 0 : 60)
            .opacity(appeared ? 1 : 0)
            .onAppear {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { appeared = true }
            }
        }
    }
}
