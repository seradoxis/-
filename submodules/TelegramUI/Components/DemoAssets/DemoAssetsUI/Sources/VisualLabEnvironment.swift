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

    public init(kind: Kind, name: String, rarityPermille: Int32) {
        self.kind = kind
        self.name = name
        self.rarityPermille = rarityPermille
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

/// What Visual Lab needs from Telegram: the gift catalog and its artwork. Implemented on the Telegram side, so this
/// module stays free of Telegram's account and network code. Completions run on the main queue.
public protocol VisualLabEnvironment: AnyObject {
    /// The signed-in user's id (the holder of "my" demo gifts).
    var accountPeerId: Int64 { get }
    func loadCatalog(_ completion: @escaping ([VisualLabCatalogGift]) -> Void)
    /// The model, symbol and backdrop that `entry.attributeSeed` picks for a collectible.
    func loadAttributes(entry: DemoNativeGift, _ completion: @escaping ([VisualLabAttribute]) -> Void)
    func makeArtworkView(entry: DemoNativeGift) -> VisualLabArtworkView
    /// Opens the user's own profile (Gifts tab) after Visual Lab closes.
    func openOwnProfile()
}

struct VisualLabArtwork: UIViewRepresentable {
    let environment: VisualLabEnvironment
    let entry: DemoNativeGift

    func makeUIView(context: Context) -> UIView {
        let view = self.environment.makeArtworkView(entry: self.entry)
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
