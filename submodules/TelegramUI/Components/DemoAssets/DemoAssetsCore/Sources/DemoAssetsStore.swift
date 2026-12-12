import Foundation

public enum DemoAssetsError: Error, Equatable {
    case demoModeDisabled
    case invalidAmount
    case insufficientBalance(DemoCurrency)
    case invalidUsername
    case notFound
    case emptyName
    case cannotBuyOwnListing
    case notOwnListing
}

extension DemoAssetsError: CustomStringConvertible {
    public var description: String {
        switch self {
        case .demoModeDisabled:
            return "Turn on Demo Mode to change demo assets."
        case .invalidAmount:
            return "Enter an amount greater than zero."
        case let .insufficientBalance(currency):
            return "Not enough demo \(currency.displayName). Add some in the control panel."
        case .invalidUsername:
            return "Usernames are 5–32 characters: letters, digits and underscores."
        case .notFound:
            return "This demo item no longer exists."
        case .emptyName:
            return "Enter a name."
        case .cannotBuyOwnListing:
            return "This is your own listing. Use “Simulate purchase” in the control panel."
        case .notOwnListing:
            return "Only your own listings can be changed."
        }
    }
}

public struct DemoObserverToken: Hashable {
    let id: Int
}

/// The single source of truth for one account's demo assets. Main thread only.
///
/// Every mutation except toggling Demo Mode requires Demo Mode to be on, writes the whole state to its own file, and
/// notifies observers. Nothing here talks to the network or to Telegram's account state.
public final class DemoAssetsStore {
    public private(set) var state: DemoAssetsState
    public let persistence: DemoAssetsPersistence
    private let now: () -> Date
    private var generator: DemoRandom
    private var observers: [Int: (DemoAssetsState) -> Void] = [:]
    private var nextObserverId = 0
    public private(set) var lastSaveError: Error?

    public init(persistence: DemoAssetsPersistence, now: @escaping () -> Date = { Date() }, seed: UInt64 = UInt64(UInt32.random(in: 1 ... UInt32.max))) {
        self.persistence = persistence
        self.now = now
        self.generator = DemoRandom(seed: seed)
        self.state = persistence.load() ?? DemoAssetsState()
    }

    // MARK: Shared instances

    private static var sharedStores: [String: DemoAssetsStore] = [:]

    /// One store per account, so the Settings row, the profile row and the demo screens show the same values.
    public static func shared(accountKey: String, rootDirectory: URL = DemoAssetsFilePersistence.defaultRootDirectory()) -> DemoAssetsStore {
        if let store = sharedStores[accountKey] {
            return store
        }
        let store = DemoAssetsStore(persistence: DemoAssetsFilePersistence(rootDirectory: rootDirectory, accountKey: accountKey))
        sharedStores[accountKey] = store
        return store
    }

    // MARK: Observation

    @discardableResult
    public func addObserver(_ observer: @escaping (DemoAssetsState) -> Void) -> DemoObserverToken {
        let id = self.nextObserverId
        self.nextObserverId += 1
        self.observers[id] = observer
        return DemoObserverToken(id: id)
    }

    public func removeObserver(_ token: DemoObserverToken) {
        self.observers.removeValue(forKey: token.id)
    }

    private func commit(_ update: (inout DemoAssetsState) throws -> Void) throws {
        var updated = self.state
        try update(&updated)
        self.state = updated
        do {
            try self.persistence.save(updated)
            self.lastSaveError = nil
        } catch {
            self.lastSaveError = error
        }
        for observer in self.observers.values {
            observer(updated)
        }
    }

    private func requireDemoMode() throws {
        if !self.state.demoModeEnabled {
            throw DemoAssetsError.demoModeDisabled
        }
    }

    // MARK: Demo Mode

    public func setDemoModeEnabled(_ enabled: Bool) {
        try? self.commit { state in
            state.demoModeEnabled = enabled
        }
        if enabled && !self.state.hasSeededMarket {
            self.seedMarket()
        }
    }

    /// Deletes every demo asset and operation for this account. Real Telegram data is not touched.
    public func eraseAllDemoData() {
        let keepMode = self.state.demoModeEnabled
        self.persistence.removeAll()
        try? self.commit { state in
            state = DemoAssetsState()
            state.demoModeEnabled = keepMode
        }
        if keepMode {
            self.seedMarket()
        }
    }

    // MARK: Usernames

    /// Normalizes "@Name_1" / "name_1" to "name_1". Only checks the format: the demo never looks the user up.
    public static func normalizeUsername(_ text: String) -> String? {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("@") {
            value.removeFirst()
        }
        if value.hasPrefix("https://t.me/") {
            value.removeFirst("https://t.me/".count)
        }
        guard value.count >= 5, value.count <= 32 else {
            return nil
        }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_")
        guard value.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            return nil
        }
        guard let first = value.unicodeScalars.first, CharacterSet.letters.contains(first) else {
            return nil
        }
        if value.hasSuffix("_") || value.contains("__") {
            return nil
        }
        return value
    }

    // MARK: Balances

    @discardableResult
    private func appendTransaction(_ state: inout DemoAssetsState, kind: DemoTransactionKind, currency: DemoCurrency, delta: Int64, title: String, counterparty: String? = nil, note: String = "") -> DemoTransaction {
        let newBalance = state.balance(currency) + delta
        state.balances[currency] = newBalance
        let transaction = DemoTransaction(date: self.now(), kind: kind, currency: currency, amount: delta, balanceAfter: newBalance, title: title, counterpartyLabel: counterparty, note: note)
        state.transactions.insert(transaction, at: 0)
        return transaction
    }

    private func validateAmount(_ amount: Int64, _ currency: DemoCurrency) throws {
        if amount <= 0 || amount > DemoAmount.maxWholeUnits * currency.unitsPerWhole {
            throw DemoAssetsError.invalidAmount
        }
    }

    /// Adds demo coins or Stars (control panel, test faucet).
    @discardableResult
    public func credit(_ currency: DemoCurrency, amount: Int64, note: String = "") throws -> DemoTransaction {
        try self.requireDemoMode()
        try self.validateAmount(amount, currency)
        if self.state.balance(currency) > Int64.max / 4 - amount {
            throw DemoAssetsError.invalidAmount
        }
        var result: DemoTransaction?
        try self.commit { state in
            result = self.appendTransaction(&state, kind: .demoCredit, currency: currency, delta: amount, title: "Demo \(currency.displayName) added", note: note)
        }
        return result!
    }

    /// Takes demo coins or Stars off the local balance (Visual Lab "Remove" or a local market purchase).
    @discardableResult
    public func debit(_ currency: DemoCurrency, amount: Int64, title: String, kind: DemoTransactionKind = .balanceAdjustment, note: String = "") throws -> DemoTransaction {
        try self.requireDemoMode()
        try self.validateAmount(amount, currency)
        if self.state.balance(currency) < amount {
            throw DemoAssetsError.insufficientBalance(currency)
        }
        var result: DemoTransaction?
        try self.commit { state in
            result = self.appendTransaction(&state, kind: kind, currency: currency, delta: -amount, title: title, note: note)
        }
        return result!
    }

    /// Sets the balance to an exact value, recording the difference.
    public func setBalance(_ currency: DemoCurrency, to value: Int64) throws {
        try self.requireDemoMode()
        if value < 0 || value > DemoAmount.maxWholeUnits * currency.unitsPerWhole {
            throw DemoAssetsError.invalidAmount
        }
        let delta = value - self.state.balance(currency)
        if delta == 0 {
            return
        }
        try self.commit { state in
            self.appendTransaction(&state, kind: .balanceAdjustment, currency: currency, delta: delta, title: "Demo balance set")
        }
    }

    public func resetBalance(_ currency: DemoCurrency) throws {
        try self.requireDemoMode()
        let current = self.state.balance(currency)
        try self.commit { state in
            self.appendTransaction(&state, kind: .balanceReset, currency: currency, delta: -current, title: "Demo balance reset")
        }
    }

    /// A simulated "send to @username": the amount leaves the local demo balance, nothing is sent anywhere.
    @discardableResult
    public func simulateSend(_ currency: DemoCurrency, amount: Int64, toUsername username: String) throws -> DemoTransaction {
        try self.requireDemoMode()
        try self.validateAmount(amount, currency)
        guard let normalized = DemoAssetsStore.normalizeUsername(username) else {
            throw DemoAssetsError.invalidUsername
        }
        if self.state.balance(currency) < amount {
            throw DemoAssetsError.insufficientBalance(currency)
        }
        var result: DemoTransaction?
        try self.commit { state in
            state.lastRecipient = normalized
            result = self.appendTransaction(&state, kind: .simulatedSend, currency: currency, delta: -amount, title: "Simulated send (local only)", counterparty: "@\(normalized)", note: DemoBranding.localOnlyNotice)
        }
        return result!
    }

    /// The TON price of a simulated Stars package, at the user's demo rate.
    public func tonCost(forStars stars: Int64) -> Int64 {
        return stars * self.state.rates.tonNanoPerStar
    }

    /// A simulated Stars purchase paid with demo TON. No App Store or Fragment payment is involved.
    public func simulateStarsPurchase(stars: Int64) throws {
        try self.requireDemoMode()
        try self.validateAmount(stars, .stars)
        let cost = self.tonCost(forStars: stars)
        if self.state.balance(.ton) < cost {
            throw DemoAssetsError.insufficientBalance(.ton)
        }
        try self.commit { state in
            self.appendTransaction(&state, kind: .simulatedStarsPurchase, currency: .ton, delta: -cost, title: "Simulated Stars purchase")
            self.appendTransaction(&state, kind: .simulatedStarsPurchase, currency: .stars, delta: stars, title: "Simulated Stars purchase", note: "Paid with demo TON. No real payment.")
        }
    }

    public func setRates(_ rates: DemoRates) throws {
        try self.requireDemoMode()
        let limit: Int64 = 100_000_000
        if rates.gramUsdCents < 0 || rates.tonUsdCents < 0 || rates.tonNanoPerStar <= 0 || rates.gramUsdCents > limit || rates.tonUsdCents > limit || rates.tonNanoPerStar > 1_000_000_000_000 {
            throw DemoAssetsError.invalidAmount
        }
        try self.commit { state in
            state.rates = rates
        }
    }

    // MARK: NFTs

    private func makeNFT(from draft: DemoNFTDraft, state: inout DemoAssetsState, kind: DemoAcquisition, detail: String) -> DemoNFT {
        let serial = state.nextSerialNumber
        state.nextSerialNumber += 1
        let date = self.now()
        return DemoNFT(
            name: draft.name,
            collection: draft.collection,
            serialNumber: serial,
            model: draft.model,
            backdrop: draft.backdrop,
            symbol: draft.symbol,
            rarity: draft.rarity,
            createdAt: date,
            imageFileName: draft.imageFileName,
            estimatedValue: max(0, draft.estimatedValue),
            history: [DemoHistoryEntry(date: date, kind: kind, detail: detail)]
        )
    }

    @discardableResult
    public func addNFT(_ draft: DemoNFTDraft, createdByUser: Bool = true) throws -> DemoNFT {
        try self.requireDemoMode()
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            throw DemoAssetsError.emptyName
        }
        var draft = draft
        draft.name = name
        if draft.collection.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            draft.collection = "My Test Collection"
        }
        var result: DemoNFT?
        try self.commit { state in
            let nft = self.makeNFT(from: draft, state: &state, kind: createdByUser ? .created : .added, detail: createdByUser ? "Created as a test NFT" : "Added from the control panel")
            state.nfts.insert(nft, at: 0)
            result = nft
        }
        return result!
    }

    /// Adds a random NFT from the demo catalog.
    @discardableResult
    public func addRandomNFT(collectionName: String? = nil) throws -> DemoNFT {
        let draft = DemoCatalog.randomDraft(using: &self.generator, collectionName: collectionName)
        return try self.addNFT(draft, createdByUser: false)
    }

    public func updateNFT(id: UUID, _ update: (inout DemoNFT) -> Void) throws {
        try self.requireDemoMode()
        guard let index = self.state.nfts.firstIndex(where: { $0.id == id }) else {
            throw DemoAssetsError.notFound
        }
        try self.commit { state in
            var nft = state.nfts[index]
            let before = nft
            update(&nft)
            nft.id = before.id
            nft.serialNumber = before.serialNumber
            nft.name = nft.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if nft.name.isEmpty {
                nft.name = before.name
            }
            if nft.name != before.name {
                nft.history.insert(DemoHistoryEntry(date: self.now(), kind: .renamed, detail: "Renamed from “\(before.name)”"), at: 0)
            } else if nft.rarity != before.rarity || nft.collection != before.collection || nft.model != before.model || nft.backdrop != before.backdrop || nft.symbol != before.symbol {
                nft.history.insert(DemoHistoryEntry(date: self.now(), kind: .edited, detail: "Attributes edited"), at: 0)
            }
            state.nfts[index] = nft
        }
    }

    public func toggleFavorite(nftId: UUID) throws {
        try self.updateNFT(id: nftId) { nft in
            nft.isFavorite.toggle()
        }
    }

    public func removeNFT(id: UUID) throws {
        try self.requireDemoMode()
        guard let nft = self.state.nfts.first(where: { $0.id == id }) else {
            throw DemoAssetsError.notFound
        }
        try self.commit { state in
            state.nfts.removeAll(where: { $0.id == id })
        }
        self.removeImageIfUnused(nft.imageFileName)
    }

    /// A simulated send of an NFT to @username: it leaves the local collection, nobody receives anything.
    @discardableResult
    public func simulateSendNFT(id: UUID, toUsername username: String) throws -> DemoNFT {
        try self.requireDemoMode()
        guard let normalized = DemoAssetsStore.normalizeUsername(username) else {
            throw DemoAssetsError.invalidUsername
        }
        guard let nft = self.state.nfts.first(where: { $0.id == id }) else {
            throw DemoAssetsError.notFound
        }
        try self.commit { state in
            state.nfts.removeAll(where: { $0.id == id })
            state.lastRecipient = normalized
            let transaction = DemoTransaction(date: self.now(), kind: .simulatedSend, currency: .ton, amount: 0, balanceAfter: state.balance(.ton), title: "Simulated NFT send: \(nft.title)", counterpartyLabel: "@\(normalized)", note: DemoBranding.localOnlyNotice)
            state.transactions.insert(transaction, at: 0)
        }
        return nft
    }

    public func saveImage(_ data: Data, fileExtension: String = "jpg") -> String? {
        guard let directory = self.persistence.imagesDirectory else {
            return nil
        }
        let name = UUID().uuidString + "." + fileExtension
        do {
            try data.write(to: directory.appendingPathComponent(name), options: [.atomic])
            return name
        } catch {
            return nil
        }
    }

    public func imageURL(for fileName: String?) -> URL? {
        guard let fileName, let directory = self.persistence.imagesDirectory else {
            return nil
        }
        return directory.appendingPathComponent(fileName)
    }

    private func removeImageIfUnused(_ fileName: String?) {
        guard let fileName, let url = self.imageURL(for: fileName) else {
            return
        }
        let used = self.state.nfts.contains(where: { $0.imageFileName == fileName }) || self.state.listings.contains(where: { $0.nft.imageFileName == fileName })
        if !used {
            try? FileManager.default.removeItem(at: url)
        }
    }

    // MARK: Gifts

    @discardableResult
    public func addGift(template: DemoGiftTemplate, sourceLabel: String = "Control panel", note: String = "") throws -> DemoGift {
        try self.requireDemoMode()
        var result: DemoGift?
        try self.commit { state in
            let date = self.now()
            let gift = DemoGift(templateId: template.id, title: template.title, symbol: template.symbol, rarity: template.rarity, isCollectible: template.isCollectible, starValue: template.starValue, receivedAt: date, sourceLabel: sourceLabel, note: note, backdrop: template.backdrop, history: [DemoHistoryEntry(date: date, kind: .receivedLocally, detail: "Received locally from \(sourceLabel)")])
            state.gifts.insert(gift, at: 0)
            result = gift
        }
        return result!
    }

    public func updateGift(id: UUID, _ update: (inout DemoGift) -> Void) throws {
        try self.requireDemoMode()
        guard let index = self.state.gifts.firstIndex(where: { $0.id == id }) else {
            throw DemoAssetsError.notFound
        }
        try self.commit { state in
            var gift = state.gifts[index]
            let before = gift
            update(&gift)
            gift.id = before.id
            if gift.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                gift.title = before.title
            }
            gift.starValue = max(0, gift.starValue)
            if gift != before {
                gift.history.insert(DemoHistoryEntry(date: self.now(), kind: .edited, detail: "Edited"), at: 0)
            }
            state.gifts[index] = gift
        }
    }

    public func openGift(id: UUID) throws {
        try self.updateGift(id: id) { gift in
            gift.isOpened = true
        }
    }

    public func removeGift(id: UUID) throws {
        try self.requireDemoMode()
        guard self.state.gifts.contains(where: { $0.id == id }) else {
            throw DemoAssetsError.notFound
        }
        try self.commit { state in
            state.gifts.removeAll(where: { $0.id == id })
        }
    }

    /// A simulated gift send: it leaves the local collection, nobody receives anything.
    public func simulateSendGift(id: UUID, toUsername username: String) throws {
        try self.requireDemoMode()
        guard let normalized = DemoAssetsStore.normalizeUsername(username) else {
            throw DemoAssetsError.invalidUsername
        }
        guard let gift = self.state.gifts.first(where: { $0.id == id }) else {
            throw DemoAssetsError.notFound
        }
        try self.commit { state in
            state.gifts.removeAll(where: { $0.id == id })
            state.lastRecipient = normalized
            let transaction = DemoTransaction(date: self.now(), kind: .simulatedSend, currency: .stars, amount: 0, balanceAfter: state.balance(.stars), title: "Simulated gift send: \(gift.title)", counterpartyLabel: "@\(normalized)", note: DemoBranding.localOnlyNotice)
            state.transactions.insert(transaction, at: 0)
        }
    }

    /// Buys a catalog gift with demo Stars and either keeps it or simulates sending it.
    public func simulateBuyGift(template: DemoGiftTemplate, sendToUsername username: String?) throws {
        try self.requireDemoMode()
        var normalized: String?
        if let username, !username.trimmingCharacters(in: .whitespaces).isEmpty {
            guard let value = DemoAssetsStore.normalizeUsername(username) else {
                throw DemoAssetsError.invalidUsername
            }
            normalized = value
        }
        if self.state.balance(.stars) < template.starValue {
            throw DemoAssetsError.insufficientBalance(.stars)
        }
        try self.commit { state in
            if let normalized {
                state.lastRecipient = normalized
                self.appendTransaction(&state, kind: .simulatedSend, currency: .stars, delta: -template.starValue, title: "Simulated gift send: \(template.title)", counterparty: "@\(normalized)", note: DemoBranding.localOnlyNotice)
            } else {
                let date = self.now()
                self.appendTransaction(&state, kind: .simulatedMarketPurchase, currency: .stars, delta: -template.starValue, title: "Demo gift: \(template.title)")
                let gift = DemoGift(templateId: template.id, title: template.title, symbol: template.symbol, rarity: template.rarity, isCollectible: template.isCollectible, starValue: template.starValue, receivedAt: date, sourceLabel: "Demo catalog", backdrop: template.backdrop, history: [DemoHistoryEntry(date: date, kind: .purchased, detail: "Bought with demo Stars")])
                state.gifts.insert(gift, at: 0)
            }
        }
    }

    /// Converts a gift back into its demo Stars value.
    public func convertGiftToStars(id: UUID) throws {
        try self.requireDemoMode()
        guard let gift = self.state.gifts.first(where: { $0.id == id }) else {
            throw DemoAssetsError.notFound
        }
        try self.commit { state in
            state.gifts.removeAll(where: { $0.id == id })
            self.appendTransaction(&state, kind: .giftConverted, currency: .stars, delta: gift.starValue, title: "Demo gift converted: \(gift.title)")
        }
    }

    // MARK: Marketplace

    /// Fills the local market with fictional sellers and listings the first time Demo Mode is turned on.
    public func seedMarket(listingCount: Int = 18) {
        try? self.commit { state in
            let now = self.now()
            var sellers: [DemoSeller] = []
            for _ in 0 ..< 6 {
                sellers.append(DemoCatalog.randomSeller(using: &self.generator, now: now))
            }
            state.sellers = sellers
            state.listings.removeAll(where: { !$0.isOwn })
            for index in 0 ..< listingCount {
                let draft = DemoCatalog.randomDraft(using: &self.generator)
                let nft = self.makeNFT(from: draft, state: &state, kind: .listed, detail: "Listed on the demo market")
                let markup = Int64.random(in: 90 ... 130, using: &self.generator)
                let price = max(100_000_000, draft.estimatedValue / 100 * markup)
                let seller = sellers[index % sellers.count]
                let listedAt = now.addingTimeInterval(-Double(Int.random(in: 60 ... 86400 * 7, using: &self.generator)))
                state.listings.append(DemoListing(nft: nft, price: price, sellerId: seller.id, isOwn: false, listedAt: listedAt))
            }
            state.hasSeededMarket = true
        }
    }

    /// Lists one of the user's demo NFTs on the local market. The NFT leaves the collection while listed.
    @discardableResult
    public func createListing(nftId: UUID, price: Int64) throws -> DemoListing {
        try self.requireDemoMode()
        try self.validateAmount(price, .ton)
        guard let nft = self.state.nfts.first(where: { $0.id == nftId }) else {
            throw DemoAssetsError.notFound
        }
        var result: DemoListing?
        try self.commit { state in
            var listed = nft
            listed.history.insert(DemoHistoryEntry(date: self.now(), kind: .listed, detail: "Listed for \(DemoAmount.format(price, currency: .ton, maxFractionDigits: 4)) demo TON"), at: 0)
            state.nfts.removeAll(where: { $0.id == nftId })
            let listing = DemoListing(nft: listed, price: price, sellerId: nil, isOwn: true, listedAt: self.now())
            state.listings.insert(listing, at: 0)
            result = listing
        }
        return result!
    }

    /// Creates a test listing from a fresh catalog NFT, owned by a fictional seller (control panel).
    @discardableResult
    public func createTestListing(draft: DemoNFTDraft, price: Int64) throws -> DemoListing {
        try self.requireDemoMode()
        try self.validateAmount(price, .ton)
        var result: DemoListing?
        try self.commit { state in
            if state.sellers.isEmpty {
                let now = self.now()
                for _ in 0 ..< 6 {
                    state.sellers.append(DemoCatalog.randomSeller(using: &self.generator, now: now))
                }
            }
            let nft = self.makeNFT(from: draft, state: &state, kind: .listed, detail: "Test listing from the control panel")
            let seller = state.sellers.randomElement(using: &self.generator)
            let listing = DemoListing(nft: nft, price: price, sellerId: seller?.id, isOwn: false, listedAt: self.now())
            state.listings.insert(listing, at: 0)
            result = listing
        }
        return result!
    }

    public func updateListingPrice(id: UUID, price: Int64) throws {
        try self.requireDemoMode()
        try self.validateAmount(price, .ton)
        guard let index = self.state.listings.firstIndex(where: { $0.id == id }) else {
            throw DemoAssetsError.notFound
        }
        try self.commit { state in
            state.listings[index].price = price
        }
    }

    /// Removes a listing. The user's own NFT goes back to the collection.
    public func removeListing(id: UUID) throws {
        try self.requireDemoMode()
        guard let listing = self.state.listings.first(where: { $0.id == id }) else {
            throw DemoAssetsError.notFound
        }
        try self.commit { state in
            state.listings.removeAll(where: { $0.id == id })
            if listing.isOwn {
                var nft = listing.nft
                nft.history.insert(DemoHistoryEntry(date: self.now(), kind: .delisted, detail: "Removed from the demo market"), at: 0)
                state.nfts.insert(nft, at: 0)
            }
        }
    }

    public enum PurchaseOutcome: Equatable {
        case addedToCollection(DemoNFT)
        case sentLocally(DemoNFT, username: String)
    }

    /// A simulated purchase paid with demo TON. Without a recipient the NFT joins the local collection; with one,
    /// the send is recorded locally and nobody receives anything.
    @discardableResult
    public func simulatePurchase(listingId: UUID, recipientUsername: String?) throws -> PurchaseOutcome {
        try self.requireDemoMode()
        guard let listing = self.state.listings.first(where: { $0.id == listingId }) else {
            throw DemoAssetsError.notFound
        }
        if listing.isOwn {
            throw DemoAssetsError.cannotBuyOwnListing
        }
        var normalized: String?
        if let recipientUsername, !recipientUsername.trimmingCharacters(in: .whitespaces).isEmpty {
            guard let value = DemoAssetsStore.normalizeUsername(recipientUsername) else {
                throw DemoAssetsError.invalidUsername
            }
            normalized = value
        }
        if self.state.balance(.ton) < listing.price {
            throw DemoAssetsError.insufficientBalance(.ton)
        }
        let sellerName = self.state.seller(id: listing.sellerId)?.displayName ?? "Demo seller"
        var outcome: PurchaseOutcome?
        try self.commit { state in
            state.listings.removeAll(where: { $0.id == listingId })
            let date = self.now()
            var nft = listing.nft
            nft.history.insert(DemoHistoryEntry(date: date, kind: .purchased, detail: "Bought from \(sellerName) for \(DemoAmount.format(listing.price, currency: .ton, maxFractionDigits: 4)) demo TON"), at: 0)
            nft.estimatedValue = max(nft.estimatedValue, listing.price)
            if let normalized {
                state.lastRecipient = normalized
                nft.history.insert(DemoHistoryEntry(date: date, kind: .sentLocally, detail: "Simulated send to @\(normalized) (local only)"), at: 0)
                self.appendTransaction(&state, kind: .simulatedMarketPurchase, currency: .ton, delta: -listing.price, title: "Demo market: \(nft.title)", counterparty: "@\(normalized)", note: DemoBranding.localOnlyNotice)
                state.deals.insert(DemoDeal(date: date, kind: .boughtAndSentLocally, nftTitle: nft.title, collection: nft.collection, price: listing.price, counterpartyLabel: "\(sellerName) → @\(normalized)"), at: 0)
                outcome = .sentLocally(nft, username: normalized)
            } else {
                state.nfts.insert(nft, at: 0)
                self.appendTransaction(&state, kind: .simulatedMarketPurchase, currency: .ton, delta: -listing.price, title: "Demo market: \(nft.title)", counterparty: sellerName)
                state.deals.insert(DemoDeal(date: date, kind: .boughtForSelf, nftTitle: nft.title, collection: nft.collection, price: listing.price, counterpartyLabel: sellerName), at: 0)
                outcome = .addedToCollection(nft)
            }
        }
        return outcome!
    }

    /// Control panel: a fictional buyer purchases one of the user's own listings; demo TON is credited.
    public func simulateSaleOfOwnListing(id: UUID) throws {
        try self.requireDemoMode()
        guard let listing = self.state.listings.first(where: { $0.id == id }) else {
            throw DemoAssetsError.notFound
        }
        if !listing.isOwn {
            throw DemoAssetsError.notOwnListing
        }
        let buyer = DemoCatalog.randomSeller(using: &self.generator, now: self.now())
        try self.commit { state in
            state.listings.removeAll(where: { $0.id == id })
            self.appendTransaction(&state, kind: .simulatedMarketSale, currency: .ton, delta: listing.price, title: "Demo market sale: \(listing.nft.title)", counterparty: buyer.displayName)
            state.deals.insert(DemoDeal(date: self.now(), kind: .soldToSimulatedBuyer, nftTitle: listing.nft.title, collection: listing.nft.collection, price: listing.price, counterpartyLabel: buyer.displayName), at: 0)
        }
    }
}
