import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

extension Color {
    init(demoHex value: UInt32, opacity: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((value >> 16) & 0xFF) / 255.0,
            green: Double((value >> 8) & 0xFF) / 255.0,
            blue: Double(value & 0xFF) / 255.0,
            opacity: opacity
        )
    }
}

enum DemoPalette {
    static let demoOrange = Color(demoHex: 0xFF9500)
    static let ton = Color(demoHex: 0x2AA3EF)
    static let gram = Color(demoHex: 0x6B5CF6)
    static let stars = Color(demoHex: 0xFFB800)
    static let success = Color(demoHex: 0x34C759)
    static let danger = Color(demoHex: 0xFF3B30)

    static func color(_ currency: DemoCurrency) -> Color {
        switch currency {
        case .gram:
            return gram
        case .ton:
            return ton
        case .stars:
            return stars
        }
    }

    static func gradient(_ currency: DemoCurrency) -> LinearGradient {
        switch currency {
        case .gram:
            return LinearGradient(colors: [Color(demoHex: 0x8E7CFF), Color(demoHex: 0x4B3BD1)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .ton:
            return LinearGradient(colors: [Color(demoHex: 0x4CC3FF), Color(demoHex: 0x1C7FD6)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .stars:
            return LinearGradient(colors: [Color(demoHex: 0xFFD45C), Color(demoHex: 0xF29100)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    static func rarity(_ rarity: DemoRarity) -> Color {
        switch rarity {
        case .common:
            return Color(demoHex: 0x8E8E93)
        case .uncommon:
            return Color(demoHex: 0x34C759)
        case .rare:
            return Color(demoHex: 0x007AFF)
        case .epic:
            return Color(demoHex: 0xAF52DE)
        case .legendary:
            return Color(demoHex: 0xFF9500)
        }
    }

    static func symbolName(_ currency: DemoCurrency) -> String {
        switch currency {
        case .gram:
            return "g.circle.fill"
        case .ton:
            return "diamond.fill"
        case .stars:
            return "star.fill"
        }
    }
}

// MARK: - The DEMO mark

/// The DEMO capsule. It has no parameters that can hide it.
struct DemoBadge: View {
    enum Size {
        case small
        case regular
        case large
    }

    var size: Size = .regular

    var body: some View {
        let font: Font
        let horizontal: CGFloat
        let vertical: CGFloat
        switch self.size {
        case .small:
            font = .system(size: 9, weight: .heavy, design: .rounded)
            horizontal = 5
            vertical = 2
        case .regular:
            font = .system(size: 11, weight: .heavy, design: .rounded)
            horizontal = 7
            vertical = 3
        case .large:
            font = .system(size: 15, weight: .heavy, design: .rounded)
            horizontal = 10
            vertical = 4
        }
        return Text(DemoBranding.mark)
            .font(font)
            .kerning(1.0)
            .foregroundColor(.white)
            .padding(.horizontal, horizontal)
            .padding(.vertical, vertical)
            .background(Capsule().fill(DemoPalette.demoOrange))
            .overlay(Capsule().stroke(Color.white.opacity(0.6), lineWidth: 0.5))
            .accessibilityLabel(Text("Demo"))
            .fixedSize()
    }
}

/// A faint diagonal "DEMO" pattern laid over a whole screen. Ignores touches; cannot be turned off.
struct DemoWatermark: View {
    var body: some View {
        GeometryReader { geometry in
            let columns = Int(geometry.size.width / 120) + 3
            let rows = Int(geometry.size.height / 90) + 3
            VStack(spacing: 60) {
                ForEach(0 ..< rows, id: \.self) { row in
                    HStack(spacing: 50) {
                        ForEach(0 ..< columns, id: \.self) { _ in
                            Text(DemoBranding.mark)
                                .font(.system(size: 22, weight: .black, design: .rounded))
                                .foregroundColor(DemoPalette.demoOrange.opacity(0.07))
                        }
                    }
                    .offset(x: row % 2 == 0 ? 0 : 60)
                }
            }
            .rotationEffect(.degrees(-24))
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
            .drawingGroup()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct DemoScreenModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .overlay(DemoWatermark())
            .overlay(alignment: .top) {
                DemoBanner()
            }
    }
}

/// The strip under the navigation bar on every demo screen.
struct DemoBanner: View {
    var body: some View {
        HStack(spacing: 6) {
            DemoBadge(size: .small)
            Text("Local demo data · not real assets")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(.ultraThinMaterial, in: Capsule())
        .padding(.top, 2)
        .allowsHitTesting(false)
    }
}

extension View {
    /// Every demo screen root applies this: the watermark and the banner.
    func demoScreen() -> some View {
        self.modifier(DemoScreenModifier())
    }

    /// Glass on iOS 26 and later, material before.
    @ViewBuilder
    func demoGlass(cornerRadius: CGFloat = 22) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        }
    }

    func demoCard(cornerRadius: CGFloat = 20) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color(UIColor.secondarySystemGroupedBackground))
            )
    }
}

// MARK: - Animated numbers

/// A number that counts to its new value when it changes inside an animation.
struct DemoCountingText: View, Animatable {
    var value: Double
    var format: (Double) -> String

    var animatableData: Double {
        get { self.value }
        set { self.value = newValue }
    }

    var body: some View {
        Text(self.format(self.value))
            .monospacedDigit()
    }
}

enum DemoFormat {
    static func amount(_ value: Int64, _ currency: DemoCurrency, maxFraction: Int = 4) -> String {
        return DemoAmount.format(value, currency: currency, maxFractionDigits: maxFraction)
    }

    static func amountWithTicker(_ value: Int64, _ currency: DemoCurrency) -> String {
        return amount(value, currency) + " " + currency.ticker
    }

    static func animatedAmount(_ currency: DemoCurrency) -> (Double) -> String {
        return { value in
            let minor = Int64(value.rounded())
            return DemoAmount.format(minor, currency: currency, maxFractionDigits: currency == .stars ? 0 : 2)
        }
    }

    static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()

    static func date(_ date: Date) -> String {
        return dateFormatter.string(from: date)
    }

    static func relative(_ date: Date) -> String {
        return relativeFormatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Haptics

enum DemoHaptics {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func soft() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}

// MARK: - Small shared pieces

struct DemoRarityPill: View {
    let rarity: DemoRarity

    var body: some View {
        Text(self.rarity.displayName)
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(DemoPalette.rarity(self.rarity)))
    }
}

struct DemoCurrencyIcon: View {
    let currency: DemoCurrency
    var size: CGFloat = 28

    var body: some View {
        ZStack {
            Circle().fill(DemoPalette.gradient(self.currency))
            Image(systemName: DemoPalette.symbolName(self.currency))
                .font(.system(size: self.size * 0.48, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(width: self.size, height: self.size)
    }
}

struct DemoSectionHeader: View {
    let title: String
    var trailing: String?

    var body: some View {
        HStack {
            Text(self.title.uppercased())
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary)
            Spacer()
            if let trailing = self.trailing {
                Text(trailing)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 6)
    }
}

struct DemoLocalOnlyNote: View {
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "lock.shield")
                .foregroundColor(DemoPalette.demoOrange)
            Text(DemoBranding.localOnlyNotice)
                .font(.footnote)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(DemoPalette.demoOrange.opacity(0.10)))
    }
}

struct DemoEmptyState: View {
    let symbol: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: self.symbol)
                .font(.system(size: 44, weight: .light))
                .foregroundColor(.secondary)
            Text(self.title)
                .font(.headline)
            Text(self.subtitle)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity)
    }
}

/// The overlay shown when Demo Mode is off: nothing can be changed until the user turns it on.
struct DemoModeOffNotice: View {
    @ObservedObject var model: DemoAssetsModel

    var body: some View {
        if !self.model.state.demoModeEnabled {
            HStack(spacing: 10) {
                Image(systemName: "pause.circle.fill")
                    .foregroundColor(DemoPalette.demoOrange)
                Text("Demo Mode is off. Turn it on to add or change demo assets.")
                    .font(.footnote)
                Spacer(minLength: 0)
                Button("Turn On") {
                    self.model.setDemoMode(true)
                }
                .font(.footnote.weight(.semibold))
            }
            .padding(12)
            .demoCard(cornerRadius: 14)
            .padding(.horizontal, 16)
        }
    }
}
