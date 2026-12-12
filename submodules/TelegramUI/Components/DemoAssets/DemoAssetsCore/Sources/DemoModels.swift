import Foundation

/// Everything in this module is local demonstration data. Nothing here is ever sent to Telegram's servers, mixed
/// into Postbox, or shown to other users. Every surface that renders these values must show `DemoBranding.mark`.
public enum DemoBranding {
    /// The non-removable mark every demo balance, item, listing, operation and success screen carries.
    public static let mark = "DEMO"
    /// The line every simulated send / purchase result carries.
    public static let localOnlyNotice = "Local demo only. No payment, transfer or blockchain transaction was made, and the recipient was not notified."
    /// Prefix for any demo text that could leave the screen (accessibility labels, copied text).
    public static func tagged(_ text: String) -> String {
        return "[\(mark)] \(text)"
    }
}

// MARK: - Currencies

public enum DemoCurrency: String, Codable, CaseIterable, Hashable {
    case gram
    case ton
    case stars

    /// Gram and TON are stored in nano units (1e-9), Stars as whole units.
    public var unitsPerWhole: Int64 {
        switch self {
        case .gram, .ton:
            return 1_000_000_000
        case .stars:
            return 1
        }
    }

    public var fractionDigits: Int {
        switch self {
        case .gram, .ton:
            return 9
        case .stars:
            return 0
        }
    }

    public var displayName: String {
        switch self {
        case .gram:
            return "Gram"
        case .ton:
            return "TON"
        case .stars:
            return "Stars"
        }
    }

    public var ticker: String {
        switch self {
        case .gram:
            return "GRAM"
        case .ton:
            return "TON"
        case .stars:
            return "⭐️"
        }
    }
}

// MARK: - Rarity

public enum DemoRarity: String, Codable, CaseIterable, Hashable, Comparable {
    case common
    case uncommon
    case rare
    case epic
    case legendary

    public var rank: Int {
        switch self {
        case .common:
            return 0
        case .uncommon:
            return 1
        case .rare:
            return 2
        case .epic:
            return 3
        case .legendary:
            return 4
        }
    }

    public var displayName: String {
        switch self {
        case .common:
            return "Common"
        case .uncommon:
            return "Uncommon"
        case .rare:
            return "Rare"
        case .epic:
            return "Epic"
        case .legendary:
            return "Legendary"
        }
    }

    /// Permille shown on the item's attribute rows ("1.2%"), mirroring how collectible attributes show a share.
    public var permille: Int {
        switch self {
        case .common:
            return 400
        case .uncommon:
            return 200
        case .rare:
            return 80
        case .epic:
            return 20
        case .legendary:
            return 5
        }
    }

    public static func < (lhs: DemoRarity, rhs: DemoRarity) -> Bool {
        return lhs.rank < rhs.rank
    }
}

// MARK: - Visual attributes

/// A two-colour radial backdrop, stored as 0xRRGGBB.
public struct DemoBackdrop: Codable, Hashable {
    public var name: String
    public var centerColor: UInt32
    public var edgeColor: UInt32
    public var patternColor: UInt32

    public init(name: String, centerColor: UInt32, edgeColor: UInt32, patternColor: UInt32) {
        self.name = name
        self.centerColor = centerColor
        self.edgeColor = edgeColor
        self.patternColor = patternColor
    }
}

/// How an item came into the local collection, or left it.
public enum DemoAcquisition: String, Codable, Hashable {
    case created
    case added
    case purchased
    case receivedLocally
    case sentLocally
    case listed
    case delisted
    case sold
    case renamed
    case edited
}

public struct DemoHistoryEntry: Codable, Hashable, Identifiable {
    public var id: UUID
    public var date: Date
    public var kind: DemoAcquisition
    public var detail: String

    public init(id: UUID = UUID(), date: Date, kind: DemoAcquisition, detail: String) {
        self.id = id
        self.date = date
        self.kind = kind
        self.detail = detail
    }
}

// MARK: - NFT

public struct DemoNFT: Codable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var collection: String
    public var serialNumber: Int
    public var model: String
    public var backdrop: DemoBackdrop
    /// An emoji or a short symbol drawn on the card and in its pattern.
    public var symbol: String
    public var rarity: DemoRarity
    public var isFavorite: Bool
    public var createdAt: Date
    /// File name inside the store's images folder, for a user-picked picture.
    public var imageFileName: String?
    /// A demo valuation in TON nano units, used for the portfolio total and as the default listing price.
    public var estimatedValue: Int64
    public var history: [DemoHistoryEntry]

    public init(
        id: UUID = UUID(),
        name: String,
        collection: String,
        serialNumber: Int,
        model: String,
        backdrop: DemoBackdrop,
        symbol: String,
        rarity: DemoRarity,
        isFavorite: Bool = false,
        createdAt: Date,
        imageFileName: String? = nil,
        estimatedValue: Int64,
        history: [DemoHistoryEntry] = []
    ) {
        self.id = id
        self.name = name
        self.collection = collection
        self.serialNumber = serialNumber
        self.model = model
        self.backdrop = backdrop
        self.symbol = symbol
        self.rarity = rarity
        self.isFavorite = isFavorite
        self.createdAt = createdAt
        self.imageFileName = imageFileName
        self.estimatedValue = estimatedValue
        self.history = history
    }

    public var title: String {
        return "\(self.name) #\(self.serialNumber)"
    }
}

/// What the control panel and the "create test NFT" form edit.
public struct DemoNFTDraft: Hashable {
    public var name: String
    public var collection: String
    public var model: String
    public var backdrop: DemoBackdrop
    public var symbol: String
    public var rarity: DemoRarity
    public var estimatedValue: Int64
    public var imageFileName: String?

    public init(name: String, collection: String, model: String, backdrop: DemoBackdrop, symbol: String, rarity: DemoRarity, estimatedValue: Int64, imageFileName: String? = nil) {
        self.name = name
        self.collection = collection
        self.model = model
        self.backdrop = backdrop
        self.symbol = symbol
        self.rarity = rarity
        self.estimatedValue = estimatedValue
        self.imageFileName = imageFileName
    }
}

// MARK: - Gifts

public struct DemoGift: Codable, Hashable, Identifiable {
    public var id: UUID
    public var templateId: String
    public var title: String
    public var symbol: String
    public var rarity: DemoRarity
    public var isCollectible: Bool
    public var starValue: Int64
    public var isOpened: Bool
    public var receivedAt: Date
    /// A free-text label for where it came from ("Control panel", "Demo catalog"). Never a real user.
    public var sourceLabel: String
    public var note: String
    public var backdrop: DemoBackdrop
    public var history: [DemoHistoryEntry]

    public init(
        id: UUID = UUID(),
        templateId: String,
        title: String,
        symbol: String,
        rarity: DemoRarity,
        isCollectible: Bool,
        starValue: Int64,
        isOpened: Bool = false,
        receivedAt: Date,
        sourceLabel: String,
        note: String = "",
        backdrop: DemoBackdrop,
        history: [DemoHistoryEntry] = []
    ) {
        self.id = id
        self.templateId = templateId
        self.title = title
        self.symbol = symbol
        self.rarity = rarity
        self.isCollectible = isCollectible
        self.starValue = starValue
        self.isOpened = isOpened
        self.receivedAt = receivedAt
        self.sourceLabel = sourceLabel
        self.note = note
        self.backdrop = backdrop
        self.history = history
    }
}

public struct DemoGiftTemplate: Codable, Hashable, Identifiable {
    public var id: String
    public var title: String
    public var symbol: String
    public var rarity: DemoRarity
    public var isCollectible: Bool
    public var starValue: Int64
    public var backdrop: DemoBackdrop

    public init(id: String, title: String, symbol: String, rarity: DemoRarity, isCollectible: Bool, starValue: Int64, backdrop: DemoBackdrop) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.rarity = rarity
        self.isCollectible = isCollectible
        self.starValue = starValue
        self.backdrop = backdrop
    }
}

// MARK: - Marketplace

/// A fictional seller generated for the local market. Never a real Telegram user.
public struct DemoSeller: Codable, Hashable, Identifiable {
    public var id: UUID
    public var displayName: String
    public var handle: String
    public var avatarColor: UInt32
    public var rating: Double
    public var completedSales: Int
    public var joinedAt: Date

    public init(id: UUID = UUID(), displayName: String, handle: String, avatarColor: UInt32, rating: Double, completedSales: Int, joinedAt: Date) {
        self.id = id
        self.displayName = displayName
        self.handle = handle
        self.avatarColor = avatarColor
        self.rating = rating
        self.completedSales = completedSales
        self.joinedAt = joinedAt
    }
}

public struct DemoListing: Codable, Hashable, Identifiable {
    public var id: UUID
    public var nft: DemoNFT
    /// Price in TON nano units.
    public var price: Int64
    public var sellerId: UUID?
    /// True when the user listed one of their own demo NFTs.
    public var isOwn: Bool
    public var listedAt: Date

    public init(id: UUID = UUID(), nft: DemoNFT, price: Int64, sellerId: UUID?, isOwn: Bool, listedAt: Date) {
        self.id = id
        self.nft = nft
        self.price = price
        self.sellerId = sellerId
        self.isOwn = isOwn
        self.listedAt = listedAt
    }
}

public struct DemoDeal: Codable, Hashable, Identifiable {
    public enum Kind: String, Codable, Hashable {
        case boughtForSelf
        case boughtAndSentLocally
        case soldToSimulatedBuyer
    }

    public var id: UUID
    public var date: Date
    public var kind: Kind
    public var nftTitle: String
    public var collection: String
    public var price: Int64
    public var counterpartyLabel: String

    public init(id: UUID = UUID(), date: Date, kind: Kind, nftTitle: String, collection: String, price: Int64, counterpartyLabel: String) {
        self.id = id
        self.date = date
        self.kind = kind
        self.nftTitle = nftTitle
        self.collection = collection
        self.price = price
        self.counterpartyLabel = counterpartyLabel
    }
}

// MARK: - Operations

public enum DemoTransactionKind: String, Codable, Hashable {
    /// Coins or Stars added from the control panel or the test faucet.
    case demoCredit
    /// The control panel set the balance to an exact value.
    case balanceAdjustment
    /// The control panel reset the balance to zero.
    case balanceReset
    /// A simulated Stars package bought with demo TON.
    case simulatedStarsPurchase
    /// A simulated "send to @username": local only.
    case simulatedSend
    /// Spent on a simulated market purchase.
    case simulatedMarketPurchase
    /// Credited by a simulated sale of the user's own listing.
    case simulatedMarketSale
    /// A gift converted back into demo Stars.
    case giftConverted
}

public struct DemoTransaction: Codable, Hashable, Identifiable {
    public var id: UUID
    public var date: Date
    public var kind: DemoTransactionKind
    public var currency: DemoCurrency
    /// Signed amount in the currency's minor units.
    public var amount: Int64
    /// The balance right after this operation, for the chart.
    public var balanceAfter: Int64
    public var title: String
    public var counterpartyLabel: String?
    public var note: String

    public init(id: UUID = UUID(), date: Date, kind: DemoTransactionKind, currency: DemoCurrency, amount: Int64, balanceAfter: Int64, title: String, counterpartyLabel: String? = nil, note: String = "") {
        self.id = id
        self.date = date
        self.kind = kind
        self.currency = currency
        self.amount = amount
        self.balanceAfter = balanceAfter
        self.title = title
        self.counterpartyLabel = counterpartyLabel
        self.note = note
    }

    /// Always true: there is no other kind of transaction in this store.
    public var isDemo: Bool {
        return true
    }
}

// MARK: - Rates

/// Demo exchange rates the user sets in the control panel; shown with a DEMO mark, never fetched.
public struct DemoRates: Codable, Hashable {
    /// USD cents per whole unit.
    public var gramUsdCents: Int64
    public var tonUsdCents: Int64
    /// TON nano units per Star, for simulated Stars purchases.
    public var tonNanoPerStar: Int64

    public init(gramUsdCents: Int64, tonUsdCents: Int64, tonNanoPerStar: Int64) {
        self.gramUsdCents = gramUsdCents
        self.tonUsdCents = tonUsdCents
        self.tonNanoPerStar = tonNanoPerStar
    }

    public static let `default` = DemoRates(gramUsdCents: 12, tonUsdCents: 320, tonNanoPerStar: 4_000_000)
}

// MARK: - State

public struct DemoAssetsState: Codable, Hashable {
    public static let currentVersion = 1

    public var version: Int
    public var demoModeEnabled: Bool
    public var hasSeededMarket: Bool
    public var balances: [DemoCurrency: Int64]
    public var nfts: [DemoNFT]
    public var gifts: [DemoGift]
    public var listings: [DemoListing]
    public var sellers: [DemoSeller]
    public var deals: [DemoDeal]
    public var transactions: [DemoTransaction]
    public var rates: DemoRates
    public var nextSerialNumber: Int
    public var lastRecipient: String?

    public init() {
        self.version = DemoAssetsState.currentVersion
        self.demoModeEnabled = false
        self.hasSeededMarket = false
        self.balances = [:]
        self.nfts = []
        self.gifts = []
        self.listings = []
        self.sellers = []
        self.deals = []
        self.transactions = []
        self.rates = .default
        self.nextSerialNumber = 1
        self.lastRecipient = nil
    }

    public func balance(_ currency: DemoCurrency) -> Int64 {
        return self.balances[currency] ?? 0
    }

    public func transactions(for currency: DemoCurrency) -> [DemoTransaction] {
        return self.transactions.filter { $0.currency == currency }
    }

    public func seller(id: UUID?) -> DemoSeller? {
        guard let id else {
            return nil
        }
        return self.sellers.first(where: { $0.id == id })
    }

    /// Demo portfolio value in USD cents, at the user's demo rates.
    public var portfolioUsdCents: Int64 {
        let gram = DemoAmount.multiplyDivide(self.balance(.gram), self.rates.gramUsdCents, DemoCurrency.gram.unitsPerWhole)
        let ton = DemoAmount.multiplyDivide(self.balance(.ton), self.rates.tonUsdCents, DemoCurrency.ton.unitsPerWhole)
        let nftTon = self.nfts.reduce(Int64(0)) { $0 &+ $1.estimatedValue }
        let nft = DemoAmount.multiplyDivide(nftTon, self.rates.tonUsdCents, DemoCurrency.ton.unitsPerWhole)
        return gram &+ ton &+ nft
    }
}
