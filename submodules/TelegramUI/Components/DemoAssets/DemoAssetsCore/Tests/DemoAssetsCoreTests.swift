import XCTest
@testable import DemoAssetsCore

final class DemoAssetsCoreTests: XCTestCase {
    private var clock = Date(timeIntervalSince1970: 1_800_000_000)

    private func makeStore(_ persistence: DemoAssetsPersistence = DemoAssetsMemoryPersistence(), demoMode: Bool = true) -> DemoAssetsStore {
        let store = DemoAssetsStore(persistence: persistence, now: { [unowned self] in
            self.clock = self.clock.addingTimeInterval(1)
            return self.clock
        }, seed: 42)
        if demoMode {
            store.setDemoModeEnabled(true)
        }
        return store
    }

    private let ton = DemoCurrency.ton.unitsPerWhole

    // MARK: Amounts

    func testParseAmounts() {
        XCTAssertEqual(DemoAmount.parse("12", currency: .ton), 12 * ton)
        XCTAssertEqual(DemoAmount.parse("12,5", currency: .ton), 12 * ton + ton / 2)
        XCTAssertEqual(DemoAmount.parse("1 000.000000001", currency: .gram), 1000 * ton + 1)
        XCTAssertEqual(DemoAmount.parse(".5", currency: .ton), ton / 2)
        XCTAssertEqual(DemoAmount.parse("250", currency: .stars), 250)
        XCTAssertNil(DemoAmount.parse("2.5", currency: .stars))
        XCTAssertNil(DemoAmount.parse("-1", currency: .ton))
        XCTAssertNil(DemoAmount.parse("1.2.3", currency: .ton))
        XCTAssertNil(DemoAmount.parse("abc", currency: .ton))
        XCTAssertNil(DemoAmount.parse("", currency: .ton))
        XCTAssertNil(DemoAmount.parse("99999999999", currency: .ton))
        XCTAssertNil(DemoAmount.parse("0.0000000001", currency: .ton))
    }

    func testFormatAmounts() {
        XCTAssertEqual(DemoAmount.format(1_234_500_000_000, currency: .ton), "1 234.5")
        XCTAssertEqual(DemoAmount.format(-ton / 4, currency: .ton), "-0.25")
        XCTAssertEqual(DemoAmount.format(1_000_000, currency: .stars), "1 000 000")
        XCTAssertEqual(DemoAmount.format(1_123_456_789, currency: .ton, maxFractionDigits: 2), "1.12")
        XCTAssertEqual(DemoAmount.format(2 * ton, currency: .ton, minFractionDigits: 2), "2.00")
        XCTAssertEqual(DemoAmount.signedDisplay(5 * ton, currency: .ton), "+5 TON")
        XCTAssertEqual(DemoAmount.formatUsdCents(123_456), "$1,234.56")
        XCTAssertEqual(DemoAmount.formatUsdCents(5), "$0.05")
        XCTAssertEqual(DemoAmount.multiplyDivide(Int64.max / 2, 1000, 1), Int64.max)
    }

    // MARK: Demo Mode

    func testMutationsRequireDemoMode() {
        let store = self.makeStore(demoMode: false)
        XCTAssertThrowsError(try store.credit(.ton, amount: ton)) { error in
            XCTAssertEqual(error as? DemoAssetsError, .demoModeDisabled)
        }
        XCTAssertThrowsError(try store.addRandomNFT())
        XCTAssertEqual(store.state.balance(.ton), 0)
        store.setDemoModeEnabled(true)
        XCTAssertNoThrow(try store.credit(.ton, amount: ton))
        XCTAssertTrue(store.state.hasSeededMarket)
        XCTAssertFalse(store.state.listings.isEmpty)
        XCTAssertTrue(store.state.listings.allSatisfy { !$0.isOwn && $0.sellerId != nil })
    }

    // MARK: Balances

    func testCreditSetResetAndHistory() throws {
        let store = self.makeStore()
        try store.credit(.gram, amount: 100 * ton)
        try store.credit(.gram, amount: 50 * ton)
        XCTAssertEqual(store.state.balance(.gram), 150 * ton)
        try store.setBalance(.gram, to: 20 * ton)
        XCTAssertEqual(store.state.balance(.gram), 20 * ton)
        try store.resetBalance(.gram)
        XCTAssertEqual(store.state.balance(.gram), 0)

        let history = store.state.transactions(for: .gram)
        XCTAssertEqual(history.map { $0.kind }, [.balanceReset, .balanceAdjustment, .demoCredit, .demoCredit])
        XCTAssertEqual(history.first?.balanceAfter, 0)
        XCTAssertTrue(history.allSatisfy { $0.isDemo })

        XCTAssertThrowsError(try store.credit(.gram, amount: 0))
        XCTAssertThrowsError(try store.credit(.gram, amount: -5))
        XCTAssertThrowsError(try store.setBalance(.gram, to: -1))

        let series = DemoQueries.balanceSeries(store.state.transactions, currency: .gram)
        XCTAssertEqual(series.map { $0.value }, [0, 100 * ton, 150 * ton, 20 * ton, 0])
    }

    func testSimulatedSendIsLocalAndValidated() throws {
        let store = self.makeStore()
        try store.credit(.stars, amount: 500)
        XCTAssertThrowsError(try store.simulateSend(.stars, amount: 10, toUsername: "ab")) { error in
            XCTAssertEqual(error as? DemoAssetsError, .invalidUsername)
        }
        XCTAssertThrowsError(try store.simulateSend(.stars, amount: 1000, toUsername: "@durov_fan")) { error in
            XCTAssertEqual(error as? DemoAssetsError, .insufficientBalance(.stars))
        }
        let transaction = try store.simulateSend(.stars, amount: 200, toUsername: "@Some_User1")
        XCTAssertEqual(transaction.counterpartyLabel, "@Some_User1")
        XCTAssertEqual(transaction.kind, .simulatedSend)
        XCTAssertEqual(transaction.note, DemoBranding.localOnlyNotice)
        XCTAssertEqual(store.state.balance(.stars), 300)
        XCTAssertEqual(store.state.lastRecipient, "Some_User1")
    }

    func testUsernameNormalization() {
        XCTAssertEqual(DemoAssetsStore.normalizeUsername("@hello_world"), "hello_world")
        XCTAssertEqual(DemoAssetsStore.normalizeUsername(" https://t.me/hello5 "), "hello5")
        XCTAssertNil(DemoAssetsStore.normalizeUsername("1hello"))
        XCTAssertNil(DemoAssetsStore.normalizeUsername("hell"))
        XCTAssertNil(DemoAssetsStore.normalizeUsername("hello_"))
        XCTAssertNil(DemoAssetsStore.normalizeUsername("he__llo"))
        XCTAssertNil(DemoAssetsStore.normalizeUsername("hello world"))
    }

    func testStarsPurchaseSpendsDemoTon() throws {
        let store = self.makeStore()
        XCTAssertThrowsError(try store.simulateStarsPurchase(stars: 100))
        try store.credit(.ton, amount: 10 * ton)
        try store.simulateStarsPurchase(stars: 1000)
        XCTAssertEqual(store.state.balance(.stars), 1000)
        XCTAssertEqual(store.state.balance(.ton), 10 * ton - 1000 * DemoRates.default.tonNanoPerStar)
    }

    // MARK: NFTs

    func testNFTLifecycle() throws {
        let store = self.makeStore()
        let draft = DemoNFTDraft(name: "  My Robot ", collection: "", model: "Bolt", backdrop: DemoCatalog.backdrops[0], symbol: "🤖", rarity: .rare, estimatedValue: 3 * ton)
        let nft = try store.addNFT(draft)
        XCTAssertEqual(nft.name, "My Robot")
        XCTAssertEqual(nft.collection, "My Test Collection")
        XCTAssertEqual(nft.history.first?.kind, .created)

        try store.updateNFT(id: nft.id) { $0.name = "Robo" }
        try store.updateNFT(id: nft.id) { $0.rarity = .legendary }
        try store.toggleFavorite(nftId: nft.id)
        let updated = try XCTUnwrap(store.state.nfts.first)
        XCTAssertEqual(updated.name, "Robo")
        XCTAssertEqual(updated.rarity, .legendary)
        XCTAssertTrue(updated.isFavorite)
        XCTAssertEqual(updated.serialNumber, nft.serialNumber)
        XCTAssertEqual(updated.history.map { $0.kind }.prefix(2), [.edited, .renamed])

        XCTAssertThrowsError(try store.addNFT(DemoNFTDraft(name: "  ", collection: "x", model: "x", backdrop: DemoCatalog.backdrops[0], symbol: "x", rarity: .common, estimatedValue: 0)))

        let random = try store.addRandomNFT()
        XCTAssertEqual(store.state.nfts.count, 2)
        XCTAssertNotEqual(random.serialNumber, nft.serialNumber)

        try store.simulateSendNFT(id: random.id, toUsername: "friend_one")
        XCTAssertEqual(store.state.nfts.count, 1)
        XCTAssertEqual(store.state.transactions.first?.counterpartyLabel, "@friend_one")

        try store.removeNFT(id: nft.id)
        XCTAssertTrue(store.state.nfts.isEmpty)
        XCTAssertThrowsError(try store.removeNFT(id: nft.id))
    }

    func testSortingAndFiltering() throws {
        let store = self.makeStore()
        for _ in 0 ..< 25 {
            try store.addRandomNFT()
        }
        let nfts = store.state.nfts
        let byRarity = DemoQueries.filterNFTs(nfts, collection: nil, favoritesOnly: false, rarity: nil, sort: .rarity)
        XCTAssertEqual(byRarity.map { $0.rarity.rank }, byRarity.map { $0.rarity.rank }.sorted(by: >))
        let firstCollection = try XCTUnwrap(DemoQueries.collectionNames(nfts).first)
        let filtered = DemoQueries.filterNFTs(nfts, collection: firstCollection, favoritesOnly: false, rarity: nil, sort: .newest)
        XCTAssertTrue(filtered.allSatisfy { $0.collection == firstCollection })
        XCTAssertTrue(DemoQueries.filterNFTs(nfts, collection: nil, favoritesOnly: true, rarity: nil, sort: .newest).isEmpty)

        let listings = store.state.listings
        let cheapFirst = DemoQueries.filterListings(listings, search: "", collection: nil, sort: .priceLowToHigh)
        XCTAssertEqual(cheapFirst.map { $0.price }, cheapFirst.map { $0.price }.sorted())
        let expensiveFirst = DemoQueries.filterListings(listings, search: "", collection: nil, sort: .priceHighToLow)
        XCTAssertEqual(expensiveFirst.map { $0.price }, expensiveFirst.map { $0.price }.sorted(by: >))
        let name = try XCTUnwrap(listings.first?.nft.collection)
        let searched = DemoQueries.filterListings(listings, search: name.lowercased(), collection: nil, sort: .newest)
        XCTAssertFalse(searched.isEmpty)
        XCTAssertTrue(searched.allSatisfy { $0.nft.collection == name || $0.nft.title.localizedCaseInsensitiveContains(name) })
    }

    // MARK: Gifts

    func testGifts() throws {
        let store = self.makeStore()
        let template = DemoCatalog.giftTemplates[5]
        let gift = try store.addGift(template: template)
        XCTAssertFalse(gift.isOpened)
        try store.openGift(id: gift.id)
        XCTAssertTrue(try XCTUnwrap(store.state.gifts.first).isOpened)
        try store.updateGift(id: gift.id) { $0.note = "hello"; $0.starValue = -5 }
        XCTAssertEqual(store.state.gifts.first?.starValue, 0)

        XCTAssertThrowsError(try store.simulateBuyGift(template: template, sendToUsername: nil))
        try store.credit(.stars, amount: 2000)
        try store.simulateBuyGift(template: template, sendToUsername: nil)
        XCTAssertEqual(store.state.gifts.count, 2)
        try store.simulateBuyGift(template: template, sendToUsername: "@pal_gifts")
        XCTAssertEqual(store.state.gifts.count, 2)
        XCTAssertEqual(store.state.balance(.stars), 2000 - 2 * template.starValue)

        let kept = try XCTUnwrap(store.state.gifts.first)
        try store.convertGiftToStars(id: kept.id)
        XCTAssertEqual(store.state.balance(.stars), 2000 - template.starValue)
        try store.simulateSendGift(id: gift.id, toUsername: "pal_gifts")
        XCTAssertTrue(store.state.gifts.isEmpty)
    }

    // MARK: Market

    func testMarketPurchaseAndListing() throws {
        let store = self.makeStore()
        let listing = try XCTUnwrap(store.state.listings.first)
        XCTAssertThrowsError(try store.simulatePurchase(listingId: listing.id, recipientUsername: nil)) { error in
            XCTAssertEqual(error as? DemoAssetsError, .insufficientBalance(.ton))
        }
        try store.credit(.ton, amount: listing.price * 3)

        let outcome = try store.simulatePurchase(listingId: listing.id, recipientUsername: nil)
        guard case let .addedToCollection(bought) = outcome else {
            return XCTFail("expected collection")
        }
        XCTAssertEqual(store.state.nfts.first?.id, bought.id)
        XCTAssertEqual(bought.history.first?.kind, .purchased)
        XCTAssertEqual(store.state.balance(.ton), listing.price * 2)
        XCTAssertFalse(store.state.listings.contains(where: { $0.id == listing.id }))
        XCTAssertEqual(store.state.deals.first?.kind, .boughtForSelf)

        let second = try XCTUnwrap(store.state.listings.first(where: { $0.price <= store.state.balance(.ton) }))
        let sent = try store.simulatePurchase(listingId: second.id, recipientUsername: "@buddy_42")
        guard case let .sentLocally(_, username) = sent else {
            return XCTFail("expected send")
        }
        XCTAssertEqual(username, "buddy_42")
        XCTAssertEqual(store.state.nfts.count, 1)
        XCTAssertEqual(store.state.deals.first?.kind, .boughtAndSentLocally)

        // Own listing: leaves the collection, comes back on delist, can be sold to a simulated buyer.
        let own = try store.createListing(nftId: bought.id, price: 7 * ton)
        XCTAssertTrue(store.state.nfts.isEmpty)
        XCTAssertThrowsError(try store.simulatePurchase(listingId: own.id, recipientUsername: nil)) { error in
            XCTAssertEqual(error as? DemoAssetsError, .cannotBuyOwnListing)
        }
        try store.updateListingPrice(id: own.id, price: 9 * ton)
        try store.removeListing(id: own.id)
        XCTAssertEqual(store.state.nfts.first?.history.first?.kind, .delisted)
        let relisted = try store.createListing(nftId: bought.id, price: 9 * ton)
        let before = store.state.balance(.ton)
        try store.simulateSaleOfOwnListing(id: relisted.id)
        XCTAssertEqual(store.state.balance(.ton), before + 9 * ton)
        XCTAssertEqual(store.state.deals.first?.kind, .soldToSimulatedBuyer)

        let test = try store.createTestListing(draft: DemoCatalog.giftDraftForTests(), price: ton)
        XCTAssertNotNil(test.sellerId)
        XCTAssertFalse(test.isOwn)
        XCTAssertThrowsError(try store.simulateSaleOfOwnListing(id: test.id))
    }

    // MARK: Persistence

    func testPersistsAcrossLaunches() throws {
        let persistence = DemoAssetsMemoryPersistence()
        let store = self.makeStore(persistence)
        try store.credit(.ton, amount: 3 * ton)
        let nft = try store.addRandomNFT()
        try store.toggleFavorite(nftId: nft.id)
        _ = try store.addGift(template: DemoCatalog.giftTemplates[0])

        let relaunched = DemoAssetsStore(persistence: persistence)
        XCTAssertEqual(relaunched.state, store.state)
        XCTAssertTrue(relaunched.state.demoModeEnabled)
        XCTAssertEqual(relaunched.state.nfts.first?.isFavorite, true)
    }

    func testFilePersistenceIsolatedPerAccount() throws {
        let root = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("demo-tests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let a = DemoAssetsFilePersistence(rootDirectory: root, accountKey: "111")
        let b = DemoAssetsFilePersistence(rootDirectory: root, accountKey: "222")
        let storeA = self.makeStore(a)
        try storeA.credit(.stars, amount: 77)
        XCTAssertEqual(DemoAssetsStore(persistence: a).state.balance(.stars), 77)
        XCTAssertEqual(DemoAssetsStore(persistence: b).state.balance(.stars), 0)
        XCTAssertTrue(a.directory.path.contains("DemoAssets/account-111"))

        // A corrupt file is moved aside instead of crashing.
        try Data("not json".utf8).write(to: a.directory.appendingPathComponent("state.json"))
        XCTAssertNil(a.load())
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: a.directory.path)
        XCTAssertTrue(leftovers.contains(where: { $0.hasPrefix("state-unreadable-") }))

        storeA.eraseAllDemoData()
        XCTAssertEqual(storeA.state.balance(.stars), 0)
        XCTAssertTrue(storeA.state.demoModeEnabled)
    }

    func testObserversAndPortfolio() throws {
        let store = self.makeStore()
        var notified = 0
        let token = store.addObserver { _ in notified += 1 }
        try store.credit(.ton, amount: 10 * ton)
        XCTAssertEqual(notified, 1)
        XCTAssertEqual(store.state.portfolioUsdCents, 10 * DemoRates.default.tonUsdCents)
        store.removeObserver(token)
        try store.credit(.ton, amount: ton)
        XCTAssertEqual(notified, 1)
        XCTAssertThrowsError(try store.setRates(DemoRates(gramUsdCents: 1, tonUsdCents: 1, tonNanoPerStar: 0)))
    }
}

extension DemoCatalog {
    static func giftDraftForTests() -> DemoNFTDraft {
        var generator = DemoRandom(seed: 7)
        return DemoCatalog.randomDraft(using: &generator)
    }
}

extension DemoAssetsCoreTests {
    func testNativeGiftsStorePersistsAndFiltersByHolder() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("demo-native-\(UUID().uuidString)")
        let url = directory.appendingPathComponent("native-gifts.json")
        let store = DemoNativeGiftsStore(fileURL: url)
        var observed: [[DemoNativeGift]] = []
        let token = store.observe(holderPeerId: 7) { observed.append($0) }
        store.add(DemoNativeGift(catalogGiftId: 1, holderPeerId: 7, fromPeerId: 1, isUnique: true, number: store.nextNumber(catalogGiftId: 1), attributeSeed: 3))
        store.add(DemoNativeGift(catalogGiftId: 1, holderPeerId: 8, fromPeerId: nil, isUnique: true, number: store.nextNumber(catalogGiftId: 1), attributeSeed: 4))
        XCTAssertEqual(store.gifts(holderPeerId: 7).count, 1)
        XCTAssertEqual(store.nextNumber(catalogGiftId: 1), 3)
        XCTAssertEqual(observed.map { $0.count }, [0, 1, 1])
        store.removeObserver(token)

        let reloaded = DemoNativeGiftsStore(fileURL: url)
        XCTAssertTrue(reloaded.hasGifts(holderPeerId: 8))
        reloaded.removeAll(holderPeerId: 8)
        XCTAssertFalse(DemoNativeGiftsStore(fileURL: url).hasGifts(holderPeerId: 8))
        XCTAssertEqual(DemoNativeGiftsStore.ribbonText, "DEMO")
    }

    func testVisualLabMarketAppearanceAndLegacyFile() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("demo-lab-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("native-gifts.json")
        let legacy = [DemoNativeGift(catalogGiftId: 5, holderPeerId: 1, fromPeerId: nil, isUnique: false, number: 0, attributeSeed: 1)]
        try JSONEncoder().encode(legacy).write(to: url)

        let store = DemoNativeGiftsStore(fileURL: url)
        XCTAssertEqual(store.gifts(holderPeerId: 1).count, 1)
        var changes = 0
        let token = store.observeAny { changes += 1 }
        store.markOfferSold("g5")
        store.setAppearance(DemoLabAppearance(badgeEnabled: true, style: .beta))
        store.setVisualValue(id: legacy[0].id, value: 900)
        XCTAssertEqual(changes, 3)
        store.removeObserver(token)

        let reloaded = DemoNativeGiftsStore(fileURL: url)
        XCTAssertEqual(reloaded.soldOfferIds, ["g5"])
        XCTAssertTrue(reloaded.appearance.badgeEnabled)
        XCTAssertTrue(reloaded.appearance.badgeText.contains("DEMO"))
        XCTAssertEqual(reloaded.gift(id: legacy[0].id)?.visualValue, 900)
        reloaded.restoreMarketplace()
        XCTAssertTrue(reloaded.soldOfferIds.isEmpty)
        reloaded.eraseAll()
        XCTAssertFalse(DemoNativeGiftsStore(fileURL: url).hasGifts(holderPeerId: 1))
        XCTAssertFalse(DemoNativeGiftsStore(fileURL: url).appearance.badgeEnabled)
    }

    func testLabCardPersistsAndOldFilesDecode() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("card-\(UUID().uuidString).json")
        let store = DemoNativeGiftsStore(fileURL: url)
        XCTAssertNil(store.appearance.card)
        var appearance = store.appearance
        let giftId = UUID()
        appearance.card = DemoLabCard(balance: 5_000, backdropCollectionId: 7, backdropName: "Onyx Black", stickers: [DemoLabCard.Sticker(giftId: giftId, x: 0.3, y: 0.6)])
        store.setAppearance(appearance)
        let reloaded = DemoNativeGiftsStore(fileURL: url)
        XCTAssertEqual(reloaded.appearance.card?.balance, 5_000)
        XCTAssertEqual(reloaded.appearance.card?.stickers.first?.giftId, giftId)
        XCTAssertEqual(reloaded.appearance.card?.backdropName, "Onyx Black")
        let old = try JSONDecoder().decode(DemoLabAppearance.self, from: Data(#"{"badgeEnabled":true,"style":"lab"}"#.utf8))
        XCTAssertNil(old.card)
        XCTAssertTrue(old.badgeEnabled)
    }

    func testNativeGiftUpgradeMakesCollectibleWithNextNumber() {
        let store = DemoNativeGiftsStore(fileURL: nil)
        store.add(DemoNativeGift(catalogGiftId: 9, holderPeerId: 2, fromPeerId: nil, isUnique: true, number: 4, attributeSeed: 1))
        let plain = DemoNativeGift(catalogGiftId: 9, holderPeerId: 3, fromPeerId: 2, isUnique: false, number: 0, attributeSeed: 0)
        store.add(plain)
        let upgraded = store.upgrade(id: plain.id, seed: 77)
        XCTAssertEqual(upgraded?.isUnique, true)
        XCTAssertEqual(upgraded?.number, 5)
        XCTAssertEqual(upgraded?.attributeSeed, 77)
        XCTAssertNil(store.upgrade(id: plain.id, seed: 1))
    }

    func testNativeGiftExplicitAttributesAndSalePricePersist() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("demo-attrs-\(UUID().uuidString).json")
        let store = DemoNativeGiftsStore(fileURL: url)
        let plain = DemoNativeGift(catalogGiftId: 3, holderPeerId: 1, fromPeerId: nil, isUnique: false, number: 0, attributeSeed: 0)
        store.add(plain)
        store.upgrade(id: plain.id, seed: 5, modelName: "Gold", patternName: "Star", backdropName: "Onyx", number: 777)
        store.setSalePrice(id: plain.id, price: 2500)
        let reloaded = DemoNativeGiftsStore(fileURL: url).gift(id: plain.id)
        XCTAssertEqual(reloaded?.number, 777)
        XCTAssertEqual(reloaded?.modelName, "Gold")
        XCTAssertEqual(reloaded?.patternName, "Star")
        XCTAssertEqual(reloaded?.backdropName, "Onyx")
        XCTAssertEqual(reloaded?.salePrice, 2500)
    }
}
