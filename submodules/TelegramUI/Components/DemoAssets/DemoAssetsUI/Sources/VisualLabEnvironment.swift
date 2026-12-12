import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// A gift from Telegram's public gift catalog, as Visual Lab shows it. Only its look is used: nothing is bought.
public struct VisualLabCatalogGift: Identifiable, Hashable {
    public var id: Int64
    public var title: String
    public var emoji: String
    /// Catalog price in Stars, shown as the gift's visual price.
    public var price: Int64
    /// Total supply of a limited gift, nil for unlimited gifts.
    public var totalSupply: Int32?
    public var isUpgradable: Bool
    public var upgradePrice: Int64?

    public init(id: Int64, title: String, emoji: String, price: Int64, totalSupply: Int32?, isUpgradable: Bool, upgradePrice: Int64?) {
        self.id = id
        self.title = title
        self.emoji = emoji
        self.price = price
        self.totalSupply = totalSupply
        self.isUpgradable = isUpgradable
        self.upgradePrice = upgradePrice
    }

    public var isLimited: Bool {
        return self.totalSupply != nil
    }

    /// "Plush Pepe" or "🎁 Gift".
    public var displayTitle: String {
        if !self.title.isEmpty {
            return self.title
        }
        return self.emoji.isEmpty ? "Gift" : "\(self.emoji) Gift"
    }
}

/// One collectible attribute (model, pattern or backdrop) from Telegram's catalog.
public struct VisualLabAttribute: Hashable {
    public enum Kind: String, Hashable {
        case model = "Model"
        case pattern = "Symbol"
        case backdrop = "Backdrop"
    }

    public var kind: Kind
    public var name: String
    /// Rarity in permille (12 = 1.2%), 0 when unknown.
    public var rarityPermille: Int32
    /// Backdrop colors (0xRRGGBB), center and edge.
    public var innerColor: UInt32?
    public var outerColor: UInt32?

    public init(kind: Kind, name: String, rarityPermille: Int32, innerColor: UInt32? = nil, outerColor: UInt32? = nil) {
        self.kind = kind
        self.name = name
        self.rarityPermille = rarityPermille
        self.innerColor = innerColor
        self.outerColor = outerColor
    }

    public var rarityText: String {
        guard self.rarityPermille > 0 else {
            return ""
        }
        let percent = Double(self.rarityPermille) / 10.0
        return percent < 1.0 ? String(format: "%.1f%%", percent) : String(format: "%g%%", percent)
    }
}

/// A view that shows a gift's artwork from Telegram's catalog, with the DEMO ribbon.
public protocol VisualLabArtworkView: UIView {
    func setEntry(_ entry: DemoNativeGift)
}

/// Telegram's own Settings icons that Visual Lab uses, so its menu looks like the rest of the app.
public enum VisualLabIcon: CaseIterable, Hashable {
    case stars
    case gram
    case earnings
    case gifts
    case collectibles
    case market
    case appearance
    case profile
    case reset
}

/// What Visual Lab needs from Telegram: the gift catalog and its artwork. Implemented on the Telegram side, so this
/// module stays free of Telegram's account and network code. Completions run on the main queue.
public protocol VisualLabEnvironment: AnyObject {
    /// The signed-in user's id (the holder of "my" demo gifts).
    var accountPeerId: Int64 { get }
    func loadCatalog(_ completion: @escaping ([VisualLabCatalogGift]) -> Void)
    /// The model, symbol and backdrop that `entry.attributeSeed` picks for a collectible.
    func loadAttributes(entry: DemoNativeGift, _ completion: @escaping ([VisualLabAttribute]) -> Void)
    /// Every model, symbol and backdrop Telegram offers for an upgradable catalog gift (for the NFT builder).
    func loadAllAttributes(catalogGiftId: Int64, _ completion: @escaping ([VisualLabAttribute]) -> Void)
    /// A grid tile, as in a profile's Gifts tab.
    func makeArtworkView(entry: DemoNativeGift) -> VisualLabArtworkView
    /// The large animated header Telegram's own gift screen shows (backdrop, symbols, model).
    func makeHeaderView(entry: DemoNativeGift) -> VisualLabArtworkView
    /// Only the gift's animated model, no frame or background (a sticker for the DEMO card).
    func makeStickerView(entry: DemoNativeGift) -> VisualLabArtworkView
    func icon(_ icon: VisualLabIcon) -> UIImage?
    /// Opens the user's own profile (Gifts tab) after Visual Lab closes.
    func openOwnProfile()
}

struct VisualLabArtwork: UIViewRepresentable {
    let environment: VisualLabEnvironment
    let entry: DemoNativeGift
    var isHeader: Bool = false
    var isSticker: Bool = false

    func makeUIView(context: Context) -> UIView {
        let view: UIView
        if self.isSticker {
            view = self.environment.makeStickerView(entry: self.entry)
        } else if self.isHeader {
            view = self.environment.makeHeaderView(entry: self.entry)
        } else {
            view = self.environment.makeArtworkView(entry: self.entry)
        }
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        (uiView as? VisualLabArtworkView)?.setEntry(self.entry)
    }
}

/// A short message at the bottom of Visual Lab. Always says DEMO.
struct VisualLabToast: Identifiable, Equatable {
    let id = UUID()
    var symbol: String
    var text: String
}

/// One of Telegram's Settings icons (rounded square), or an SF Symbol fallback in the same shape.
struct VisualLabIconView: View {
    let environment: VisualLabEnvironment
    let icon: VisualLabIcon
    var size: CGFloat = 30

    var body: some View {
        if let image = self.environment.icon(self.icon) {
            Image(uiImage: image)
                .resizable()
                .interpolation(.high)
                .frame(width: self.size, height: self.size)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: self.size * 0.24, style: .continuous)
                    .fill(VisualLabIconView.fallbackColor(self.icon))
                Image(systemName: VisualLabIconView.fallbackSymbol(self.icon))
                    .font(.system(size: self.size * 0.5, weight: .semibold))
                    .foregroundColor(.white)
            }
            .frame(width: self.size, height: self.size)
        }
    }

    static func fallbackSymbol(_ icon: VisualLabIcon) -> String {
        switch icon {
        case .stars: return "star.fill"
        case .gram: return "diamond.fill"
        case .earnings: return "chart.line.uptrend.xyaxis"
        case .gifts: return "gift.fill"
        case .collectibles: return "sparkles"
        case .market: return "bag.fill"
        case .appearance: return "paintbrush.fill"
        case .profile: return "person.crop.circle.fill"
        case .reset: return "arrow.counterclockwise"
        }
    }

    static func fallbackColor(_ icon: VisualLabIcon) -> Color {
        switch icon {
        case .stars: return Color(red: 1.0, green: 0.68, blue: 0.0)
        case .gram, .earnings: return Color(red: 0.0, green: 0.48, blue: 1.0)
        case .gifts: return Color(red: 0.94, green: 0.35, blue: 0.45)
        case .collectibles: return Color(red: 0.6, green: 0.36, blue: 0.9)
        case .market: return Color(red: 0.2, green: 0.74, blue: 0.4)
        case .appearance: return Color(red: 0.2, green: 0.67, blue: 0.95)
        case .profile: return Color(red: 1.0, green: 0.27, blue: 0.23)
        case .reset: return Color.gray
        }
    }
}
