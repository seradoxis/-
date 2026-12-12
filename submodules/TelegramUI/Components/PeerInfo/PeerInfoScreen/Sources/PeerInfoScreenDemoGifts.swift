import Foundation
import UIKit
import Display
import AccountContext
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import PresentationDataUtils
import UndoUI
import DemoAssetsCore

// Fork addition: give a local DEMO gift to any user's profile from its "…" menu. The gift reuses artwork from
// Telegram's public gift catalog, appears in that profile's Gifts tab with a DEMO ribbon on this device only, and
// nothing is bought, sent or upgraded.
extension PeerInfoScreenNode {
    private var demoNativeGifts: DemoNativeGiftsStore {
        return DemoNativeGiftsStore.shared(accountKey: "\(self.context.account.peerId.toInt64())")
    }

    func openDemoGiftMenu() {
        let presentationData = self.presentationData
        let store = self.demoNativeGifts
        let holderPeerId = self.peerId.toInt64()

        var actions: [TextAlertAction] = []
        actions.append(TextAlertAction(type: .defaultAction, title: "Gift", action: { [weak self] in
            self?.openDemoGiftCatalog(unique: false)
        }))
        actions.append(TextAlertAction(type: .defaultAction, title: "Collectible (NFT)", action: { [weak self] in
            self?.openDemoGiftCatalog(unique: true)
        }))
        if store.hasGifts(holderPeerId: holderPeerId) {
            actions.append(TextAlertAction(type: .destructiveAction, title: "Remove DEMO gifts from this profile", action: {
                store.removeAll(holderPeerId: holderPeerId)
            }))
        }
        actions.append(TextAlertAction(type: .genericAction, title: presentationData.strings.Common_Cancel, action: {}))

        self.controller?.present(textAlertController(context: self.context, title: "DEMO gift", text: "Shows a gift in this profile's Gifts tab with a DEMO ribbon, on this device only. Nothing is bought or sent, and nobody else sees it.", actions: actions, actionLayout: .vertical), in: .window(.root))
    }

    private func openDemoGiftCatalog(unique: Bool) {
        let _ = (self.context.engine.payments.cachedStarGifts()
        |> take(1)
        |> deliverOnMainQueue).startStandalone(next: { [weak self] catalog in
            guard let self else {
                return
            }
            var gifts: [StarGift.Gift] = []
            for item in catalog ?? [] {
                if case let .generic(gift) = item {
                    if unique && gift.upgradeStars == nil {
                        continue
                    }
                    gifts.append(gift)
                }
            }
            let presentationData = self.presentationData
            if gifts.isEmpty {
                self.controller?.present(textAlertController(context: self.context, title: "DEMO gift", text: "Telegram's gift catalog has not loaded yet. Open the gift shop once, then try again.", actions: [TextAlertAction(type: .defaultAction, title: presentationData.strings.Common_OK, action: {})]), in: .window(.root))
                return
            }

            var actions: [TextAlertAction] = []
            actions.append(TextAlertAction(type: .defaultAction, title: "Random", action: { [weak self] in
                if let gift = gifts.randomElement() {
                    self?.addDemoGift(gift, unique: unique)
                }
            }))
            for gift in gifts.prefix(8) {
                actions.append(TextAlertAction(type: .defaultAction, title: demoGiftLabel(gift), action: { [weak self] in
                    self?.addDemoGift(gift, unique: unique)
                }))
            }
            actions.append(TextAlertAction(type: .genericAction, title: presentationData.strings.Common_Cancel, action: {}))
            self.controller?.present(textAlertController(context: self.context, title: unique ? "DEMO collectible" : "DEMO gift", text: "Pick the artwork.", actions: actions, actionLayout: .vertical), in: .window(.root))
        })
    }

    private func addDemoGift(_ gift: StarGift.Gift, unique: Bool) {
        let store = self.demoNativeGifts
        let accountPeerId = self.context.account.peerId
        let holderPeerId = self.peerId
        let entry = DemoNativeGift(
            catalogGiftId: gift.id,
            holderPeerId: holderPeerId.toInt64(),
            fromPeerId: holderPeerId == accountPeerId ? nil : accountPeerId.toInt64(),
            isUnique: unique,
            number: unique ? store.nextNumber(catalogGiftId: gift.id) : 0,
            attributeSeed: UInt64.random(in: 0 ... UInt64.max)
        )
        store.add(entry)

        let presentationData = self.presentationData
        self.controller?.present(UndoOverlayController(presentationData: presentationData, content: .info(title: "DEMO gift added", text: "It is in the Gifts tab with a DEMO ribbon, on this device only. Reopen the profile if the tab is not shown yet.", timeout: nil, customUndoText: nil), elevatedLayout: false, animateInAsReplacement: false, action: { _ in return false }), in: .current)
    }
}

private func demoGiftLabel(_ gift: StarGift.Gift) -> String {
    var name = gift.title ?? ""
    if name.isEmpty {
        for attribute in gift.file.attributes {
            if case let .Sticker(displayText, _, _) = attribute {
                name = displayText
                break
            }
        }
    }
    if name.isEmpty {
        name = "Gift"
    }
    return "\(name) · \(gift.price) ⭐️"
}
