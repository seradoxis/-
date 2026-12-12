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
                VStack(alignment: .leading, spacing: 16) {
                    VisualLabLocalLine(text: "Local visual simulation · not your real account")
                        .padding(.horizontal, 4)

                    LazyVGrid(columns: self.columns, spacing: 12) {
                        self.card(.stars, symbol: "star.fill", gradient: [0xFFD45C, 0xF29100], title: "Stars", value: VisualLabFormat.stars(self.model.balance(.stars)))
                        self.card(.gram, symbol: "diamond.fill", gradient: [0x8E7CFF, 0x4B3BD1], title: "Gram", value: DemoFormat.amountWithTicker(self.model.balance(.gram), .gram))
                        self.card(.gifts, symbol: "gift.fill", gradient: [0xFF7A8A, 0xE0336B], title: "Gifts", value: "\(self.model.ownPlainGifts.count) in profile")
                        self.card(.nfts, symbol: "sparkles", gradient: [0x5AD1FF, 0x2A7BEF], title: "NFT", value: "\(self.model.ownCollectibles.count) collectibles")
                        self.card(.market, symbol: "bag.fill", gradient: [0x5BD67A, 0x1E9E55], title: "Marketplace", value: self.model.catalogLoaded ? "\(self.model.offers.count) lots" : "Telegram catalog")
                        self.card(.appearance, symbol: "person.crop.circle.badge.checkmark", gradient: [0xC48BFF, 0x8E5CF7], title: "Profile Appearance", value: self.model.appearance.badgeEnabled ? self.model.appearance.style.title + " badge on" : "Badge off")
                    }

                    VisualLabPrimaryButton(title: "Show My Profile", symbol: "person.crop.circle", action: self.openProfile)
                        .padding(.top, 4)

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

    private func card(_ section: DemoAssetsSection, symbol: String, gradient: [UInt32], title: String, value: String) -> some View {
        Button(action: {
            DemoHaptics.tap()
            self.activeSection = section
        }) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    ZStack {
                        Circle()
                            .fill(LinearGradient(colors: gradient.map { Color(demoHex: $0) }, startPoint: .topLeading, endPoint: .bottomTrailing))
                        Image(systemName: symbol)
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .frame(width: 38, height: 38)
                    Spacer()
                    DemoBadge(size: .small)
                }
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.primary)
                Text(value)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .demoCard(cornerRadius: 18)
        }
        .buttonStyle(VisualLabPressStyle())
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
