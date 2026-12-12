import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// What Settings and the profile show about the demo store, always with the DEMO mark.
public struct DemoAssetsSummary: Equatable {
    public var demoModeEnabled: Bool
    public var nftCount: Int
    public var giftCount: Int
    public var gramBalance: Int64
    public var tonBalance: Int64
    public var starsBalance: Int64

    /// "DEMO · 3 NFT · 1 250 ⭐️" for the Settings row label. Always starts with the mark.
    public var settingsLabel: String {
        var parts: [String] = [DemoBranding.mark]
        if self.nftCount > 0 {
            parts.append("\(self.nftCount) NFT")
        }
        if self.starsBalance > 0 {
            parts.append(DemoAmount.format(self.starsBalance, currency: .stars) + " ⭐️")
        }
        if parts.count == 1 {
            parts.append(self.demoModeEnabled ? "On" : "Off")
        }
        return parts.joined(separator: " · ")
    }

    /// The profile row's label: counts and balances, prefixed with the mark.
    public var profileLabel: String {
        return "\(DemoBranding.mark) · \(self.nftCount) NFT · \(self.giftCount) gifts"
    }

    /// Added to Telegram's own Stars row in Settings: "DEMO +1 250 ⭐️", or nil when there are no demo Stars.
    public var nativeStarsSuffix: String? {
        guard self.starsBalance > 0 else {
            return nil
        }
        return "\(DemoBranding.mark) +" + DemoAmount.format(self.starsBalance, currency: .stars) + " ⭐️"
    }

    /// Added to Telegram's own TON row in Settings: "DEMO 12.5 TON · 300 GRAM", or nil when both are zero.
    public var nativeTonSuffix: String? {
        var parts: [String] = []
        if self.tonBalance > 0 {
            parts.append(DemoAmount.format(self.tonBalance, currency: .ton, maxFractionDigits: 2) + " TON")
        }
        if self.gramBalance > 0 {
            parts.append(DemoAmount.format(self.gramBalance, currency: .gram, maxFractionDigits: 2) + " GRAM")
        }
        guard !parts.isEmpty else {
            return nil
        }
        return "\(DemoBranding.mark) " + parts.joined(separator: " · ")
    }

    public var profileBalancesLabel: String {
        return "\(DemoBranding.mark) · " + [
            DemoAmount.format(self.gramBalance, currency: .gram, maxFractionDigits: 2) + " GRAM",
            DemoAmount.format(self.tonBalance, currency: .ton, maxFractionDigits: 2) + " TON",
            DemoAmount.format(self.starsBalance, currency: .stars) + " ⭐️"
        ].joined(separator: " · ")
    }
}

public enum DemoAssetsUI {
    /// The account's demo store. The key is the account's peer id; each account gets its own folder.
    public static func store(accountKey: String) -> DemoAssetsStore {
        return DemoAssetsStore.shared(accountKey: accountKey)
    }

    public static func summary(accountKey: String) -> DemoAssetsSummary {
        let state = self.store(accountKey: accountKey).state
        return DemoAssetsSummary(
            demoModeEnabled: state.demoModeEnabled,
            nftCount: state.nfts.count,
            giftCount: state.gifts.count,
            gramBalance: state.balance(.gram),
            tonBalance: state.balance(.ton),
            starsBalance: state.balance(.stars)
        )
    }

    /// Builds the demo area, to be presented modally (full screen) over Telegram's UI.
    /// - Parameters:
    ///   - accountKey: the account's peer id, as a string.
    ///   - initialSection: the section pushed on open (e.g. `.nfts` from the profile row).
    ///   - isDark: Telegram's current theme, so the demo screens match it.
    ///   - accentColor: Telegram's accent colour.
    ///   - onDismiss: called after the demo area closes, so the caller can refresh its rows.
    public static func makeController(accountKey: String, initialSection: DemoAssetsSection = .hub, isDark: Bool, accentColor: UIColor, onDismiss: (() -> Void)? = nil) -> UIViewController {
        let model = DemoAssetsModel(store: self.store(accountKey: accountKey))
        let controller = DemoAssetsHostingController(model: model, initialSection: initialSection, accentColor: accentColor)
        controller.overrideUserInterfaceStyle = isDark ? .dark : .light
        controller.modalPresentationStyle = .fullScreen
        controller.onDismiss = onDismiss
        return controller
    }
}

final class DemoAssetsHostingController: UIHostingController<AnyView> {
    var onDismiss: (() -> Void)?
    private let model: DemoAssetsModel

    init(model: DemoAssetsModel, initialSection: DemoAssetsSection, accentColor: UIColor) {
        self.model = model
        var dismissImpl: (() -> Void)?
        let root = DemoHubScreen(model: model, initialSection: initialSection, close: {
            dismissImpl?()
        })
        .accentColor(Color(accentColor))
        super.init(rootView: AnyView(root))
        dismissImpl = { [weak self] in
            self?.dismiss(animated: true)
        }
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if self.isBeingDismissed || self.presentingViewController == nil {
            let onDismiss = self.onDismiss
            self.onDismiss = nil
            onDismiss?()
        }
    }
}
