import Foundation
import UIKit
import Display
import ComponentFlow
import SwiftSignalKit
import TelegramCore
import AccountContext
import GiftItemComponent
import GiftAnimationComponent
import TelegramPresentationData
import EmojiTextAttachmentView
import TextFormat
import DemoAssetsCore
import DemoAssetsUI

// Fork addition: Visual Lab's window into Telegram's public gift catalog. It only reads the catalog (artwork, names,
// prices, upgrade previews); nothing is bought, sent or upgraded.
public final class VisualLabTelegramEnvironment: VisualLabEnvironment {
    private let context: AccountContext
    private let openOwnProfileImpl: () -> Void
    private let catalogUpdateDisposable = MetaDisposable()

    public init(context: AccountContext, openOwnProfile: @escaping () -> Void) {
        self.context = context
        self.openOwnProfileImpl = openOwnProfile
    }

    deinit {
        self.catalogUpdateDisposable.dispose()
    }

    public var accountPeerId: Int64 {
        return self.context.account.peerId.toInt64()
    }

    public func loadCatalog(_ completion: @escaping ([VisualLabCatalogGift]) -> Void) {
        // Refreshes the cached catalog from Telegram if it is missing or old.
        self.catalogUpdateDisposable.set(self.context.engine.payments.keepStarGiftsUpdated().startStrict())

        let _ = (self.context.engine.payments.cachedStarGifts()
        |> filter { $0 != nil }
        |> take(1)
        |> timeout(15.0, queue: Queue.mainQueue(), alternate: .single([]))
        |> deliverOnMainQueue).startStandalone(next: { catalog in
            var result: [VisualLabCatalogGift] = []
            for item in catalog ?? [] {
                guard case let .generic(gift) = item else {
                    continue
                }
                result.append(VisualLabCatalogGift(
                    id: gift.id,
                    title: gift.title ?? "",
                    emoji: visualLabStickerEmoji(gift.file),
                    price: gift.price,
                    totalSupply: gift.availability.map { $0.total },
                    isUpgradable: gift.upgradeStars != nil,
                    upgradePrice: gift.upgradeStars
                ))
            }
            completion(result)
        })
    }

    public func loadAttributes(entry: DemoNativeGift, _ completion: @escaping ([VisualLabAttribute]) -> Void) {
        let _ = (demoNativeAttributes(context: self.context, entry: entry)
        |> take(1)
        |> deliverOnMainQueue).startStandalone(next: { attributes in
            completion(visualLabAttributes(attributes))
        })
    }

    public func loadAllAttributes(catalogGiftId: Int64, _ completion: @escaping ([VisualLabAttribute]) -> Void) {
        let _ = (demoNativeAllAttributes(context: self.context, catalogGiftId: catalogGiftId)
        |> take(1)
        |> deliverOnMainQueue).startStandalone(next: { attributes in
            completion(visualLabAttributes(attributes))
        })
    }

    public func makeArtworkView(entry: DemoNativeGift) -> VisualLabArtworkView {
        return VisualLabTelegramArtworkView(context: self.context, entry: entry)
    }

    public func makeHeaderView(entry: DemoNativeGift) -> VisualLabArtworkView {
        return VisualLabTelegramHeaderView(context: self.context, entry: entry)
    }

    public func makeStickerView(entry: DemoNativeGift) -> VisualLabArtworkView {
        return VisualLabTelegramStickerView(context: self.context, entry: entry)
    }

    public func icon(_ icon: VisualLabIcon) -> UIImage? {
        switch icon {
        case .stars:
            return PresentationResourcesSettings.stars
        case .gram:
            return PresentationResourcesSettings.ton
        case .earnings:
            return PresentationResourcesSettings.gramEarnings
        case .gifts:
            return PresentationResourcesSettings.premiumGift
        case .collectibles:
            return PresentationResourcesSettings.business
        case .market:
            return PresentationResourcesSettings.storageUsage
        case .appearance:
            return PresentationResourcesSettings.yourColor
        case .profile:
            return PresentationResourcesSettings.myProfile
        case .reset:
            return PresentationResourcesSettings.dataAndStorage
        }
    }

    public func openOwnProfile() {
        self.openOwnProfileImpl()
    }
}

private func visualLabAttributes(_ attributes: [StarGift.UniqueGift.Attribute]) -> [VisualLabAttribute] {
    var result: [VisualLabAttribute] = []
    for attribute in attributes {
        switch attribute {
        case let .model(name, _, rarity, _):
            result.append(VisualLabAttribute(kind: .model, name: name, rarityPermille: rarity.permilleValue))
        case let .pattern(name, _, rarity):
            result.append(VisualLabAttribute(kind: .pattern, name: name, rarityPermille: rarity.permilleValue))
        case let .backdrop(name, _, innerColor, outerColor, _, _, rarity):
            result.append(VisualLabAttribute(kind: .backdrop, name: name, rarityPermille: rarity.permilleValue, innerColor: UInt32(bitPattern: innerColor) & 0xFFFFFF, outerColor: UInt32(bitPattern: outerColor) & 0xFFFFFF))
        default:
            break
        }
    }
    return result
}

private func visualLabStickerEmoji(_ file: TelegramMediaFile) -> String {
    for attribute in file.attributes {
        if case let .Sticker(displayText, _, _) = attribute {
            return displayText
        }
    }
    return ""
}

/// Telegram's own gift tile (GiftItemComponent) for a demo entry, always with the red DEMO ribbon.
final class VisualLabTelegramArtworkView: UIView, VisualLabArtworkView {
    private let context: AccountContext
    private let componentView = ComponentView<Empty>()
    private let disposable = MetaDisposable()
    private var entry: DemoNativeGift?
    private var gift: StarGift?

    init(context: AccountContext, entry: DemoNativeGift) {
        self.context = context
        super.init(frame: CGRect())
        self.isUserInteractionEnabled = false
        self.setEntry(entry)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        self.disposable.dispose()
    }

    func setEntry(_ entry: DemoNativeGift) {
        if self.entry == entry {
            return
        }
        self.entry = entry
        self.disposable.set((demoNativeStarGift(context: self.context, entry: entry)
        |> deliverOnMainQueue).startStrict(next: { [weak self] gift in
            guard let self else {
                return
            }
            self.gift = gift
            self.updateComponent()
        }))
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.updateComponent()
    }

    private func updateComponent() {
        guard let gift = self.gift, self.bounds.width > 1.0 else {
            return
        }
        let presentationData = self.context.sharedContext.currentPresentationData.with { $0 }
        let subject: GiftItemComponent.Subject
        switch gift {
        case let .generic(gift):
            subject = .starGift(gift: gift, price: "")
        case let .unique(gift):
            subject = .uniqueGift(gift: gift, price: nil)
        }
        let size = self.componentView.update(
            transition: .immediate,
            component: AnyComponent(GiftItemComponent(
                context: self.context,
                style: .glass,
                theme: presentationData.theme,
                strings: presentationData.strings,
                subject: subject,
                ribbon: GiftItemComponent.Ribbon(text: DemoNativeGiftsStore.ribbonText, font: .larger, color: .red),
                mode: .grid
            )),
            environment: {},
            containerSize: self.bounds.size
        )
        if let view = self.componentView.view {
            if view.superview == nil {
                view.isUserInteractionEnabled = false
                self.addSubview(view)
            }
            view.frame = CGRect(origin: CGPoint(x: floor((self.bounds.width - size.width) * 0.5), y: floor((self.bounds.height - size.height) * 0.5)), size: size)
        }
    }
}

/// The big animated header from Telegram's own gift screen (GiftCompositionComponent) for a demo entry. The DEMO
/// mark is drawn by Visual Lab right below it.
final class VisualLabTelegramHeaderView: UIView, VisualLabArtworkView {
    private let context: AccountContext
    private let componentView = ComponentView<Empty>()
    private let disposable = MetaDisposable()
    private var entry: DemoNativeGift?
    private var subject: GiftCompositionComponent.Subject?

    init(context: AccountContext, entry: DemoNativeGift) {
        self.context = context
        super.init(frame: CGRect())
        self.isUserInteractionEnabled = false
        self.clipsToBounds = true
        self.setEntry(entry)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        self.disposable.dispose()
    }

    func setEntry(_ entry: DemoNativeGift) {
        if self.entry == entry {
            return
        }
        self.entry = entry
        self.disposable.set((demoNativeStarGift(context: self.context, entry: entry)
        |> deliverOnMainQueue).startStrict(next: { [weak self] gift in
            guard let self else {
                return
            }
            switch gift {
            case let .generic(gift):
                self.subject = .generic(gift.file)
            case let .unique(gift):
                self.subject = .unique(nil, gift)
            case .none:
                self.subject = nil
            }
            self.updateComponent()
        }))
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.updateComponent()
    }

    private func updateComponent() {
        guard let subject = self.subject, self.bounds.width > 1.0 else {
            return
        }
        let presentationData = self.context.sharedContext.currentPresentationData.with { $0 }
        let size = self.componentView.update(
            transition: .immediate,
            component: AnyComponent(GiftCompositionComponent(
                context: self.context,
                theme: presentationData.theme,
                subject: subject,
                animationOffset: CGPoint(x: 0.0, y: 12.0)
            )),
            environment: {},
            containerSize: self.bounds.size
        )
        if let view = self.componentView.view {
            if view.superview == nil {
                view.isUserInteractionEnabled = false
                self.addSubview(view)
            }
            view.frame = CGRect(origin: CGPoint(x: floor((self.bounds.width - size.width) * 0.5), y: floor((self.bounds.height - size.height) * 0.5)), size: size)
        }
    }
}

/// Only the animated model of a demo gift (the catalog sticker, or the collectible's model), for the DEMO card.
final class VisualLabTelegramStickerView: UIView, VisualLabArtworkView {
    private let context: AccountContext
    private let disposable = MetaDisposable()
    private var entry: DemoNativeGift?
    private var file: TelegramMediaFile?
    private var animationLayer: InlineStickerItemLayer?

    init(context: AccountContext, entry: DemoNativeGift) {
        self.context = context
        super.init(frame: CGRect())
        self.isUserInteractionEnabled = false
        self.setEntry(entry)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        self.disposable.dispose()
    }

    func setEntry(_ entry: DemoNativeGift) {
        if self.entry == entry {
            return
        }
        self.entry = entry
        self.disposable.set((demoNativeStarGift(context: self.context, entry: entry)
        |> deliverOnMainQueue).startStrict(next: { [weak self] gift in
            guard let self else {
                return
            }
            var file: TelegramMediaFile?
            switch gift {
            case let .generic(gift):
                file = gift.file
            case let .unique(gift):
                for attribute in gift.attributes {
                    if case let .model(_, modelFile, _, _) = attribute {
                        file = modelFile
                    }
                }
            case .none:
                break
            }
            if self.file?.fileId != file?.fileId {
                self.file = file
                self.animationLayer?.removeFromSuperlayer()
                self.animationLayer = nil
            }
            self.updateLayer()
        }))
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.updateLayer()
    }

    private func updateLayer() {
        guard let file = self.file, self.bounds.width > 1.0 else {
            return
        }
        let size = min(self.bounds.width, self.bounds.height)
        if self.animationLayer == nil {
            let animationLayer = InlineStickerItemLayer(
                context: self.context,
                userLocation: .other,
                attemptSynchronousLoad: false,
                emoji: ChatTextInputTextCustomEmojiAttribute(interactivelySelectedFromPackId: nil, fileId: file.fileId.id, file: file),
                file: file,
                cache: self.context.animationCache,
                renderer: self.context.animationRenderer,
                unique: true,
                placeholderColor: UIColor(white: 1.0, alpha: 0.15),
                pointSize: CGSize(width: size * 2.0, height: size * 2.0)
            )
            animationLayer.isVisibleForAnimations = true
            self.layer.addSublayer(animationLayer)
            self.animationLayer = animationLayer
        }
        self.animationLayer?.frame = CGRect(x: floor((self.bounds.width - size) * 0.5), y: floor((self.bounds.height - size) * 0.5), width: size, height: size)
    }
}
