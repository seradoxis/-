import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// A local marketplace lot: a catalog gift or a collectible made from one. Bought lots disappear from the market on
/// this device only, until "Restore Marketplace".
struct VisualLabOffer: Identifiable, Hashable {
    var id: String
    var gift: VisualLabCatalogGift
    var isUnique: Bool
    var seed: UInt64
    var number: Int32
    /// Price in demo Stars.
    var price: Int64

    var title: String {
        if self.isUnique {
            return "\(self.gift.displayTitle) #\(self.number)"
        }
        return self.gift.displayTitle
    }
}

/// A collectible's look picked by name in the NFT builder. Nil parts fall back to the seed.
struct VisualLabLook: Hashable {
    var model: String?
    var symbol: String?
    var backdrop: String?
}

/// The one state object behind every Visual Lab screen. Balances live in `DemoAssetsStore`; gifts, collectibles,
/// market and appearance in `DemoNativeGiftsStore`, which Telegram's own profile screens read too.
final class VisualLabModel: ObservableObject {
    let store: DemoAssetsStore
    let gifts: DemoNativeGiftsStore
    let environment: VisualLabEnvironment
    let ownPeerId: Int64

    @Published private(set) var state: DemoAssetsState
    @Published private(set) var ownGifts: [DemoNativeGift] = []
    @Published private(set) var soldOfferIds: Set<String> = []
    @Published private(set) var appearance: DemoLabAppearance
    @Published private(set) var catalog: [VisualLabCatalogGift] = []
    @Published private(set) var catalogLoaded = false
    @Published var toast: VisualLabToast?
    @Published var errorMessage: String?

    private var stateToken: DemoObserverToken?
    private var giftsToken: DemoNativeGiftsObserverToken?
    private var anyToken: DemoNativeGiftsObserverToken?

    init(store: DemoAssetsStore, gifts: DemoNativeGiftsStore, environment: VisualLabEnvironment) {
        self.store = store
        self.gifts = gifts
        self.environment = environment
        self.ownPeerId = environment.accountPeerId
        if !store.state.demoModeEnabled {
            store.setDemoModeEnabled(true)
        }
        self.state = store.state
        self.appearance = gifts.appearance
        self.soldOfferIds = gifts.soldOfferIds

        self.stateToken = store.addObserver { [weak self] state in
            self?.state = state
        }
        self.giftsToken = gifts.observe(holderPeerId: self.ownPeerId) { [weak self] items in
            DispatchQueue.main.async {
                self?.ownGifts = items
            }
        }
        self.anyToken = gifts.observeAny { [weak self] in
            DispatchQueue.main.async {
                guard let self else {
                    return
                }
                self.soldOfferIds = self.gifts.soldOfferIds
                self.appearance = self.gifts.appearance
            }
        }
        self.ownGifts = gifts.gifts(holderPeerId: self.ownPeerId)
    }

    deinit {
        if let token = self.stateToken {
            self.store.removeObserver(token)
        }
        if let token = self.giftsToken {
            self.gifts.removeObserver(token)
        }
        if let token = self.anyToken {
            self.gifts.removeObserver(token)
        }
    }

    // MARK: Catalog

    func loadCatalogIfNeeded() {
        if self.catalogLoaded {
            return
        }
        self.environment.loadCatalog { [weak self] catalog in
            guard let self else {
                return
            }
            withAnimation(.easeInOut(duration: 0.25)) {
                self.catalog = catalog
                self.catalogLoaded = true
            }
        }
    }

    func catalogGift(id: Int64) -> VisualLabCatalogGift? {
        return self.catalog.first(where: { $0.id == id })
    }

    var ownPlainGifts: [DemoNativeGift] {
        return self.ownGifts.filter { !$0.isUnique }
    }

    var ownCollectibles: [DemoNativeGift] {
        return self.ownGifts.filter { $0.isUnique }
    }

    func title(for entry: DemoNativeGift) -> String {
        let base = self.catalogGift(id: entry.catalogGiftId)?.displayTitle ?? "Gift"
        return entry.isUnique ? "\(base) #\(entry.number)" : base
    }

    /// An entry used only to draw a catalog gift's artwork.
    func previewEntry(catalogGiftId: Int64, unique: Bool = false, seed: UInt64 = 0, number: Int32 = 0, look: VisualLabLook? = nil) -> DemoNativeGift {
        return DemoNativeGift(id: VisualLabModel.previewId, catalogGiftId: catalogGiftId, holderPeerId: self.ownPeerId, fromPeerId: nil, date: Date(timeIntervalSince1970: 0), isUnique: unique, number: number, attributeSeed: seed, modelName: look?.model, patternName: look?.symbol, backdropName: look?.backdrop)
    }

    private static let previewId = UUID(uuidString: "00000000-0000-0000-0000-0000000000AB")!

    // MARK: Feedback

    func show(_ symbol: String, _ text: String) {
        DemoHaptics.success()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            self.toast = VisualLabToast(symbol: symbol, text: text)
        }
        let id = self.toast?.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self] in
            guard let self, self.toast?.id == id else {
                return
            }
            withAnimation(.easeOut(duration: 0.25)) {
                self.toast = nil
            }
        }
    }

    @discardableResult
    private func perform(_ action: () throws -> Void) -> Bool {
        do {
            try action()
            return true
        } catch let error as DemoAssetsError {
            DemoHaptics.error()
            self.errorMessage = error.description
            return false
        } catch {
            DemoHaptics.error()
            self.errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: Stars and Gram

    func balance(_ currency: DemoCurrency) -> Int64 {
        return self.state.balance(currency)
    }

    func add(_ currency: DemoCurrency, amount: Int64) {
        if self.perform({ try self.store.credit(currency, amount: amount, note: "Visual Lab") }) {
            self.show("plus.circle.fill", "+\(DemoFormat.amountWithTicker(amount, currency)) added · DEMO")
        }
    }

    func remove(_ currency: DemoCurrency, amount: Int64) {
        if self.perform({ try self.store.debit(currency, amount: amount, title: "Demo \(currency.displayName) removed") }) {
            self.show("minus.circle.fill", "−\(DemoFormat.amountWithTicker(amount, currency)) removed · DEMO")
        }
    }

    func set(_ currency: DemoCurrency, to value: Int64) {
        if self.perform({ try self.store.setBalance(currency, to: value) }) {
            self.show("pencil.circle.fill", "Balance set to \(DemoFormat.amountWithTicker(value, currency)) · DEMO")
        }
    }

    func reset(_ currency: DemoCurrency) {
        if self.perform({ try self.store.resetBalance(currency) }) {
            self.show("arrow.counterclockwise.circle.fill", "\(currency.displayName) reset · DEMO")
        }
    }

    // MARK: Gifts and collectibles

    func addGift(_ gift: VisualLabCatalogGift, quantity: Int) {
        let count = max(1, min(quantity, 99))
        for index in 0 ..< count {
            self.gifts.add(DemoNativeGift(catalogGiftId: gift.id, holderPeerId: self.ownPeerId, fromPeerId: nil, date: Date().addingTimeInterval(Double(index) * 0.001), isUnique: false, number: 0, attributeSeed: 0))
        }
        self.show("gift.fill", count == 1 ? "\(gift.displayTitle) added to your profile · DEMO" : "\(count) × \(gift.displayTitle) added · DEMO")
    }

    /// Adds one collectible with exactly the look and number picked in the NFT builder, so the profile shows the
    /// same item as the builder's preview.
    func addCollectible(_ gift: VisualLabCatalogGift, seed: UInt64, look: VisualLabLook, number: Int32, visualValue: Int64?, salePrice: Int64?) {
        let number = number > 0 ? number : self.gifts.nextNumber(catalogGiftId: gift.id)
        self.gifts.add(DemoNativeGift(catalogGiftId: gift.id, holderPeerId: self.ownPeerId, fromPeerId: nil, isUnique: true, number: number, attributeSeed: seed, visualValue: visualValue, modelName: look.model, patternName: look.symbol, backdropName: look.backdrop, salePrice: salePrice))
        self.show("sparkles", "\(gift.displayTitle) #\(number) added to your profile · DEMO")
    }

    func removeGift(_ entry: DemoNativeGift) {
        self.gifts.remove(id: entry.id)
        self.show("trash.fill", "\(self.title(for: entry)) removed · DEMO")
    }

    /// Free local upgrade of a demo gift into a demo collectible (Telegram's real models, symbols and backdrops).
    @discardableResult
    func upgradeGift(_ entry: DemoNativeGift, seed: UInt64 = UInt64.random(in: 0 ... UInt64.max), look: VisualLabLook? = nil, number: Int32? = nil) -> DemoNativeGift? {
        let upgraded = self.gifts.upgrade(id: entry.id, seed: seed, modelName: look?.model, patternName: look?.symbol, backdropName: look?.backdrop, number: (number ?? 0) > 0 ? number : nil)
        if let upgraded {
            self.show("sparkles", "Upgraded to \(self.title(for: upgraded)) · DEMO")
        }
        return upgraded
    }

    func setVisualValue(_ entry: DemoNativeGift, value: Int64?) {
        self.gifts.setVisualValue(id: entry.id, value: value)
        self.show("tag.fill", "Visual value updated · DEMO")
    }

    /// A local "for sale" price, shown on the profile tile and in "Your listings". Nothing is listed anywhere else.
    func setSalePrice(_ entry: DemoNativeGift, price: Int64?) {
        self.gifts.setSalePrice(id: entry.id, price: price)
        if let price {
            self.show("tag.fill", "Listed for \(VisualLabFormat.stars(price)) · only on this device · DEMO")
        } else {
            self.show("tag.slash.fill", "Removed from sale · DEMO")
        }
    }

    var ownListings: [DemoNativeGift] {
        return self.ownGifts.filter { $0.salePrice != nil }
    }

    // MARK: Marketplace

    var offers: [VisualLabOffer] {
        var result: [VisualLabOffer] = []
        for gift in self.catalog {
            let id = "g\(gift.id)"
            if !self.soldOfferIds.contains(id) {
                result.append(VisualLabOffer(id: id, gift: gift, isUnique: false, seed: 0, number: 0, price: max(gift.price, 1)))
            }
        }
        for gift in self.catalog where gift.isUpgradable {
            for k in 0 ..< 2 {
                let id = "u\(gift.id)-\(k)"
                if self.soldOfferIds.contains(id) {
                    continue
                }
                let seed = VisualLabModel.mix(UInt64(bitPattern: gift.id) &+ UInt64(k) &* 0x9E3779B97F4A7C15)
                let number = Int32(1 + seed % 40000)
                let base = max(gift.price + (gift.upgradePrice ?? 0), 1)
                result.append(VisualLabOffer(id: id, gift: gift, isUnique: true, seed: seed, number: number, price: base * Int64(3 + k * 4)))
            }
        }
        return result
    }

    static func mix(_ value: UInt64) -> UInt64 {
        var z = value &+ 0x9E3779B97F4A7C15
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    /// Pays with demo Stars, adds the item to the user's profile and hides the lot from this device's market.
    @discardableResult
    func buy(_ offer: VisualLabOffer) -> Bool {
        let paid = self.perform {
            try self.store.debit(.stars, amount: offer.price, title: "Bought \(offer.title) (local market)", kind: .simulatedMarketPurchase)
        }
        guard paid else {
            return false
        }
        self.gifts.add(DemoNativeGift(catalogGiftId: offer.gift.id, holderPeerId: self.ownPeerId, fromPeerId: nil, isUnique: offer.isUnique, number: offer.number, attributeSeed: offer.seed, visualValue: offer.isUnique ? offer.price : nil))
        self.gifts.markOfferSold(offer.id)
        self.show("bag.fill", "\(offer.title) is in your profile · DEMO")
        return true
    }

    func restoreMarketplace() {
        self.gifts.restoreMarketplace()
        self.show("arrow.uturn.backward.circle.fill", "Marketplace restored · DEMO")
    }

    // MARK: Appearance

    func setAppearance(_ appearance: DemoLabAppearance) {
        DemoHaptics.selection()
        self.gifts.setAppearance(appearance)
    }

    // MARK: DEMO card

    /// Collections whose backdrops the DEMO card may use.
    static let cardBackdropCollections = ["Plush Pepe"]

    var card: DemoLabCard {
        return self.appearance.card ?? DemoLabCard()
    }

    private func updateCard(_ f: (inout DemoLabCard) -> Void) {
        var appearance = self.gifts.appearance
        var card = appearance.card ?? DemoLabCard()
        f(&card)
        appearance.card = card
        self.gifts.setAppearance(appearance)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            self.appearance = appearance
        }
    }

    /// Moves demo Gram from the Visual Lab balance onto the DEMO card.
    func topUpCard(amount: Int64) {
        guard amount > 0 else {
            return
        }
        if self.perform({ try self.store.debit(.gram, amount: amount, title: "Moved to DEMO card", kind: .simulatedSend) }) {
            self.updateCard { $0.balance += amount }
            self.show("creditcard.fill", "+\(DemoFormat.amountWithTicker(amount, .gram)) on your DEMO card")
        }
    }

    /// Moves demo Gram from the DEMO card back to the Visual Lab balance.
    func withdrawCard(amount: Int64) {
        let amount = min(amount, self.card.balance)
        guard amount > 0 else {
            return
        }
        if self.perform({ try self.store.credit(.gram, amount: amount, note: "From DEMO card") }) {
            self.updateCard { $0.balance -= amount }
            self.show("arrow.uturn.backward.circle.fill", "\(DemoFormat.amountWithTicker(amount, .gram)) back to Visual Lab · DEMO")
        }
    }

    func addCardSticker(_ entry: DemoNativeGift) {
        guard self.card.stickers.count < DemoLabCard.maxStickers else {
            self.errorMessage = "The DEMO card holds up to \(DemoLabCard.maxStickers) stickers."
            return
        }
        let index = Double(self.card.stickers.count)
        self.updateCard { $0.stickers.append(DemoLabCard.Sticker(giftId: entry.id, x: 0.55 + 0.07 * index.truncatingRemainder(dividingBy: 4.0), y: 0.6 - 0.05 * index)) }
        DemoHaptics.success()
    }

    func moveCardSticker(id: UUID, x: Double, y: Double) {
        self.updateCard { card in
            if let index = card.stickers.firstIndex(where: { $0.id == id }) {
                card.stickers[index].x = max(0.08, min(0.92, x))
                card.stickers[index].y = max(0.1, min(0.9, y))
            }
        }
    }

    func resizeCardSticker(id: UUID, scale: Double) {
        self.updateCard { card in
            if let index = card.stickers.firstIndex(where: { $0.id == id }) {
                card.stickers[index].scale = max(0.6, min(1.8, scale))
            }
        }
    }

    func removeCardSticker(id: UUID) {
        self.updateCard { $0.stickers.removeAll(where: { $0.id == id }) }
        DemoHaptics.selection()
    }

    func setCardBackdrop(collectionId: Int64?, name: String?) {
        self.updateCard {
            $0.backdropCollectionId = collectionId
            $0.backdropName = name
        }
        DemoHaptics.selection()
    }

    // MARK: Resets

    func resetGifts() {
        self.gifts.removeAll(holderPeerId: self.ownPeerId, unique: false)
        self.show("arrow.counterclockwise.circle.fill", "Gifts reset · DEMO")
    }

    func resetCollectibles() {
        self.gifts.removeAll(holderPeerId: self.ownPeerId, unique: true)
        self.show("arrow.counterclockwise.circle.fill", "NFT reset · DEMO")
    }

    /// Everything Visual Lab made, on every profile: balances, history, gifts, collectibles, market and badge.
    func resetAll() {
        self.store.eraseAllDemoData()
        if !self.store.state.demoModeEnabled {
            self.store.setDemoModeEnabled(true)
        }
        self.gifts.eraseAll()
        self.show("arrow.counterclockwise.circle.fill", "Visual Lab reset · DEMO")
    }
}
