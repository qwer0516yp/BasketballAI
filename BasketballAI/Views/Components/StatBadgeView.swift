// StatBadgeView.swift
// BasketballAI — Individual stat badge shown in the live HUD overlay

import SwiftUI

/// A single stat card identical to the HomeCourt HUD style.
/// Shows a large bold value + small label underneath.
struct StatBadgeView: View {
    let label: String
    let value: String
    let unit: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white.opacity(0.85))
                }
            }
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.white.opacity(0.7))
                .kerning(1.2)
                .textCase(.uppercase)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.55))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.5)
        )
    }
}

// MARK: - Shot Counter Badge (top of screen)
struct ShotCounterBadge: View {
    let makes: Int
    let attempts: Int
    let percentage: Double

    var body: some View {
        HStack(spacing: 6) {
            VStack(spacing: 0) {
                Text("\(makes)/\(attempts)")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Text("进球/出手")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))
                    .kerning(0.8)
            }
            Divider()
                .frame(height: 32)
                .background(Color.white.opacity(0.3))
            VStack(spacing: 0) {
                Text(attempts > 0 ? "\(Int(percentage * 100))%" : "—")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(percentageColor)
                Text("命中率")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))
                    .kerning(0.8)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.6))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.white.opacity(0.15), lineWidth: 0.5)
        )
    }

    private var percentageColor: Color {
        guard attempts > 0 else { return .white }
        if percentage >= 0.50 { return Color(red: 0.2, green: 1.0, blue: 0.4) }
        if percentage >= 0.35 { return .yellow }
        return Color(red: 1.0, green: 0.4, blue: 0.3)
    }
}

// MARK: - Shot Type Badge
struct ShotTypeBadge: View {
    let shotType: ShotType

    var body: some View {
        VStack(spacing: 2) {
            Text(shotType.rawValue.uppercased())
                .font(.system(size: 13, weight: .heavy))
                .foregroundColor(.white)
                .kerning(1.0)
            Text("SHOT TYPE")
                .font(.system(size: 8, weight: .semibold))
                .foregroundColor(.white.opacity(0.6))
                .kerning(1.5)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.85))
        .cornerRadius(8)
    }
}

// MARK: - Shooting Motion Indicator
struct ShootingMotionIndicator: View {
    @State private var pulse = false

    var body: some View {
        Circle()
            .fill(Color.red)
            .frame(width: 12, height: 12)
            .scaleEffect(pulse ? 1.4 : 1.0)
            .opacity(pulse ? 0.6 : 1.0)
            .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: pulse)
            .onAppear { pulse = true }
            .overlay(
                Circle()
                    .strokeBorder(Color.red.opacity(0.4), lineWidth: 4)
                    .scaleEffect(pulse ? 2.0 : 1.0)
                    .opacity(pulse ? 0 : 0.8)
                    .animation(.easeOut(duration: 0.8).repeatForever(autoreverses: false), value: pulse)
            )
    }
}

#Preview {
    ZStack {
        Color.gray
        VStack(spacing: 16) {
            ShotCounterBadge(makes: 7, attempts: 16, percentage: 0.4375)
            HStack {
                StatBadgeView(label: "RELEASE TIME", value: "1.0", unit: "s")
                StatBadgeView(label: "LEG ANGLE",    value: "129", unit: "°")
                StatBadgeView(label: "SPEED",        value: "1.0", unit: "mph")
            }
            HStack {
                StatBadgeView(label: "RELEASE ANGLE",  value: "51",  unit: "°")
                StatBadgeView(label: "RELEASE HEIGHT", value: "7'3\"", unit: "")
            }
            ShotTypeBadge(shotType: .catchAndShoot)
        }
        .padding()
    }
}
