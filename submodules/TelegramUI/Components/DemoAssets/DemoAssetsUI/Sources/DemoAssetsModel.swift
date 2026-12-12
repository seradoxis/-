import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// What a success overlay shows. Every one says DEMO and that nothing real happened.
struct DemoSuccessInfo: Identifiable, Equatable {
    let id = UUID()
    var symbol: String
    var title: String
    var subtitle: String
    var accent: Color
    var showsLocalOnlyNotice: Bool
}

/// The SwiftUI face of a `DemoAssetsStore`.
final class DemoAssetsModel: ObservableObject {
    let store: DemoAssetsStore
    @Published private(set) var state: DemoAssetsState
    @Published var errorMessage: String?
    @Published var success: DemoSuccessInfo?
    private var token: DemoObserverToken?

    init(store: DemoAssetsStore) {
        self.store = store
        self.state = store.state
        self.token = store.addObserver { [weak self] state in
            self?.state = state
        }
    }

    deinit {
        if let token = self.token {
            self.store.removeObserver(token)
        }
    }

    /// Runs a store operation, showing its error as an alert. Returns whether it succeeded.
    @discardableResult
    func perform(_ action: () throws -> Void) -> Bool {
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

    /// Runs a store operation from inside a sheet. Returns nil on success, or the message the sheet shows.
    func attempt(_ action: () throws -> Void) -> String? {
        do {
            try action()
            return nil
        } catch let error as DemoAssetsError {
            DemoHaptics.error()
            return error.description
        } catch {
            DemoHaptics.error()
            return error.localizedDescription
        }
    }

    func showSuccess(symbol: String, title: String, subtitle: String, accent: Color, localOnly: Bool) {
        DemoHaptics.success()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
            self.success = DemoSuccessInfo(symbol: symbol, title: title, subtitle: subtitle, accent: accent, showsLocalOnlyNotice: localOnly)
        }
    }

    func setDemoMode(_ enabled: Bool) {
        DemoHaptics.selection()
        withAnimation(.easeInOut(duration: 0.25)) {
            self.store.setDemoModeEnabled(enabled)
        }
    }

    func image(for fileName: String?) -> UIImage? {
        guard let url = self.store.imageURL(for: fileName) else {
            return nil
        }
        return DemoImageCache.shared.image(at: url)
    }

    func nft(id: UUID) -> DemoNFT? {
        return self.state.nfts.first(where: { $0.id == id })
    }

    func listing(id: UUID) -> DemoListing? {
        return self.state.listings.first(where: { $0.id == id })
    }

    func gift(id: UUID) -> DemoGift? {
        return self.state.gifts.first(where: { $0.id == id })
    }
}

/// A small decoded-image cache so the grids do not decode pictures on every redraw.
final class DemoImageCache {
    static let shared = DemoImageCache()
    private let cache = NSCache<NSURL, UIImage>()

    init() {
        self.cache.countLimit = 64
    }

    func image(at url: URL) -> UIImage? {
        if let cached = self.cache.object(forKey: url as NSURL) {
            return cached
        }
        guard let image = UIImage(contentsOfFile: url.path) else {
            return nil
        }
        self.cache.setObject(image, forKey: url as NSURL)
        return image
    }
}
