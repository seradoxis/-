import Foundation
import SwiftSignalKit
import TelegramCore
import AccountContext
import DemoAssetsCore

// Fork addition: local demo gifts shown in Telegram's own Gifts tab. They reuse artwork from Telegram's public gift
// catalog, are stored only on this device (DemoNativeGiftsStore) and always carry a DEMO ribbon. Nothing here sends,
// buys or upgrades anything.

private let demoProfileGiftMarkerPrefix = "deadgram-demo:"

/// Whether a gift in a profile list is a local demo gift (never a real one).
public func isDemoProfileGift(_ gift: ProfileGiftsContext.State.StarGift) -> Bool {
    return gift.prepaidUpgradeHash?.hasPrefix(demoProfileGiftMarkerPrefix) == true
}

public func demoProfileGiftId(_ gift: ProfileGiftsContext.State.StarGift) -> UUID? {
    guard let hash = gift.prepaidUpgradeHash, hash.hasPrefix(demoProfileGiftMarkerPrefix) else {
        return nil
    }
    return UUID(uuidString: String(hash.dropFirst(demoProfileGiftMarkerPrefix.count)))
}

public func demoNativeGiftsStore(context: AccountContext) -> DemoNativeGiftsStore {
    return DemoNativeGiftsStore.shared(accountKey: "\(context.account.peerId.toInt64())")
}

private let demoUpgradePreviewCache = Atomic<[Int64: StarGiftUpgradePreview]>(value: [:])

private func demoUpgradePreview(context: AccountContext, giftId: Int64) -> Signal<StarGiftUpgradePreview?, NoError> {
    if let cached = demoUpgradePreviewCache.with({ $0[giftId] }) {
        return .single(cached)
    }
    return context.engine.payments.starGiftUpgradePreview(giftId: giftId)
    |> take(1)
    |> map { preview -> StarGiftUpgradePreview? in
        if let preview {
            let _ = demoUpgradePreviewCache.modify { current in
                var current = current
                current[giftId] = preview
                return current
            }
        }
        return preview
    }
}

private func demoStableInt64(_ id: UUID) -> Int64 {
    let u = id.uuid
    var value: UInt64 = 0
    for byte in [u.0, u.1, u.2, u.3, u.4, u.5, u.6, u.7] {
        value = (value << 8) | UInt64(byte)
    }
    return Int64(bitPattern: value)
}

private func demoUniqueGift(entry: DemoNativeGift, gift: StarGift.Gift, preview: StarGiftUpgradePreview?) -> StarGift.UniqueGift? {
    guard let preview else {
        return nil
    }
    var models: [StarGift.UniqueGift.Attribute] = []
    var patterns: [StarGift.UniqueGift.Attribute] = []
    var backdrops: [StarGift.UniqueGift.Attribute] = []
    for attribute in preview.attributes {
        switch attribute {
        case .model:
            models.append(attribute)
        case .pattern:
            patterns.append(attribute)
        case .backdrop:
            backdrops.append(attribute)
        default:
            break
        }
    }
    guard !models.isEmpty, !patterns.isEmpty, !backdrops.isEmpty else {
        return nil
    }
    let seed = entry.attributeSeed
    func named(_ list: [StarGift.UniqueGift.Attribute], _ name: String?, fallback: Int) -> StarGift.UniqueGift.Attribute {
        if let name {
            for attribute in list {
                switch attribute {
                case let .model(attributeName, _, _, _), let .pattern(attributeName, _, _), let .backdrop(attributeName, _, _, _, _, _, _):
                    if attributeName == name {
                        return attribute
                    }
                default:
                    break
                }
            }
        }
        return list[fallback % list.count]
    }
    let attributes: [StarGift.UniqueGift.Attribute] = [
        named(models, entry.modelName, fallback: Int(seed % UInt64(models.count))),
        named(patterns, entry.patternName, fallback: Int((seed >> 21) % UInt64(patterns.count))),
        named(backdrops, entry.backdropName, fallback: Int((seed >> 42) % UInt64(backdrops.count)))
    ]
    return StarGift.UniqueGift(
        id: demoStableInt64(entry.id),
        giftId: gift.id,
        title: gift.title ?? "Gift",
        number: entry.number,
        slug: "deadgram-demo-\(entry.id.uuidString.lowercased())",
        owner: .peerId(EnginePeer.Id(entry.holderPeerId)),
        attributes: attributes,
        availability: StarGift.UniqueGift.Availability(issued: entry.number, total: max(entry.number, 10000)),
        giftAddress: nil,
        resellAmounts: nil,
        resellForTonOnly: false,
        releasedBy: nil,
        valueAmount: nil,
        valueCurrency: nil,
        valueUsdAmount: nil,
        flags: [],
        themePeerId: nil,
        peerColor: nil,
        hostPeerId: nil,
        minOfferStars: nil,
        craftChancePermille: nil
    )
}

private func demoCatalogGift(context: AccountContext, id: Int64) -> Signal<StarGift.Gift?, NoError> {
    return context.engine.payments.cachedStarGifts()
    |> take(1)
    |> map { catalog -> StarGift.Gift? in
        for item in catalog ?? [] {
            if case let .generic(gift) = item, gift.id == id {
                return gift
            }
        }
        return nil
    }
}

/// The Telegram gift one demo entry shows: the catalog gift, or a collectible built from its upgrade preview.
public func demoNativeStarGift(context: AccountContext, entry: DemoNativeGift) -> Signal<StarGift?, NoError> {
    return demoCatalogGift(context: context, id: entry.catalogGiftId)
    |> mapToSignal { gift -> Signal<StarGift?, NoError> in
        guard let gift else {
            return .single(nil)
        }
        if !entry.isUnique {
            return .single(.generic(gift))
        }
        return demoUpgradePreview(context: context, giftId: gift.id)
        |> map { preview -> StarGift? in
            if let unique = demoUniqueGift(entry: entry, gift: gift, preview: preview) {
                return .unique(unique)
            }
            return .generic(gift)
        }
    }
}

/// Every model, symbol and backdrop Telegram's upgrade preview offers for a catalog gift.
public func demoNativeAllAttributes(context: AccountContext, catalogGiftId: Int64) -> Signal<[StarGift.UniqueGift.Attribute], NoError> {
    return demoUpgradePreview(context: context, giftId: catalogGiftId)
    |> map { preview -> [StarGift.UniqueGift.Attribute] in
        return preview?.attributes ?? []
    }
}

/// The model, symbol and backdrop a demo collectible shows.
public func demoNativeAttributes(context: AccountContext, entry: DemoNativeGift) -> Signal<[StarGift.UniqueGift.Attribute], NoError> {
    return demoNativeStarGift(context: context, entry: entry)
    |> map { gift -> [StarGift.UniqueGift.Attribute] in
        if case let .unique(unique) = gift {
            return unique.attributes
        }
        return []
    }
}

/// The demo gifts that `peerId`'s Gifts tab shows on this device, as Telegram list items marked as demo.
public func demoProfileGifts(context: AccountContext, peerId: EnginePeer.Id) -> Signal<[ProfileGiftsContext.State.StarGift], NoError> {
    let store = demoNativeGiftsStore(context: context)
    let holderPeerId = peerId.toInt64()
    let entries: Signal<[DemoNativeGift], NoError> = Signal { subscriber in
        let token = store.observe(holderPeerId: holderPeerId) { gifts in
            subscriber.putNext(gifts)
        }
        return ActionDisposable {
            store.removeObserver(token)
        }
    }

    return combineLatest(entries, context.engine.payments.cachedStarGifts())
    |> mapToSignal { entries, catalog -> Signal<[ProfileGiftsContext.State.StarGift], NoError> in
        guard !entries.isEmpty, let catalog else {
            return .single([])
        }
        var catalogById: [Int64: StarGift.Gift] = [:]
        for item in catalog {
            if case let .generic(gift) = item {
                catalogById[gift.id] = gift
            }
        }

        let uniqueGiftIds = Array(Set(entries.filter { $0.isUnique }.map { $0.catalogGiftId }))
        let previews: Signal<[Int64: StarGiftUpgradePreview], NoError>
        if uniqueGiftIds.isEmpty {
            previews = .single([:])
        } else {
            previews = combineLatest(uniqueGiftIds.map { giftId -> Signal<(Int64, StarGiftUpgradePreview?), NoError> in
                return demoUpgradePreview(context: context, giftId: giftId)
                |> map { preview -> (Int64, StarGiftUpgradePreview?) in
                    return (giftId, preview)
                }
            })
            |> map { pairs -> [Int64: StarGiftUpgradePreview] in
                var result: [Int64: StarGiftUpgradePreview] = [:]
                for (giftId, preview) in pairs {
                    if let preview {
                        result[giftId] = preview
                    }
                }
                return result
            }
        }

        let senderIds = Array(Set(entries.compactMap { $0.fromPeerId })).map { EnginePeer.Id($0) }
        let senders = context.engine.data.get(EngineDataMap(senderIds.map(TelegramEngine.EngineData.Item.Peer.Peer.init)))

        return combineLatest(previews, senders)
        |> map { previews, senders -> [ProfileGiftsContext.State.StarGift] in
            var result: [ProfileGiftsContext.State.StarGift] = []
            for entry in entries {
                guard let gift = catalogById[entry.catalogGiftId] else {
                    continue
                }
                let starGift: StarGift
                if entry.isUnique, let unique = demoUniqueGift(entry: entry, gift: gift, preview: previews[entry.catalogGiftId]) {
                    starGift = .unique(unique)
                } else {
                    starGift = .generic(gift)
                }
                var fromPeer: EnginePeer?
                if let fromPeerId = entry.fromPeerId, let maybePeer = senders[EnginePeer.Id(fromPeerId)], let peer = maybePeer {
                    fromPeer = peer
                }
                result.append(ProfileGiftsContext.State.StarGift(
                    gift: starGift,
                    reference: nil,
                    fromPeer: fromPeer,
                    date: Int32(entry.date.timeIntervalSince1970),
                    text: nil,
                    entities: nil,
                    nameHidden: false,
                    savedToProfile: true,
                    pinnedToTop: false,
                    convertStars: nil,
                    canUpgrade: false,
                    canExportDate: nil,
                    upgradeStars: nil,
                    transferStars: nil,
                    canTransferDate: nil,
                    canResaleDate: nil,
                    collectionIds: nil,
                    prepaidUpgradeHash: demoProfileGiftMarkerPrefix + entry.id.uuidString,
                    upgradeSeparate: false,
                    dropOriginalDetailsStars: nil,
                    number: nil,
                    isRefunded: false,
                    canCraftAt: nil
                ))
            }
            return result
        }
    }
}
