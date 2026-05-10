// ShotConfirmationOverlay.swift
// BasketballAI — Slides up from bottom after shot detection

import SwiftUI

struct ShotConfirmationOverlay: View {
    let onMade:   () -> Void
    let onMissed: () -> Void

    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 16) {
                // Indicator bar
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.white.opacity(0.3))
                    .frame(width: 36, height: 4)
                    .padding(.top, 12)

                Text("检测到出手动作")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))

                HStack(spacing: 16) {
                    // MISSED button
                    Button(action: onMissed) {
                        HStack(spacing: 8) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                            Text("没进")
                                .font(.system(size: 18, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color.red.opacity(0.8))
                        )
                    }

                    // MADE button
                    Button(action: onMade) {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title2)
                            Text("进了！")
                                .font(.system(size: 18, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(
                                    LinearGradient(
                                        colors: [Color(red: 0.1, green: 0.8, blue: 0.4),
                                                 Color(red: 0.0, green: 0.6, blue: 0.3)],
                                        startPoint: .top, endPoint: .bottom
                                    )
                                )
                        )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.15), lineWidth: 0.5)
                    )
            )
            .offset(y: appeared ? 0 : 200)
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) {
                appeared = true
            }
        }
    }
}

// MARK: - Shot Flash Feedback
struct ShotResultFlash: View {
    let result: ShotResult
    @Binding var visible: Bool

    var body: some View {
        Group {
            if visible {
                ZStack {
                    Color(result == .made ? .green : .red)
                        .opacity(0.25)
                        .ignoresSafeArea()

                    VStack(spacing: 8) {
                        Image(systemName: result == .made ? "basketball.fill" : "xmark")
                            .font(.system(size: 60))
                            .foregroundColor(result == .made ? .green : .red)
                        Text(result == .made ? "+2" : "未进")
                            .font(.system(size: 28, weight: .black))
                            .foregroundColor(.white)
                    }
                }
                .transition(.opacity)
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        withAnimation { visible = false }
                    }
                }
            }
        }
    }
}
