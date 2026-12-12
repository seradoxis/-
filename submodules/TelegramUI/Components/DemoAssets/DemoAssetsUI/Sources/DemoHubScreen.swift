import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

public enum DemoAssetsSection: Hashable {
    case hub
    case nfts
    case market
    case gram
    case ton
    case stars
    case gifts
    case controlPanel
}

/// The root of the demo area: the demo portfolio, Demo Mode, and the way into each section.
struct DemoHubScreen: View {
    @ObservedObject var model: DemoAssetsModel
    let initialSection: DemoAssetsSection
    let close: () -> Void
    @State private var activeSection: DemoAssetsSection?
    @State private var didOpenInitial = false

    var body: some View {
        NavigationView {
            ZStack {
                Color(UIColor.systemGroupedBackground).ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 0) {
                        self.portfolio
                            .padding(.horizontal, 16)
                            .padding(.top, 34)
                        self.modeToggle
                            .padding(.horizontal, 16)
                            .padding(.top, 12)
                        DemoSectionHeader(title: "Balances")
                        VStack(spacing: 0) {
                            ForEach(DemoCurrency.allCases, id: \.self) { currency in
                                self.link(self.section(for: currency)) {
                                    HStack(spacing: 12) {
                                        DemoCurrencyIcon(currency: currency, size: 34)
                                        Text("Demo \(currency.displayName)")
                                            .font(.body.weight(.medium))
                                        Spacer()
                                        DemoCountingText(value: Double(self.model.state.balance(currency)), format: DemoFormat.animatedAmount(currency))
                                            .font(.body.weight(.semibold))
                                            .animation(.easeOut(duration: 0.8), value: self.model.state.balance(currency))
                                        Image(systemName: "chevron.right")
                                            .font(.footnote.weight(.semibold))
                                            .foregroundColor(Color(UIColor.tertiaryLabel))
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 11)
                                }
                                if currency != DemoCurrency.allCases.last {
                                    Divider().padding(.leading, 60)
                                }
                            }
                        }
                        .demoCard()
                        .padding(.horizontal, 16)

                        DemoSectionHeader(title: "Collectibles")
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            self.link(.nfts) {
                                DemoHubTile(title: "Demo NFTs", subtitle: "\(self.model.state.nfts.count) in collection", symbol: "square.grid.2x2.fill", gradient: [Color(demoHex: 0x5B7BD5), Color(demoHex: 0x8E5BD5)])
                            }
                            self.link(.market) {
                                DemoHubTile(title: "Demo Market", subtitle: "\(self.model.state.listings.filter { !$0.isOwn }.count) listings", symbol: "bag.fill", gradient: [Color(demoHex: 0x2AA3EF), Color(demoHex: 0x2AD0C9)])
                            }
                            self.link(.gifts) {
                                DemoHubTile(title: "Demo Gifts", subtitle: "\(self.model.state.gifts.count) gifts", symbol: "gift.fill", gradient: [Color(demoHex: 0xF29B4B), Color(demoHex: 0xE5547A)])
                            }
                            self.link(.controlPanel) {
                                DemoHubTile(title: "Control Panel", subtitle: "Manage demo data", symbol: "slider.horizontal.3", gradient: [Color(demoHex: 0x5D6470), Color(demoHex: 0x2C3038)])
                            }
                        }
                        .padding(.horizontal, 16)

                        if !self.model.state.nfts.isEmpty {
                            DemoSectionHeader(title: "Recent demo NFTs")
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(self.model.state.nfts.prefix(12)) { nft in
                                        NavigationLink(destination: DemoNFTDetailScreen(model: self.model, nftId: nft.id)) {
                                            DemoNFTCard(nft: nft, image: self.model.image(for: nft.imageFileName))
                                                .frame(width: 140)
                                        }
                                        .buttonStyle(DemoPressStyle())
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.bottom, 8)
                            }
                        }

                        Text("Demo assets are stored only on this device, separately from your Telegram data. They are never sent to Telegram, never shown to other users, and are not real NFTs, gifts, Gram, TON or Stars.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 24)
                    }
                }
                self.hiddenLinks
            }
            .navigationTitle("Demo Assets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", action: self.close)
                }
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        Text("Demo Assets").font(.headline)
                        DemoBadge(size: .small)
                    }
                }
            }
            .demoScreen()
        }
        .navigationViewStyle(.stack)
        .overlay {
            if let success = self.model.success {
                DemoSuccessOverlay(info: success) {
                    withAnimation(.easeOut(duration: 0.2)) {
                        self.model.success = nil
                    }
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .alert("Demo", isPresented: Binding(get: { self.model.errorMessage != nil }, set: { if !$0 { self.model.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(self.model.errorMessage ?? "")
        }
        .onAppear {
            if !self.didOpenInitial {
                self.didOpenInitial = true
                if self.initialSection != .hub {
                    DispatchQueue.main.async {
                        self.activeSection = self.initialSection
                    }
                }
            }
        }
    }

    private func section(for currency: DemoCurrency) -> DemoAssetsSection {
        switch currency {
        case .gram:
            return .gram
        case .ton:
            return .ton
        case .stars:
            return .stars
        }
    }

    private func link<Label: View>(_ section: DemoAssetsSection, @ViewBuilder label: () -> Label) -> some View {
        Button {
            DemoHaptics.tap()
            self.activeSection = section
        } label: {
            label()
                .contentShape(Rectangle())
        }
        .buttonStyle(DemoPressStyle())
    }

    /// Programmatic navigation that works on iOS 15 (one hidden link per section).
    private var hiddenLinks: some View {
        VStack {
            ForEach([DemoAssetsSection.nfts, .market, .gram, .ton, .stars, .gifts, .controlPanel], id: \.self) { section in
                NavigationLink(
                    destination: self.destination(section),
                    tag: section,
                    selection: self.$activeSection
                ) {
                    EmptyView()
                }
            }
        }
        .frame(width: 0, height: 0)
        .hidden()
    }

    @ViewBuilder
    private func destination(_ section: DemoAssetsSection) -> some View {
        switch section {
        case .hub:
            EmptyView()
        case .nfts:
            DemoNFTCollectionScreen(model: self.model)
        case .market:
            DemoMarketScreen(model: self.model)
        case .gram:
            DemoCurrencyScreen(model: self.model, currency: .gram)
        case .ton:
            DemoCurrencyScreen(model: self.model, currency: .ton)
        case .stars:
            DemoCurrencyScreen(model: self.model, currency: .stars)
        case .gifts:
            DemoGiftsScreen(model: self.model)
        case .controlPanel:
            DemoControlPanelScreen(model: self.model)
        }
    }

    private var portfolio: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Color(demoHex: 0x3A4BB8), Color(demoHex: 0x7B3FC4), Color(demoHex: 0xC2477A)], startPoint: .topLeading, endPoint: .bottomTrailing)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Demo portfolio")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white.opacity(0.85))
                    Spacer()
                    DemoBadge()
                }
                DemoCountingText(value: Double(self.model.state.portfolioUsdCents), format: { DemoAmount.formatUsdCents(Int64($0.rounded())) })
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .animation(.easeOut(duration: 0.9), value: self.model.state.portfolioUsdCents)
                Text("at your demo rates · not real money")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.75))
                HStack(spacing: 16) {
                    DemoHubStat(value: "\(self.model.state.nfts.count)", title: "NFTs")
                    DemoHubStat(value: "\(self.model.state.gifts.count)", title: "Gifts")
                    DemoHubStat(value: DemoFormat.amount(self.model.state.balance(.stars), .stars), title: "Stars")
                    DemoHubStat(value: DemoFormat.amount(self.model.state.balance(.ton), .ton, maxFraction: 1), title: "TON")
                }
                .padding(.top, 4)
            }
            .padding(18)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: Color(demoHex: 0x7B3FC4).opacity(0.35), radius: 18, y: 8)
    }

    private var modeToggle: some View {
        Toggle(isOn: Binding(get: { self.model.state.demoModeEnabled }, set: { self.model.setDemoMode($0) })) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Demo Mode").font(.body.weight(.semibold))
                Text(self.model.state.demoModeEnabled ? "On: demo assets can be added and changed" : "Off: demo assets are frozen")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .tint(DemoPalette.demoOrange)
        .padding(14)
        .demoGlass(cornerRadius: 18)
    }
}

private struct DemoHubStat: View {
    let value: String
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(self.value)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(self.title)
                .font(.caption2.weight(.medium))
                .opacity(0.8)
        }
        .foregroundColor(.white)
    }
}

private struct DemoHubTile: View {
    let title: String
    let subtitle: String
    let symbol: String
    let gradient: [Color]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: self.symbol)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 42, height: 42)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(LinearGradient(colors: self.gradient, startPoint: .topLeading, endPoint: .bottomTrailing)))
                Spacer()
                DemoBadge(size: .small)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(self.title)
                    .font(.headline)
                    .foregroundColor(.primary)
                Text(self.subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .demoCard(cornerRadius: 18)
    }
}
