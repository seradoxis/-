import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// The result card after a simulated purchase, send or credit. It is deliberately not styled as a payment receipt or
/// a blockchain confirmation: it has no transaction hash, no fee, no "confirmed" wording, and always says DEMO.
struct DemoSuccessOverlay: View {
    let info: DemoSuccessInfo
    let dismiss: () -> Void
    @State private var appeared = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture(perform: self.dismiss)
            DemoConfetti(accent: self.info.accent)
                .ignoresSafeArea()
                .allowsHitTesting(false)
            VStack(spacing: 16) {
                DemoBadge(size: .large)
                ZStack {
                    Circle()
                        .fill(self.info.accent.opacity(0.18))
                        .frame(width: 120, height: 120)
                        .scaleEffect(self.appeared ? 1 : 0.4)
                    Text(self.info.symbol)
                        .font(.system(size: 64))
                        .scaleEffect(self.appeared ? 1 : 0.2)
                        .rotationEffect(.degrees(self.appeared ? 0 : -30))
                }
                Text(self.info.title)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                Text(self.info.subtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                if self.info.showsLocalOnlyNotice {
                    DemoLocalOnlyNote()
                }
                Button(action: self.dismiss) {
                    Text("Done")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(self.info.accent))
                        .foregroundColor(.white)
                }
            }
            .padding(24)
            .frame(maxWidth: 360)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Color(UIColor.systemBackground)))
            .overlay(DemoWatermark().clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous)))
            .padding(24)
            .scaleEffect(self.appeared ? 1 : 0.85)
            .opacity(self.appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) {
                self.appeared = true
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(DemoBranding.tagged(self.info.title)))
    }
}

/// A short particle burst drawn with Canvas.
struct DemoConfetti: View {
    let accent: Color
    @State private var start = Date()
    @State private var finished = false
    private let particles: [Particle] = (0 ..< 70).map { _ in Particle() }

    struct Particle {
        let angle = Double.random(in: 0 ..< 2 * Double.pi)
        let speed = Double.random(in: 180 ... 520)
        let spin = Double.random(in: -6 ... 6)
        let size = Double.random(in: 5 ... 10)
        let hue = Double.random(in: 0 ... 1)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: self.finished)) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSince(self.start)
                guard t < 2.2 else {
                    return
                }
                let center = CGPoint(x: size.width / 2, y: size.height * 0.42)
                for (index, particle) in self.particles.enumerated() {
                    let x = center.x + CGFloat(cos(particle.angle) * particle.speed * t)
                    let y = center.y + CGFloat(sin(particle.angle) * particle.speed * t + 420 * t * t)
                    let opacity = max(0, 1 - t / 2.2)
                    var piece = context
                    piece.translateBy(x: x, y: y)
                    piece.rotate(by: .radians(particle.spin * t))
                    let rect = CGRect(x: -particle.size / 2, y: -particle.size / 4, width: particle.size, height: particle.size / 2)
                    let color: Color = index % 3 == 0 ? self.accent : Color(hue: particle.hue, saturation: 0.7, brightness: 1)
                    piece.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(color.opacity(opacity)))
                }
            }
        }
        .onAppear {
            self.start = Date()
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.3) {
                self.finished = true
            }
        }
    }
}

/// A floating "+amount" that rises when a balance is credited.
struct DemoIncomingAmountBubble: View {
    let text: String
    let color: Color
    @State private var rise = false

    var body: some View {
        Text(self.text)
            .font(.system(size: 22, weight: .heavy, design: .rounded))
            .foregroundColor(self.color)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(.thinMaterial, in: Capsule())
            .offset(y: self.rise ? -70 : 0)
            .opacity(self.rise ? 0 : 1)
            .onAppear {
                withAnimation(.easeOut(duration: 1.4)) {
                    self.rise = true
                }
            }
            .allowsHitTesting(false)
    }
}
