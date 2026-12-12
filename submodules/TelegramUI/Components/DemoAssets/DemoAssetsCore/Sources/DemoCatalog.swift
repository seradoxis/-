import Foundation

/// A small seedable generator so tests and the market seed are reproducible.
public struct DemoRandom: RandomNumberGenerator {
    private var state: UInt64

    public init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    public mutating func next() -> UInt64 {
        self.state &+= 0x9E3779B97F4A7C15
        var z = self.state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

public struct DemoCollectionInfo: Hashable {
    public var name: String
    public var models: [String]
    public var symbols: [String]
    /// Base value of a common item in TON nano units.
    public var baseValue: Int64

    public init(name: String, models: [String], symbols: [String], baseValue: Int64) {
        self.name = name
        self.models = models
        self.symbols = symbols
        self.baseValue = baseValue
    }
}

/// Original, fictional collections and gifts for the demo. None of these are real Telegram collectibles.
public enum DemoCatalog {
    public static let backdrops: [DemoBackdrop] = [
        DemoBackdrop(name: "Midnight Blue", centerColor: 0x5B7BD5, edgeColor: 0x1C2A5A, patternColor: 0x9DB5FF),
        DemoBackdrop(name: "Emerald", centerColor: 0x52C49A, edgeColor: 0x0F5B45, patternColor: 0xA8F0D4),
        DemoBackdrop(name: "Amber", centerColor: 0xF4B54B, edgeColor: 0x9A4E12, patternColor: 0xFFE3A6),
        DemoBackdrop(name: "Rose Quartz", centerColor: 0xF19BB8, edgeColor: 0x8C2F55, patternColor: 0xFFD3E2),
        DemoBackdrop(name: "Violet Dusk", centerColor: 0xA57DF0, edgeColor: 0x3D2077, patternColor: 0xD8C4FF),
        DemoBackdrop(name: "Graphite", centerColor: 0x8C939E, edgeColor: 0x2B2F36, patternColor: 0xD0D5DC),
        DemoBackdrop(name: "Coral Reef", centerColor: 0xFF8A6B, edgeColor: 0x9C2E1E, patternColor: 0xFFCBB8),
        DemoBackdrop(name: "Ice", centerColor: 0x9FE3F5, edgeColor: 0x2C7896, patternColor: 0xE2F8FF),
        DemoBackdrop(name: "Lime Soda", centerColor: 0xC7E86B, edgeColor: 0x4E6E12, patternColor: 0xEDFFC0),
        DemoBackdrop(name: "Black Gold", centerColor: 0x5A4A2A, edgeColor: 0x0E0B06, patternColor: 0xE8C77A)
    ]

    public static let collections: [DemoCollectionInfo] = [
        DemoCollectionInfo(name: "Neon Koi", models: ["Lantern Fin", "Moon Scale", "Ripple", "Paper Tail", "Ember"], symbols: ["🐟", "🌊", "🏮", "🌙"], baseValue: 3_500_000_000),
        DemoCollectionInfo(name: "Orbit Cats", models: ["Astronaut", "Comet Tail", "Ring Walker", "Nebula", "Zero-G"], symbols: ["🐈", "🪐", "☄️", "✨"], baseValue: 5_000_000_000),
        DemoCollectionInfo(name: "Glass Lanterns", models: ["Prism", "Frosted", "Stained", "Crystal", "Smoke"], symbols: ["🔮", "💎", "🕯️", "🌟"], baseValue: 2_200_000_000),
        DemoCollectionInfo(name: "Pocket Robots", models: ["Bolt", "Gizmo", "Servo", "Pixel", "Gear"], symbols: ["🤖", "⚙️", "🔋", "📡"], baseValue: 4_100_000_000),
        DemoCollectionInfo(name: "Desert Blooms", models: ["Saguaro", "Agave", "Mirage", "Dune Rose", "Sunset"], symbols: ["🌵", "🌸", "☀️", "🦎"], baseValue: 1_800_000_000),
        DemoCollectionInfo(name: "Arcade Hearts", models: ["8-Bit", "Combo", "High Score", "Glitch", "Bonus"], symbols: ["💖", "🕹️", "👾", "⭐️"], baseValue: 2_900_000_000)
    ]

    public static let giftTemplates: [DemoGiftTemplate] = [
        DemoGiftTemplate(id: "clover", title: "Lucky Clover", symbol: "🍀", rarity: .common, isCollectible: false, starValue: 25, backdrop: backdrops[1]),
        DemoGiftTemplate(id: "cupcake", title: "Party Cupcake", symbol: "🧁", rarity: .common, isCollectible: false, starValue: 50, backdrop: backdrops[3]),
        DemoGiftTemplate(id: "balloon", title: "Sky Balloon", symbol: "🎈", rarity: .common, isCollectible: false, starValue: 50, backdrop: backdrops[6]),
        DemoGiftTemplate(id: "paper-crane", title: "Paper Crane", symbol: "🕊️", rarity: .uncommon, isCollectible: false, starValue: 100, backdrop: backdrops[7]),
        DemoGiftTemplate(id: "snow-globe", title: "Snow Globe", symbol: "🔮", rarity: .uncommon, isCollectible: true, starValue: 250, backdrop: backdrops[0]),
        DemoGiftTemplate(id: "golden-key", title: "Golden Key", symbol: "🗝️", rarity: .rare, isCollectible: true, starValue: 500, backdrop: backdrops[2]),
        DemoGiftTemplate(id: "music-box", title: "Music Box", symbol: "🎶", rarity: .rare, isCollectible: true, starValue: 750, backdrop: backdrops[4]),
        DemoGiftTemplate(id: "comet", title: "Tiny Comet", symbol: "☄️", rarity: .epic, isCollectible: true, starValue: 1500, backdrop: backdrops[5]),
        DemoGiftTemplate(id: "crown", title: "Velvet Crown", symbol: "👑", rarity: .legendary, isCollectible: true, starValue: 5000, backdrop: backdrops[9])
    ]

    static let sellerFirstNames = ["Mira", "Alex", "Noor", "Kai", "Lena", "Theo", "Yuki", "Sam", "Ivo", "Rae", "Omar", "Zoe"]
    static let sellerSuffixes = ["Collects", "Vault", "Gallery", "Studio", "Market", "Finds", "Shelf", "Corner"]

    public static func collection(named name: String) -> DemoCollectionInfo? {
        return collections.first(where: { $0.name == name })
    }

    public static func valueMultiplier(_ rarity: DemoRarity) -> Int64 {
        switch rarity {
        case .common:
            return 1
        case .uncommon:
            return 2
        case .rare:
            return 5
        case .epic:
            return 12
        case .legendary:
            return 40
        }
    }

    public static func randomRarity<G: RandomNumberGenerator>(using generator: inout G) -> DemoRarity {
        let roll = Int.random(in: 0 ..< 1000, using: &generator)
        if roll < 5 {
            return .legendary
        } else if roll < 40 {
            return .epic
        } else if roll < 150 {
            return .rare
        } else if roll < 400 {
            return .uncommon
        } else {
            return .common
        }
    }

    public static func randomDraft<G: RandomNumberGenerator>(using generator: inout G, collectionName: String? = nil) -> DemoNFTDraft {
        let collection = collectionName.flatMap(collection(named:)) ?? collections.randomElement(using: &generator)!
        let rarity = randomRarity(using: &generator)
        let model = collection.models.randomElement(using: &generator)!
        let symbol = collection.symbols.randomElement(using: &generator)!
        let backdrop = backdrops.randomElement(using: &generator)!
        let jitter = Int64.random(in: 80 ... 140, using: &generator)
        let value = collection.baseValue / 100 * jitter * valueMultiplier(rarity)
        return DemoNFTDraft(name: collection.name, collection: collection.name, model: model, backdrop: backdrop, symbol: symbol, rarity: rarity, estimatedValue: value)
    }

    public static func randomSeller<G: RandomNumberGenerator>(using generator: inout G, now: Date) -> DemoSeller {
        let first = sellerFirstNames.randomElement(using: &generator)!
        let suffix = sellerSuffixes.randomElement(using: &generator)!
        let number = Int.random(in: 10 ... 99, using: &generator)
        let handle = "demo_\(first.lowercased())\(number)"
        let colors: [UInt32] = [0xE17076, 0xFAA774, 0xA695E7, 0x7BC862, 0x6EC9CB, 0x65AADD, 0xEE7AAE]
        let rating = Double(Int.random(in: 38 ... 50, using: &generator)) / 10.0
        let joinedDaysAgo = Double(Int.random(in: 30 ... 900, using: &generator))
        return DemoSeller(
            displayName: "\(first) \(suffix)",
            handle: handle,
            avatarColor: colors.randomElement(using: &generator)!,
            rating: rating,
            completedSales: Int.random(in: 3 ... 480, using: &generator),
            joinedAt: now.addingTimeInterval(-joinedDaysAgo * 86400.0)
        )
    }
}
