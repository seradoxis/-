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

    public init(id: UUID = UUID(), catalogGiftId: Int64, holderPeerId: Int64, fromPeerId: Int64?, date: Date = Date(), isUnique: Bool, number: Int32, attributeSeed: UInt64) {
        self.id = id
        self.catalogGiftId = catalogGiftId
        self.holderPeerId = holderPeerId
        self.fromPeerId = fromPeerId
        self.date = date
        self.isUnique = isUnique
        self.number = number
        self.attributeSeed = attributeSeed
    }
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
    private var observers: [Int: (holderPeerId: Int64?, callback: ([DemoNativeGift]) -> Void)] = [:]
    private var nextObserverId = 0

    public init(fileURL: URL?) {
        self.fileURL = fileURL
        if let fileURL, let data = try? Data(contentsOf: fileURL), let decoded = try? JSONDecoder().decode([DemoNativeGift].self, from: data) {
            self.gifts = decoded
        } else {
            self.gifts = []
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
        self.lock.lock()
        f(&self.gifts)
        let snapshot = self.gifts
        if let fileURL = self.fileURL, let data = try? JSONEncoder().encode(snapshot) {
            try? FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: nil)
            try? data.write(to: fileURL, options: [.atomic])
        }
        let observers = Array(self.observers.values)
        self.lock.unlock()
        for observer in observers {
            observer.callback(Self.filtered(snapshot, holderPeerId: observer.holderPeerId))
        }
    }
}
