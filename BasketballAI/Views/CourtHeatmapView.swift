// CourtHeatmapView.swift
// BasketballAI — Interactive half-court heatmap with zone overlays

import SwiftUI

struct CourtHeatmapView: View {
    let session: TrainingSession
    var showLegend = true
    var interactive = true

    @State private var selectedZone: CourtZone?

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = w * 0.95   // half-court aspect ratio ≈ 47ft × 50ft → ~0.94

            ZStack(alignment: .topLeading) {
                // ── Court Background ──
                CourtDiagram(width: w, height: h)

                // ── Zone Heat Overlays ──
                ForEach(session.allZoneStats, id: \.zone) { stats in
                    ZoneHeatCell(
                        stats:        stats,
                        courtSize:    CGSize(width: w, height: h),
                        isSelected:   selectedZone == stats.zone,
                        onTap: {
                            withAnimation(.spring(response: 0.3)) {
                                selectedZone = (selectedZone == stats.zone) ? nil : stats.zone
                            }
                        }
                    )
                }

                // ── Zone Detail Popup ──
                if let zone = selectedZone,
                   let stats = session.allZoneStats.first(where: { $0.zone == zone }) {
                    ZoneDetailPopup(stats: stats, courtSize: CGSize(width: w, height: h))
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(width: w, height: h)

            // ── Legend ──
            if showLegend {
                HStack(spacing: 16) {
                    legendItem(color: .red,    label: "高热区")
                    legendItem(color: .orange, label: "中热区")
                    legendItem(color: .blue,   label: "低热区")
                    legendItem(color: .gray,   label: "未出手")
                }
                .font(.caption2)
                .foregroundColor(.secondary)
                .padding(.top, h + 8)
            }
        }
    }

    @ViewBuilder
    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color.opacity(0.7)).frame(width: 10, height: 10)
            Text(label)
        }
    }
}

// MARK: - Zone Heat Cell
private struct ZoneHeatCell: View {
    let stats: ZoneStats
    let courtSize: CGSize
    let isSelected: Bool
    let onTap: () -> Void

    private var position: CGPoint {
        let p = stats.zone.courtPosition
        return CGPoint(x: p.x * courtSize.width, y: (1 - p.y) * courtSize.height)
    }

    private var heatColor: Color {
        guard stats.attempts > 0 else { return .clear }
        let h = stats.heatIntensity
        if h > 0.65 { return .red    }
        if h > 0.40 { return .orange }
        if h > 0.20 { return Color(red: 0.2, green: 0.5, blue: 1.0) }
        return .blue.opacity(0.6)
    }

    var body: some View {
        Button(action: onTap) {
            ZStack {
                // Heat circle
                Circle()
                    .fill(heatColor.opacity(stats.attempts > 0 ? 0.55 : 0))
                    .frame(width: cellSize, height: cellSize)
                    .overlay(
                        Circle()
                            .strokeBorder(
                                isSelected ? Color.white : heatColor,
                                lineWidth: isSelected ? 2.5 : 0.5
                            )
                    )
                    .scaleEffect(isSelected ? 1.15 : 1.0)

                // Percentage label (visible if ≥ 1 attempt)
                if stats.attempts > 0 {
                    VStack(spacing: 1) {
                        Text("\(Int(stats.percentage * 100))%")
                            .font(.system(size: fontSize, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("\(stats.makes)/\(stats.attempts)")
                            .font(.system(size: fontSize - 3, weight: .medium))
                            .foregroundColor(.white.opacity(0.85))
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .position(position)
        .animation(.spring(response: 0.35), value: isSelected)
    }

    private var cellSize: CGFloat {
        // Scale with court width; bigger for high-volume zones
        let base: CGFloat = courtSize.width * 0.11
        return stats.attempts > 0 ? base + CGFloat(min(stats.attempts, 10)) * 1.2 : base
    }

    private var fontSize: CGFloat { courtSize.width * 0.028 }
}

// MARK: - Zone Detail Popup
private struct ZoneDetailPopup: View {
    let stats: ZoneStats
    let courtSize: CGSize

    private var position: CGPoint {
        let p = stats.zone.courtPosition
        var x = p.x * courtSize.width
        var y = (1 - p.y) * courtSize.height - 80
        // Keep on screen
        x = min(max(x, 90), courtSize.width - 90)
        y = max(y, 10)
        return CGPoint(x: x, y: y)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(stats.zone.rawValue)
                .font(.caption.bold())
                .foregroundColor(.primary)
            Divider()
            HStack(spacing: 12) {
                statRow(label: "命中率", value: stats.attempts > 0
                    ? "\(Int(stats.percentage * 100))%" : "—")
                statRow(label: "出手", value: "\(stats.attempts)")
                statRow(label: "命中", value: "\(stats.makes)")
            }
            if stats.zone.isThreePoint {
                Text("三分区域")
                    .font(.caption2)
                    .foregroundColor(.orange)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.15))
                    .cornerRadius(4)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
        )
        .frame(width: 170)
        .position(position)
    }

    @ViewBuilder
    private func statRow(label: String, value: String) -> some View {
        VStack(spacing: 1) {
            Text(value).font(.system(size: 14, weight: .bold, design: .rounded))
            Text(label).font(.caption2).foregroundColor(.secondary)
        }
    }
}

// MARK: - Court Diagram (SwiftUI drawing)
struct CourtDiagram: View {
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            let lineWidth: CGFloat = 1.5
            let courtColor = Color(red: 0.85, green: 0.55, blue: 0.25)  // hardwood orange
            let lineColor  = Color.white

            // ── Court floor ──
            ctx.fill(
                Path(CGRect(x: 0, y: 0, width: w, height: h)),
                with: .color(courtColor)
            )

            func stroke(_ path: Path) {
                ctx.stroke(path, with: .color(lineColor), lineWidth: lineWidth)
            }

            // Boundary
            stroke(Path(CGRect(x: 1, y: 1, width: w - 2, height: h - 2).insetBy(dx: 0, dy: 0)))

            // Basket (top center)
            let basketX = w * 0.5
            let basketY = h * 0.07
            let rimR: CGFloat = w * 0.022

            // Backboard
            stroke(Path { p in
                p.move(to:    CGPoint(x: basketX - w * 0.07, y: basketY - rimR))
                p.addLine(to: CGPoint(x: basketX + w * 0.07, y: basketY - rimR))
            })

            // Rim
            stroke(Path(ellipseIn: CGRect(
                x: basketX - rimR, y: basketY - rimR,
                width: rimR * 2,   height: rimR * 2
            )))

            // Paint box (16ft wide, 19ft tall normalized)
            let paintW = w * 0.32
            let paintH = h * 0.40
            let paintX = (w - paintW) / 2
            stroke(Path(CGRect(x: paintX, y: 0, width: paintW, height: paintH)))

            // Free-throw circle (top half)
            let ftCenterY = h * 0.40
            let ftR       = w * 0.16
            stroke(Path { p in
                p.addArc(center: CGPoint(x: basketX, y: ftCenterY),
                         radius: ftR,
                         startAngle: .degrees(0),
                         endAngle:   .degrees(180),
                         clockwise:  false)
            })

            // Restricted area arc
            let raR = w * 0.08
            stroke(Path { p in
                p.addArc(center: CGPoint(x: basketX, y: basketY),
                         radius: raR,
                         startAngle: .degrees(0),
                         endAngle:   .degrees(180),
                         clockwise:  false)
            })

            // Three-point arc
            let threeR = w * 0.48
            let cornerY = h * 0.28
            // Corner lines
            stroke(Path { p in
                p.move(to:    CGPoint(x: w * 0.06, y: 0))
                p.addLine(to: CGPoint(x: w * 0.06, y: cornerY))
            })
            stroke(Path { p in
                p.move(to:    CGPoint(x: w * 0.94, y: 0))
                p.addLine(to: CGPoint(x: w * 0.94, y: cornerY))
            })
            // Arc
            let arcStartAngle = asin((basketX - w * 0.06) / threeR) * 180 / .pi
            stroke(Path { p in
                p.addArc(center: CGPoint(x: basketX, y: basketY),
                         radius: threeR,
                         startAngle: .degrees(180 + arcStartAngle),
                         endAngle:   .degrees(360 - arcStartAngle),
                         clockwise:  false)
            })

            // Mid-court hash marks (elbow indicators)
            for xMult in [paintX / w, (paintX + paintW) / w] {
                stroke(Path { p in
                    p.move(to:    CGPoint(x: xMult * w, y: ftCenterY))
                    p.addLine(to: CGPoint(x: xMult * w, y: ftCenterY + h * 0.04))
                })
            }

            // Lane markings (blocks)
            let blockOffsets: [CGFloat] = [0.12, 0.22, 0.30]
            for off in blockOffsets {
                for side: CGFloat in [-1, 1] {
                    stroke(Path { p in
                        let bx = basketX + side * paintW / 2
                        p.move(to:    CGPoint(x: bx,                  y: h * off))
                        p.addLine(to: CGPoint(x: bx + side * w * 0.025, y: h * off))
                    })
                }
            }
        }
        .frame(width: width, height: height)
        .cornerRadius(6)
        .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
    }
}

// MARK: - Compact Mini Heatmap (for session summary card)
struct MiniHeatmapView: View {
    let session: TrainingSession
    let size: CGFloat

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                CourtDiagram(width: w, height: h)
                ForEach(session.allZoneStats, id: \.zone) { stats in
                    if stats.attempts > 0 {
                        Circle()
                            .fill(heatColor(stats).opacity(0.65))
                            .frame(width: w * 0.09, height: w * 0.09)
                            .position(
                                x: stats.zone.courtPosition.x * w,
                                y: (1 - stats.zone.courtPosition.y) * h
                            )
                    }
                }
            }
        }
        .frame(width: size, height: size * 0.95)
        .clipped()
    }

    private func heatColor(_ stats: ZoneStats) -> Color {
        let h = stats.heatIntensity
        if h > 0.6 { return .red }
        if h > 0.4 { return .orange }
        return .blue
    }
}

#Preview {
    var session = TrainingSession()
    // Add some sample shots
    let zones: [CourtZone] = [.topKeyThree, .leftWingThree, .restrictedArea,
                               .rightMidRange, .leftElbow, .topKeyThree, .topKeyThree]
    let results: [ShotResult] = [.made, .missed, .made, .made, .missed, .missed, .made]
    for (zone, result) in zip(zones, results) {
        let shot = Shot(result: result, zone: zone, sessionID: session.id)
        session.shots.append(shot)
    }

    return ScrollView {
        CourtHeatmapView(session: session)
            .padding()
    }
}
