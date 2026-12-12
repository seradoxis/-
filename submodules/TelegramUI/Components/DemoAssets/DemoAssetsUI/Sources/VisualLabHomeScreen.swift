import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// The section Visual Lab opens on.
public enum DemoAssetsSection: Hashable {
    case hub
    case stars
    case gram
    case gifts
    case nfts
    case market
    case appearance
    case card
}

private enum VisualLabResetKind: Identifiable {
    case stars
    case gram
    case gifts
    case nfts
    case all

    var id: Int {
        switch self {
        case .stars:
            return 0
        case .gram:
            return 1
        case .gifts:
            return 2
        case .nfts:
            return 3
        case .all:
            return 4
        }
    }

    var title: String {
        switch self {
        case .stars:
            return "Reset Stars"
        case .gram:
            return "Reset Gram"
        case .gifts:
            return "Reset Gifts"
        case .nfts:
            return "Reset NFT"
        case .all:
            return "Reset All"
        }
    }

    var message: String {
        switch self {
        case .stars:
            return "Sets the demo Stars balance to zero. Your real Stars are not affected."
        case .gram:
            return "Sets the demo Gram balance to zero."
        case .gifts:
            return "Removes your demo gifts from your profile on this device."
        case .nfts:
            return "Removes your demo collectibles on this device."
        case .all:
            return "Erases every Visual Lab balance, history entry, gift, collectible, market purchase and the test badge, on every profile. This cannot be undone."
        }
    }
}

struct VisualLabHomeScreen: View {
    @ObservedObject var model: VisualLabModel
    let initialSection: DemoAssetsSection
    let close: () -> Void
    let openProfile: () -> Void

    @State private var activeSection: DemoAssetsSection?
    @State private var pendingReset: VisualLabResetKind?
    @State private var didOpenInitial = false

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    self.hero

                    HStack(spacing: 10) {
                        self.quickAction("Card", icon: .earnings) { self.activeSection = .card }
                        self.quickAction("Build NFT", icon: .collectibles) { self.activeSection = .nfts }
                        self.quickAction("Gifts", icon: .gifts) { self.activeSection = .gifts }
                        self.quickAction("Market", icon: .market) { self.activeSection = .market }
                        self.quickAction("Profile", icon: .profile, action: self.openProfile)
                    }

                    VisualLabSectionTitle(title: "Balances")
                    VStack(spacing: 0) {
                        self.row(.stars, icon: .stars, title: "Stars", value: DemoAmount.format(self.model.balance(.stars), currency: .stars))
                        self.divider
                        self.row(.gram, icon: .gram, title: "Gram", value: DemoFormat.amountWithTicker(self.model.balance(.gram), .gram))
                        self.divider
                        self.row(.card, icon: .earnings, title: "DEMO Card", value: DemoFormat.amountWithTicker(self.model.card.balance, .gram))
                    }
                    .demoCard(cornerRadius: 14)

                    VisualLabSectionTitle(title: "Collection")
                    VStack(spacing: 0) {
                        self.row(.gifts, icon: .gifts, title: "Gifts", value: "\(self.model.ownPlainGifts.count)")
                        self.divider
                        self.row(.nfts, icon: .collectibles, title: "NFT", value: "\(self.model.ownCollectibles.count)")
                        self.divider
                        self.row(.market, icon: .market, title: "Marketplace", value: self.model.ownListings.isEmpty ? (self.model.catalogLoaded ? "\(self.model.offers.count) lots" : "") : "\(self.model.ownListings.count) listed")
                    }
                    .demoCard(cornerRadius: 14)

                    VisualLabSectionTitle(title: "Profile")
                    VStack(spacing: 0) {
                        self.row(.appearance, icon: .appearance, title: "Test Badge", value: self.model.appearance.badgeEnabled ? self.model.appearance.style.title : "Off")
                        self.divider
                        Button(action: {
                            DemoHaptics.tap()
                            self.openProfile()
                        }) {
                            self.rowContent(icon: .profile, title: "Show My Profile", value: "", color: .primary)
                        }
                        .buttonStyle(VisualLabPressStyle())
                    }
                    .demoCard(cornerRadius: 14)

                    VisualLabSectionTitle(title: "Reset")
                    VStack(spacing: 0) {
                        self.resetRow(.stars, symbol: "star")
                        Divider().padding(.leading, 48)
                        self.resetRow(.gram, symbol: "diamond")
                        Divider().padding(.leading, 48)
                        self.resetRow(.gifts, symbol: "gift")
                        Divider().padding(.leading, 48)
                        self.resetRow(.nfts, symbol: "sparkles")
                        Divider().padding(.leading, 48)
                        Button(action: {
                            self.model.restoreMarketplace()
                        }) {
                            self.rowLabel("Restore Marketplace", symbol: "arrow.uturn.backward", color: .accentColor)
                        }
                        Divider().padding(.leading, 48)
                        Button(action: {
                            self.pendingReset = .all
                        }) {
                            self.rowLabel("Reset All", symbol: "trash", color: .red)
                        }
                    }
                    .demoCard(cornerRadius: 14)

                    DemoLocalOnlyNote()
                }
                .padding(16)
            }
            .visualLabBackground()
            .background(
                VStack {
                    NavigationLink(destination: VisualLabCurrencyScreen(model: self.model, currency: .stars), tag: DemoAssetsSection.stars, selection: self.$activeSection) { EmptyView() }
                    NavigationLink(destination: VisualLabCurrencyScreen(model: self.model, currency: .gram), tag: DemoAssetsSection.gram, selection: self.$activeSection) { EmptyView() }
                    NavigationLink(destination: VisualLabGiftsScreen(model: self.model), tag: DemoAssetsSection.gifts, selection: self.$activeSection) { EmptyView() }
                    NavigationLink(destination: VisualLabNFTScreen(model: self.model), tag: DemoAssetsSection.nfts, selection: self.$activeSection) { EmptyView() }
                    NavigationLink(destination: VisualLabMarketScreen(model: self.model), tag: DemoAssetsSection.market, selection: self.$activeSection) { EmptyView() }
                    NavigationLink(destination: VisualLabAppearanceScreen(model: self.model), tag: DemoAssetsSection.appearance, selection: self.$activeSection) { EmptyView() }
                    NavigationLink(destination: VisualLabCardScreen(model: self.model), tag: DemoAssetsSection.card, selection: self.$activeSection) { EmptyView() }
                }
                .hidden()
            )
            .navigationTitle("Visual Lab")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done", action: self.close)
                        .font(.system(size: 17, weight: .semibold))
                }
            }
            .confirmationDialog(self.pendingReset?.title ?? "", isPresented: Binding(get: { self.pendingReset != nil }, set: { if !$0 { self.pendingReset = nil } }), titleVisibility: .visible, presenting: self.pendingReset) { kind in
                Button(kind.title, role: .destructive) {
                    self.performReset(kind)
                }
                Button("Cancel", role: .cancel) {}
            } message: { kind in
                Text(kind.message)
            }
        }
        .navigationViewStyle(.stack)
        .overlay(alignment: .bottom) {
            if let toast = self.model.toast {
                VisualLabToastView(toast: toast)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .alert("DEMO", isPresented: Binding(get: { self.model.errorMessage != nil }, set: { if !$0 { self.model.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(self.model.errorMessage ?? "")
        }
        .onAppear {
            self.model.loadCatalogIfNeeded()
            if !self.didOpenInitial {
                self.didOpenInitial = true
                if self.initialSection != .hub {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        self.activeSection = self.initialSection
                    }
                }
            }
        }
    }

    /// Both demo balances, big, with the DEMO mark. They are shown next to (never inside) the real balances.
    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Visual Lab")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white.opacity(0.85))
                Spacer()
                Text("DEMO")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundColor(Color(demoHex: 0x5B3BD1))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.white))
            }
            HStack(alignment: .bottom, spacing: 18) {
                Button(action: {
                    DemoHaptics.tap()
                    self.activeSection = .stars
                }) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("⭐️ " + DemoAmount.format(self.model.balance(.stars), currency: .stars))
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        Text("Stars")
                            .font(.system(size: 13, weight: .medium))
                            .opacity(0.8)
                    }
                }
                .buttonStyle(VisualLabPressStyle())
                Button(action: {
                    DemoHaptics.tap()
                    self.activeSection = .gram
                }) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(DemoFormat.amountWithTicker(self.model.balance(.gram), .gram))
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        Text("Gram")
                            .font(.system(size: 13, weight: .medium))
                            .opacity(0.8)
                    }
                }
                .buttonStyle(VisualLabPressStyle())
                Spacer(minLength: 0)
            }
            .foregroundColor(.white)
            Text("Local visual simulation · not your real account")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.75))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(LinearGradient(colors: [Color(demoHex: 0x8E7CFF), Color(demoHex: 0x4B3BD1), Color(demoHex: 0x2A7BEF)], startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .shadow(color: Color(demoHex: 0x4B3BD1).opacity(0.3), radius: 16, x: 0, y: 8)
    }

    private func quickAction(_ title: String, icon: VisualLabIcon, action: @escaping () -> Void) -> some View {
        Button(action: {
            DemoHaptics.tap()
            action()
        }) {
            VStack(spacing: 7) {
                VisualLabIconView(environment: self.model.environment, icon: icon, size: 34)
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .demoCard(cornerRadius: 16)
        }
        .buttonStyle(VisualLabPressStyle())
    }

    private var divider: some View {
        Divider().padding(.leading, 58)
    }

    private func row(_ section: DemoAssetsSection, icon: VisualLabIcon, title: String, value: String) -> some View {
        Button(action: {
            DemoHaptics.tap()
            self.activeSection = section
        }) {
            self.rowContent(icon: icon, title: title, value: value, color: .primary)
        }
        .buttonStyle(VisualLabPressStyle())
    }

    /// A Telegram Settings-style row: icon, title, value, chevron.
    private func rowContent(icon: VisualLabIcon, title: String, value: String, color: Color) -> some View {
        HStack(spacing: 14) {
            VisualLabIconView(environment: self.model.environment, icon: icon, size: 30)
            Text(title)
                .font(.system(size: 17))
                .foregroundColor(color)
            Spacer()
            if !value.isEmpty {
                Text(value)
                    .font(.system(size: 17))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Color(UIColor.tertiaryLabel))
        }
        .padding(.horizontal, 14)
        .frame(height: 46)
        .contentShape(Rectangle())
    }

    private func resetRow(_ kind: VisualLabResetKind, symbol: String) -> some View {
        Button(action: {
            self.pendingReset = kind
        }) {
            self.rowLabel(kind.title, symbol: symbol, color: .red)
        }
    }

    private func rowLabel(_ title: String, symbol: String, color: Color) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 17))
                .foregroundColor(color)
                .frame(width: 22)
            Text(title)
                .foregroundColor(color)
            Spacer()
        }
        .padding(.horizontal, 14)
        .frame(height: 46)
        .contentShape(Rectangle())
    }

    private func performReset(_ kind: VisualLabResetKind) {
        switch kind {
        case .stars:
            self.model.reset(.stars)
        case .gram:
            self.model.reset(.gram)
        case .gifts:
            self.model.resetGifts()
        case .nfts:
            self.model.resetCollectibles()
        case .all:
            self.model.resetAll()
        }
    }
}
