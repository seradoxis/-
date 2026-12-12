import Foundation

public enum DemoNFTSort: String, CaseIterable, Hashable {
    case newest
    case rarity
    case collection
    case value

    public var title: String {
        switch self {
        case .newest:
            return "Newest"
        case .rarity:
            return "Rarity"
        case .collection:
            return "Collection"
        case .value:
            return "Value"
        }
    }
}

public enum DemoMarketSort: String, CaseIterable, Hashable {
    case priceLowToHigh
    case priceHighToLow
    case newest
    case rarity

    public var title: String {
        switch self {
        case .priceLowToHigh:
            return "Price: Low to High"
        case .priceHighToLow:
            return "Price: High to Low"
        case .newest:
            return "Recently Listed"
        case .rarity:
            return "Rarity"
        }
    }
}

public enum DemoQueries {
    public static func collectionNames(_ nfts: [DemoNFT]) -> [String] {
        return Array(Set(nfts.map { $0.collection })).sorted()
    }

    public static func filterNFTs(_ nfts: [DemoNFT], collection: String?, favoritesOnly: Bool, rarity: DemoRarity?, sort: DemoNFTSort) -> [DemoNFT] {
        var result = nfts
        if let collection {
            result = result.filter { $0.collection == collection }
        }
        if favoritesOnly {
            result = result.filter { $0.isFavorite }
        }
        if let rarity {
            result = result.filter { $0.rarity == rarity }
        }
        switch sort {
        case .newest:
            result.sort { lhs, rhs in
                if lhs.createdAt != rhs.createdAt {
                    return lhs.createdAt > rhs.createdAt
                }
                return lhs.serialNumber > rhs.serialNumber
            }
        case .rarity:
            result.sort { lhs, rhs in
                if lhs.rarity != rhs.rarity {
                    return lhs.rarity > rhs.rarity
                }
                return lhs.serialNumber < rhs.serialNumber
            }
        case .collection:
            result.sort { lhs, rhs in
                if lhs.collection != rhs.collection {
                    return lhs.collection.localizedCaseInsensitiveCompare(rhs.collection) == .orderedAscending
                }
                return lhs.serialNumber < rhs.serialNumber
            }
        case .value:
            result.sort { lhs, rhs in
                if lhs.estimatedValue != rhs.estimatedValue {
                    return lhs.estimatedValue > rhs.estimatedValue
                }
                return lhs.serialNumber < rhs.serialNumber
            }
        }
        return result
    }

    public static func filterListings(_ listings: [DemoListing], search: String, collection: String?, sort: DemoMarketSort) -> [DemoListing] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        var result = listings
        if !query.isEmpty {
            result = result.filter { listing in
                listing.nft.title.localizedCaseInsensitiveContains(query)
                    || listing.nft.collection.localizedCaseInsensitiveContains(query)
                    || listing.nft.model.localizedCaseInsensitiveContains(query)
            }
        }
        if let collection {
            result = result.filter { $0.nft.collection == collection }
        }
        switch sort {
        case .priceLowToHigh:
            result.sort { ($0.price, $0.nft.serialNumber) < ($1.price, $1.nft.serialNumber) }
        case .priceHighToLow:
            result.sort { ($0.price, $1.nft.serialNumber) > ($1.price, $0.nft.serialNumber) }
        case .newest:
            result.sort { $0.listedAt > $1.listedAt }
        case .rarity:
            result.sort { lhs, rhs in
                if lhs.nft.rarity != rhs.nft.rarity {
                    return lhs.nft.rarity > rhs.nft.rarity
                }
                return lhs.price < rhs.price
            }
        }
        return result
    }

    /// Points for the balance chart: the balance after each operation, oldest first, starting from zero.
    public static func balanceSeries(_ transactions: [DemoTransaction], currency: DemoCurrency, limit: Int = 60) -> [(date: Date, value: Int64)] {
        let relevant = transactions.filter { $0.currency == currency && $0.amount != 0 }.sorted { $0.date < $1.date }
        var points: [(date: Date, value: Int64)] = relevant.map { ($0.date, $0.balanceAfter) }
        if let first = relevant.first {
            points.insert((first.date.addingTimeInterval(-1), first.balanceAfter - first.amount), at: 0)
        }
        if points.count > limit {
            points = Array(points.suffix(limit))
        }
        return points
    }

    public static func rarityCounts(_ nfts: [DemoNFT]) -> [DemoRarity: Int] {
        var result: [DemoRarity: Int] = [:]
        for nft in nfts {
            result[nft.rarity, default: 0] += 1
        }
        return result
    }
}
