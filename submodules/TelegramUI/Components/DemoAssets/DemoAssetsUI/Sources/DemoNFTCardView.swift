import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// The artwork of a demo collectible: a radial backdrop, a ring of pattern symbols, and the main symbol or the
/// user's picture. Drawn at any size, so it stays sharp full screen.
struct DemoArtworkView: View {
    let backdrop: DemoBackdrop
    let symbol: String
    var image: UIImage?
    var showsPattern: Bool = true

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            ZStack {
                RadialGradient(
                    colors: [Color(demoHex: self.backdrop.centerColor), Color(demoHex: self.backdrop.edgeColor)],
                    center: .center,
                    startRadius: 0,
                    endRadius: max(geometry.size.width, geometry.size.height) * 0.75
                )
                if self.showsPattern {
                    DemoPatternRings(symbol: self.symbol, color: Color(demoHex: self.backdrop.patternColor), side: side)
                }
                if let image = self.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: side * 0.72, height: side * 0.72)
                        .clipShape(RoundedRectangle(cornerRadius: side * 0.12, style: .continuous))
                        .shadow(color: .black.opacity(0.35), radius: side * 0.05, y: side * 0.03)
                } else {
                    Text(self.symbol)
                        .font(.system(size: side * 0.42))
                        .shadow(color: .black.opacity(0.3), radius: side * 0.04, y: side * 0.03)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }
}

private struct DemoPatternRings: View {
    let symbol: String
    let color: Color
    let side: CGFloat

    var body: some View {
        ZStack {
            ForEach(0 ..< 2, id: \.self) { ring in
                let count = ring == 0 ? 6 : 10
                let radius = self.side * (ring == 0 ? 0.30 : 0.44)
                let size = self.side * (ring == 0 ? 0.09 : 0.07)
                ForEach(0 ..< count, id: \.self) { index in
                    let angle = Double(index) / Double(count) * 2.0 * Double.pi + (ring == 0 ? 0.0 : 0.3)
                    Text(self.symbol)
                        .font(.system(size: size))
                        .colorMultiply(self.color)
                        .opacity(ring == 0 ? 0.32 : 0.2)
                        .offset(x: CGFloat(cos(angle)) * radius, y: CGFloat(sin(angle)) * radius)
                }
            }
        }
    }
}

/// A grid card for a demo NFT, with the DEMO mark.
struct DemoNFTCard: View {
    let nft: DemoNFT
    let image: UIImage?
    var priceLabel: String?

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                DemoArtworkView(backdrop: self.nft.backdrop, symbol: self.nft.symbol, image: self.image)
                    .aspectRatio(1, contentMode: .fit)
                HStack {
                    DemoBadge(size: .small)
                    Spacer()
                    if self.nft.isFavorite {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .shadow(radius: 2)
                    }
                }
                .padding(8)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(self.nft.name)
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Text("#\(self.nft.serialNumber)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                    Circle()
                        .fill(DemoPalette.rarity(self.nft.rarity))
                        .frame(width: 6, height: 6)
                    Text(self.nft.rarity.displayName)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                if let priceLabel = self.priceLabel {
                    HStack(spacing: 4) {
                        DemoCurrencyIcon(currency: .ton, size: 14)
                        Text(priceLabel)
                            .font(.system(size: 13, weight: .bold))
                            .monospacedDigit()
                    }
                    .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
        }
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 3)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(DemoBranding.tagged("\(self.nft.title), \(self.nft.rarity.displayName)")))
    }
}

/// The 3D card: tilts with a drag, flips to its attributes on tap.
struct DemoFlipCard: View {
    let nft: DemoNFT
    let image: UIImage?
    @State private var flipped = false
    @State private var tilt: CGSize = .zero
    @State private var shine: CGFloat = -1

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack {
                self.front(width: width)
                    .opacity(self.flipped ? 0 : 1)
                self.back(width: width)
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                    .opacity(self.flipped ? 1 : 0)
            }
            .rotation3DEffect(.degrees(self.flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
            .rotation3DEffect(.degrees(Double(self.tilt.width) / 12), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .rotation3DEffect(.degrees(Double(-self.tilt.height) / 12), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            .shadow(color: Color(demoHex: self.nft.backdrop.edgeColor).opacity(0.45), radius: 24, x: -self.tilt.width / 10, y: 18 - self.tilt.height / 10)
            .gesture(
                DragGesture(minimumDistance: 4)
                    .onChanged { value in
                        withAnimation(.interactiveSpring()) {
                            self.tilt = CGSize(width: max(-180, min(180, value.translation.width)), height: max(-180, min(180, value.translation.height)))
                        }
                    }
                    .onEnded { _ in
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) {
                            self.tilt = .zero
                        }
                    }
            )
            .onTapGesture {
                DemoHaptics.soft()
                withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) {
                    self.flipped.toggle()
                }
            }
        }
        .aspectRatio(0.72, contentMode: .fit)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: false)) {
                self.shine = 1.6
            }
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text("Double-tap to flip"))
    }

    private func front(width: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            DemoArtworkView(backdrop: self.nft.backdrop, symbol: self.nft.symbol, image: self.image)
            LinearGradient(colors: [.clear, .white.opacity(0.28), .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: width * 0.5)
                .rotationEffect(.degrees(20))
                .offset(x: self.shine * width)
                .blendMode(.plusLighter)
                .allowsHitTesting(false)
            VStack(spacing: 4) {
                Text(self.nft.name)
                    .font(.system(size: width * 0.075, weight: .bold, design: .rounded))
                Text("#\(self.nft.serialNumber) · \(self.nft.collection)")
                    .font(.system(size: width * 0.045, weight: .medium))
                    .opacity(0.85)
            }
            .foregroundColor(.white)
            .shadow(radius: 4)
            .padding(.bottom, width * 0.07)
        }
        .overlay(alignment: .topLeading) {
            DemoBadge(size: .large).padding(14)
        }
        .overlay(alignment: .topTrailing) {
            DemoRarityPill(rarity: self.nft.rarity).padding(14)
        }
        .clipShape(RoundedRectangle(cornerRadius: width * 0.08, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: width * 0.08, style: .continuous).stroke(Color.white.opacity(0.25), lineWidth: 1))
    }

    private func back(width: CGFloat) -> some View {
        ZStack {
            LinearGradient(colors: [Color(demoHex: self.nft.backdrop.edgeColor), Color(demoHex: self.nft.backdrop.centerColor).opacity(0.85)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: width * 0.035) {
                HStack {
                    DemoBadge(size: .large)
                    Spacer()
                    Text(self.nft.symbol).font(.system(size: width * 0.09))
                }
                Text(self.nft.title)
                    .font(.system(size: width * 0.07, weight: .bold, design: .rounded))
                DemoAttributeLine(title: "Collection", value: self.nft.collection)
                DemoAttributeLine(title: "Model", value: self.nft.model)
                DemoAttributeLine(title: "Backdrop", value: self.nft.backdrop.name)
                DemoAttributeLine(title: "Symbol", value: self.nft.symbol)
                DemoAttributeLine(title: "Rarity", value: "\(self.nft.rarity.displayName) · \(Double(self.nft.rarity.permille) / 10.0)%")
                DemoAttributeLine(title: "Demo value", value: DemoFormat.amountWithTicker(self.nft.estimatedValue, .ton))
                Spacer()
                Text("Demo collectible stored only on this device. Not a real NFT or Telegram gift.")
                    .font(.system(size: width * 0.035))
                    .opacity(0.8)
            }
            .foregroundColor(.white)
            .padding(width * 0.07)
        }
        .clipShape(RoundedRectangle(cornerRadius: width * 0.08, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: width * 0.08, style: .continuous).stroke(Color.white.opacity(0.25), lineWidth: 1))
    }
}

private struct DemoAttributeLine: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(self.title).opacity(0.7)
            Spacer()
            Text(self.value).fontWeight(.semibold).lineLimit(1)
        }
        .font(.system(size: 15))
    }
}
