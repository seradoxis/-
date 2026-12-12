import Foundation

/// A demo gift shown inside Telegram's own gift lists (a profile's Gifts tab), with a DEMO ribbon.
///
/// It points at a gift from Telegram's public gift catalog only for its artwork; nothing is bought, sent or
/// upgraded. `holderPeerId` is the profile that shows it, on this device only: other people never see it.
public struct DemoNativeGift: Codable, Hashable, Identifiable {
    public var id: UUID
    /// Catalog gift whose artwork is used.
    public var catalogGiftId: Int64
    /// The profile (user id) whose Gifts tab shows this demo gift.
    public var holderPeerId: Int64
    /// Shown as the sender, if any.
    public var fromPeerId: Int64?
    public var date: Date
    /// Shown as a collectible (model, pattern, backdrop from the catalog's upgrade preview).
    public var isUnique: Bool
    /// Collectible number, shown next to the DEMO mark.
    public var number: Int32
    /// Picks the collectible's model, pattern and backdrop.
    public var attributeSeed: UInt64
    /// Visual value in Stars set in Visual Lab (shown with the DEMO mark), if any.
    public var visualValue: Int64?
    /// Attributes picked by name in Visual Lab's NFT builder; nil means "picked by attributeSeed".
    public var modelName: String?
    public var patternName: String?
    public var backdropName: String?
    /// A local "for sale" price in Stars, shown only on this device.
    public var salePrice: Int64?

    public init(id: UUID = UUID(), catalogGiftId: Int64, holderPeerId: Int64, fromPeerId: Int64?, date: Date = Date(), isUnique: Bool, number: Int32, attributeSeed: UInt64, visualValue: Int64? = nil, modelName: String? = nil, patternName: String? = nil, backdropName: String? = nil, salePrice: Int64? = nil) {
        self.id = id
        self.catalogGiftId = catalogGiftId
        self.holderPeerId = holderPeerId
        self.fromPeerId = fromPeerId
        self.date = date
        self.isUnique = isUnique
        self.number = number
        self.attributeSeed = attributeSeed
        self.visualValue = visualValue
        self.modelName = modelName
        self.patternName = patternName
        self.backdropName = backdropName
        self.salePrice = salePrice
    }
}

/// The test badge Visual Lab can show on the user's own profile. It is a text pill that says DEMO, never a
/// verification check mark.
public struct DemoLabAppearance: Codable, Hashable {
    public enum Style: String, Codable, CaseIterable, Hashable {
        case lab
        case tester
        case beta
        case developer
        case collector
        case creator
        case earlyBird
        case vip
        case night

        public var title: String {
            switch self {
            case .lab:
                return "Lab"
            case .tester:
                return "Tester"
            case .beta:
                return "Beta"
            case .developer:
                return "Dev"
            case .collector:
                return "Collector"
            case .creator:
                return "Creator"
            case .earlyBird:
                return "Early Bird"
            case .vip:
                return "VIP"
            case .night:
                return "Night Owl"
            }
        }

        public var symbol: String {
            switch self {
            case .lab:
                return "🧪"
            case .tester:
                return "🛠"
            case .beta:
                return "β"
            case .developer:
                return "💻"
            case .collector:
                return "💎"
            case .creator:
                return "🎨"
            case .earlyBird:
                return "🐣"
            case .vip:
                return "🎟"
            case .night:
                return "🌙"
            }
        }

        /// 0xRRGGBB.
        public var color: UInt32 {
            switch self {
            case .lab:
                return 0x8E5CF7
            case .tester:
                return 0xF09A37
            case .beta:
                return 0x2FB5A5
            case .developer:
                return 0x3A3F4B
            case .collector:
                return 0x2A7BEF
            case .creator:
                return 0xE0336B
            case .earlyBird:
                return 0x5BB33A
            case .vip:
                return 0xC8962E
            case .night:
                return 0x4B3BD1
            }
        }
    }

    public var badgeEnabled: Bool
    public var style: Style
    /// Visual Lab's DEMO card (its own local balance, stickers and backdrop). Nil until first used.
    public var card: DemoLabCard?

    public init(badgeEnabled: Bool = false, style: Style = .lab, card: DemoLabCard? = nil) {
        self.badgeEnabled = badgeEnabled
        self.style = style
        self.card = card
    }

    /// "🧪 Lab · DEMO": the text of the profile pill.
    public var badgeText: String {
        return "\(self.style.symbol) \(self.style.title) · \(DemoBranding.mark)"
    }
}

/// Visual Lab's DEMO card: a local card with its own demo Gram balance, stickers made from the user's demo NFT and a
/// backdrop from a gift collection. It is never Telegram's wallet and always says DEMO.
public struct DemoLabCard: Codable, Hashable {
    public struct Sticker: Codable, Hashable, Identifiable {
        public var id: UUID
        /// The demo gift (DemoNativeGift.id) whose artwork the sticker shows.
        public var giftId: UUID
        /// Position on the card, 0...1 from the top left.
        public var x: Double
        public var y: Double
        public var scale: Double

        public init(id: UUID = UUID(), giftId: UUID, x: Double, y: Double, scale: Double = 1.0) {
            self.id = id
            self.giftId = giftId
            self.x = x
            self.y = y
            self.scale = scale
        }
    }

    /// Demo Gram on the card (same units as DemoAssetsStore's Gram balance).
    public var balance: Int64
    public var backdropCollectionId: Int64?
    public var backdropName: String?
    public var stickers: [Sticker]

    public static let maxStickers = 6

    public init(balance: Int64 = 0, backdropCollectionId: Int64? = nil, backdropName: String? = nil, stickers: [Sticker] = []) {
        self.balance = balance
        self.backdropCollectionId = backdropCollectionId
        self.backdropName = backdropName
        self.stickers = stickers
    }
}

private struct DemoNativeGiftsFile: Codable {
    var gifts: [DemoNativeGift]
    var soldOfferIds: [String]
    var appearance: DemoLabAppearance
}

public struct DemoNativeGiftsObserverToken: Hashable {
    let id: Int
}

/// Demo gifts shown in Telegram's native gift lists. Its own file next to the demo state
/// (`Application Support/DemoAssets/account-<id>/native-gifts.json`), never Telegram's database or servers.
/// Thread safe: Telegram builds its lists on background queues.
public final class DemoNativeGiftsStore {
    /// Text that marks a demo item wherever Telegram's own views show it.
    public static let ribbonText = DemoBranding.mark

    private let lock = NSLock()
    private let fileURL: URL?
    private var gifts: [DemoNativeGift]
    private var soldOfferIdsValue: Set<String> = []
    private var appearanceValue = DemoLabAppearance()
    private var anyObservers: [Int: () -> Void] = [:]
    private var observers: [Int: (holderPeerId: Int64?, callback: ([DemoNativeGift]) -> Void)] = [:]
    private var nextObserverId = 0

    public init(fileURL: URL?) {
        self.fileURL = fileURL
        self.gifts = []
        if let fileURL, let data = try? Data(contentsOf: fileURL) {
            if let decoded = try? JSONDecoder().decode(DemoNativeGiftsFile.self, from: data) {
                self.gifts = decoded.gifts
                self.soldOfferIdsValue = Set(decoded.soldOfferIds)
                self.appearanceValue = decoded.appearance
            } else if let legacy = try? JSONDecoder().decode([DemoNativeGift].self, from: data) {
                self.gifts = legacy
            }
        }
    }

    private static let sharedLock = NSLock()
    private static var sharedStores: [String: DemoNativeGiftsStore] = [:]

    public static func shared(accountKey: String, rootDirectory: URL = DemoAssetsFilePersistence.defaultRootDirectory()) -> DemoNativeGiftsStore {
        sharedLock.lock()
        defer { sharedLock.unlock() }
        if let store = sharedStores[accountKey] {
            return store
        }
        let persistence = DemoAssetsFilePersistence(rootDirectory: rootDirectory, accountKey: accountKey)
        let store = DemoNativeGiftsStore(fileURL: persistence.directory.appendingPathComponent("native-gifts.json"))
        sharedStores[accountKey] = store
        return store
    }

    public var all: [DemoNativeGift] {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.gifts
    }

    /// Newest first.
    public func gifts(holderPeerId: Int64) -> [DemoNativeGift] {
        self.lock.lock()
        defer { self.lock.unlock() }
        return Self.filtered(self.gifts, holderPeerId: holderPeerId)
    }

    public func hasGifts(holderPeerId: Int64) -> Bool {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.gifts.contains(where: { $0.holderPeerId == holderPeerId })
    }

    public func gift(id: UUID) -> DemoNativeGift? {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.gifts.first(where: { $0.id == id })
    }

    /// The next collectible number for a catalog gift (local count, starting from 1).
    public func nextNumber(catalogGiftId: Int64) -> Int32 {
        self.lock.lock()
        defer { self.lock.unlock() }
        let used = self.gifts.filter { $0.catalogGiftId == catalogGiftId && $0.isUnique }.map { $0.number }
        return (used.max() ?? 0) + 1
    }

    // MARK: Local marketplace and appearance

    /// Marketplace offers bought on this device; they are hidden from the local market until it is restored.
    public var soldOfferIds: Set<String> {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.soldOfferIdsValue
    }

    public func markOfferSold(_ offerId: String) {
        self.updateAll { _, sold, _ in
            sold.insert(offerId)
        }
    }

    public func restoreMarketplace() {
        self.updateAll { _, sold, _ in
            sold.removeAll()
        }
    }

    public var appearance: DemoLabAppearance {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.appearanceValue
    }

    public func setAppearance(_ appearance: DemoLabAppearance) {
        self.updateAll { _, _, current in
            current = appearance
        }
    }

    /// A local, free "upgrade": a demo gift becomes a demo collectible with the given look and number (the next free
    /// number when nil).
    @discardableResult
    public func upgrade(id: UUID, seed: UInt64, modelName: String? = nil, patternName: String? = nil, backdropName: String? = nil, number: Int32? = nil) -> DemoNativeGift? {
        var result: DemoNativeGift?
        self.update { gifts in
            guard let index = gifts.firstIndex(where: { $0.id == id }), !gifts[index].isUnique else {
                return
            }
            let catalogGiftId = gifts[index].catalogGiftId
            let used = gifts.filter { $0.catalogGiftId == catalogGiftId && $0.isUnique }.map { $0.number }
            gifts[index].isUnique = true
            gifts[index].number = number ?? ((used.max() ?? 0) + 1)
            gifts[index].attributeSeed = seed
            gifts[index].modelName = modelName
            gifts[index].patternName = patternName
            gifts[index].backdropName = backdropName
            result = gifts[index]
        }
        return result
    }

    /// Lists (price) or unlists (nil) a demo collectible on this device's local market.
    public func setSalePrice(id: UUID, price: Int64?) {
        self.update { gifts in
            if let index = gifts.firstIndex(where: { $0.id == id }) {
                gifts[index].salePrice = price
            }
        }
    }

    public func setVisualValue(id: UUID, value: Int64?) {
        self.update { gifts in
            if let index = gifts.firstIndex(where: { $0.id == id }) {
                gifts[index].visualValue = value
            }
        }
    }

    /// Removes the user's own demo gifts (`unique` picks collectibles or plain gifts).
    public func removeAll(holderPeerId: Int64, unique: Bool) {
        self.update { gifts in
            gifts.removeAll(where: { $0.holderPeerId == holderPeerId && $0.isUnique == unique })
        }
    }

    /// Erases gifts, market state and appearance.
    public func eraseAll() {
        self.updateAll { gifts, sold, appearance in
            gifts.removeAll()
            sold.removeAll()
            appearance = DemoLabAppearance()
        }
    }

    /// Called after any change (gifts, market or appearance), on the queue that made it.
    public func observeAny(_ callback: @escaping () -> Void) -> DemoNativeGiftsObserverToken {
        self.lock.lock()
        let id = self.nextObserverId
        self.nextObserverId += 1
        self.anyObservers[id] = callback
        self.lock.unlock()
        return DemoNativeGiftsObserverToken(id: id)
    }

    public func add(_ gift: DemoNativeGift) {
        self.update { gifts in
            gifts.append(gift)
        }
    }

    public func remove(id: UUID) {
        self.update { gifts in
            gifts.removeAll(where: { $0.id == id })
        }
    }

    public func removeAll(holderPeerId: Int64) {
        self.update { gifts in
            gifts.removeAll(where: { $0.holderPeerId == holderPeerId })
        }
    }

    public func removeAll() {
        self.update { gifts in
            gifts.removeAll()
        }
    }

    /// Calls `callback` now and after every change, on the queue that made the change.
    /// `holderPeerId` nil observes all gifts.
    public func observe(holderPeerId: Int64?, _ callback: @escaping ([DemoNativeGift]) -> Void) -> DemoNativeGiftsObserverToken {
        self.lock.lock()
        let id = self.nextObserverId
        self.nextObserverId += 1
        self.observers[id] = (holderPeerId, callback)
        let current = Self.filtered(self.gifts, holderPeerId: holderPeerId)
        self.lock.unlock()
        callback(current)
        return DemoNativeGiftsObserverToken(id: id)
    }

    public func removeObserver(_ token: DemoNativeGiftsObserverToken) {
        self.lock.lock()
        self.observers.removeValue(forKey: token.id)
        self.anyObservers.removeValue(forKey: token.id)
        self.lock.unlock()
    }

    private static func filtered(_ gifts: [DemoNativeGift], holderPeerId: Int64?) -> [DemoNativeGift] {
        let result: [DemoNativeGift]
        if let holderPeerId {
            result = gifts.filter { $0.holderPeerId == holderPeerId }
        } else {
            result = gifts
        }
        return result.sorted(by: { $0.date > $1.date })
    }

    private func update(_ f: (inout [DemoNativeGift]) -> Void) {
        self.updateAll { gifts, _, _ in
            f(&gifts)
        }
    }

    private func updateAll(_ f: (inout [DemoNativeGift], inout Set<String>, inout DemoLabAppearance) -> Void) {
        self.lock.lock()
        f(&self.gifts, &self.soldOfferIdsValue, &self.appearanceValue)
        let snapshot = self.gifts
        let file = DemoNativeGiftsFile(gifts: snapshot, soldOfferIds: self.soldOfferIdsValue.sorted(), appearance: self.appearanceValue)
        if let fileURL = self.fileURL, let data = try? JSONEncoder().encode(file) {
            try? FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: nil)
            try? data.write(to: fileURL, options: [.atomic])
        }
        let observers = Array(self.observers.values)
        let anyObservers = Array(self.anyObservers.values)
        self.lock.unlock()
        for observer in observers {
            observer.callback(Self.filtered(snapshot, holderPeerId: observer.holderPeerId))
        }
        for observer in anyObservers {
            observer()
        }
    }
}
