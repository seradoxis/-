import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// The local demo market: fictional sellers and listings, simulated purchases paid with demo TON.
struct DemoMarketScreen: View {
    @ObservedObject var model: DemoAssetsModel
    @State private var search = ""
    @State private var sort: DemoMarketSort = .priceLowToHigh
    @State private var collection: String?
    @State private var segment = 0

    private let columns = [GridItem(.adaptive(minimum: 150, maximum: 220), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                DemoModeOffNotice(model: self.model)
                    .padding(.top, 34)
                Picker("", selection: self.$segment) {
                    Text("Catalog").tag(0)
                    Text("My Listings").tag(1)
                    Text("Deals").tag(2)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                switch self.segment {
                case 0:
                    self.catalog
                case 1:
                    self.myListings
                default:
                    self.deals
                }
            }
        }
        .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
        .searchable(text: self.$search, prompt: "Search demo NFTs")
        .navigationTitle("Demo Market")
        .navigationBarTitleDisplayMode(.inline)
        .demoScreen()
    }

    private var catalog: some View {
        let listings = DemoQueries.filterListings(self.model.state.listings.filter { !$0.isOwn }, search: self.search, collection: self.collection, sort: self.sort)
        return VStack(spacing: 0) {
            HStack {
                DemoCurrencyIcon(currency: .ton, size: 22)
                Text("Demo TON: \(DemoFormat.amount(self.model.state.balance(.ton), .ton))")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                Spacer()
                DemoBadge(size: .small)
            }
            .padding(12)
            .demoCard(cornerRadius: 14)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Menu {
                        Picker("Sort", selection: self.$sort) {
                            ForEach(DemoMarketSort.allCases, id: \.self) { sort in
                                Text(sort.title).tag(sort)
                            }
                        }
                    } label: {
                        DemoChip(title: self.sort.title, systemImage: "arrow.up.arrow.down", isActive: true)
                    }
                    Button {
                        self.collection = nil
                    } label: {
                        DemoChip(title: "All", systemImage: "square.grid.2x2", isActive: self.collection == nil)
                    }
                    ForEach(DemoCatalog.collections.map { $0.name }, id: \.self) { name in
                        Button {
                            DemoHaptics.selection()
                            self.collection = self.collection == name ? nil : name
                        } label: {
                            DemoChip(title: name, systemImage: "square.stack.3d.up", isActive: self.collection == name)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.top, 12)
            if listings.isEmpty {
                DemoEmptyState(symbol: "magnifyingglass", title: "No demo listings", subtitle: self.model.state.demoModeEnabled ? "Try another search, or create test listings in the control panel." : "Turn on Demo Mode to fill the demo market.")
            } else {
                LazyVGrid(columns: self.columns, spacing: 12) {
                    ForEach(listings) { listing in
                        NavigationLink(destination: DemoListingScreen(model: self.model, listingId: listing.id)) {
                            DemoNFTCard(nft: listing.nft, image: self.model.image(for: listing.nft.imageFileName), priceLabel: DemoFormat.amount(listing.price, .ton, maxFraction: 2))
                        }
                        .buttonStyle(DemoPressStyle())
                    }
                }
                .padding(16)
            }
        }
    }

    private var myListings: some View {
        let own = self.model.state.listings.filter { $0.isOwn }
        return VStack(spacing: 0) {
            if own.isEmpty {
                DemoEmptyState(symbol: "tag", title: "No demo listings of yours", subtitle: "Open one of your demo NFTs and tap List.")
            } else {
                VStack(spacing: 0) {
                    ForEach(own) { listing in
                        DemoOwnListingRow(model: self.model, listing: listing)
                        if listing.id != own.last?.id {
                            Divider().padding(.leading, 76)
                        }
                    }
                }
                .demoCard()
                .padding(16)
            }
        }
    }

    private var deals: some View {
        let deals = self.model.state.deals
        return VStack(spacing: 0) {
            if deals.isEmpty {
                DemoEmptyState(symbol: "arrow.left.arrow.right", title: "No demo deals yet", subtitle: "Simulated purchases and sales appear here.")
            } else {
                VStack(spacing: 0) {
                    ForEach(deals) { deal in
                        DemoDealRow(deal: deal)
                        if deal.id != deals.last?.id {
                            Divider().padding(.leading, 60)
                        }
                    }
                }
                .demoCard()
                .padding(16)
            }
        }
    }
}

private struct DemoOwnListingRow: View {
    @ObservedObject var model: DemoAssetsModel
    let listing: DemoListing
    @State private var showPrice = false

    var body: some View {
        HStack(spacing: 12) {
            DemoArtworkView(backdrop: self.listing.nft.backdrop, symbol: self.listing.nft.symbol, image: self.model.image(for: self.listing.nft.imageFileName), showsPattern: false)
                .frame(width: 50, height: 50)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(self.listing.nft.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                    DemoBadge(size: .small)
                }
                Text(DemoFormat.amountWithTicker(self.listing.price, .ton))
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Menu {
                Button("Change Price") { self.showPrice = true }
                Button("Remove Listing", role: .destructive) {
                    self.model.perform { try self.model.store.removeListing(id: self.listing.id) }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 20))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .sheet(isPresented: self.$showPrice) {
            DemoAmountSheet(title: "Demo price", currency: .ton, actionTitle: "Save") { price, _ in
                return self.model.attempt { try self.model.store.updateListingPrice(id: self.listing.id, price: price) }
            }
        }
    }
}

struct DemoDealRow: View {
    let deal: DemoDeal

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: self.symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.accentColor)
                .frame(width: 34, height: 34)
                .background(Circle().fill(Color.accentColor.opacity(0.12)))
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(self.title).font(.subheadline.weight(.semibold))
                    DemoBadge(size: .small)
                }
                Text("\(self.deal.nftTitle) · \(self.deal.counterpartyLabel)")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                Text(DemoFormat.date(self.deal.date))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Text(DemoFormat.amountWithTicker(self.deal.price, .ton))
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var title: String {
        switch self.deal.kind {
        case .boughtForSelf:
            return "Simulated purchase"
        case .boughtAndSentLocally:
            return "Simulated purchase + send"
        case .soldToSimulatedBuyer:
            return "Simulated sale"
        }
    }

    private var symbol: String {
        switch self.deal.kind {
        case .boughtForSelf:
            return "bag.fill"
        case .boughtAndSentLocally:
            return "paperplane.fill"
        case .soldToSimulatedBuyer:
            return "tag.fill"
        }
    }
}

/// One demo listing: the card, its seller, and the simulated purchase.
struct DemoListingScreen: View {
    @ObservedObject var model: DemoAssetsModel
    let listingId: UUID
    @State private var showBuy = false

    var body: some View {
        Group {
            if let listing = self.model.listing(id: self.listingId) {
                self.content(listing)
            } else {
                DemoEmptyState(symbol: "checkmark.seal", title: "No longer listed", subtitle: "This demo listing was bought or removed.")
                    .demoScreen()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ listing: DemoListing) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                DemoFlipCard(nft: listing.nft, image: self.model.image(for: listing.nft.imageFileName))
                    .frame(maxWidth: 320)
                    .padding(.horizontal, 36)
                    .padding(.top, 40)
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Demo price").font(.footnote).foregroundColor(.secondary)
                        HStack(spacing: 6) {
                            DemoCurrencyIcon(currency: .ton, size: 22)
                            Text(DemoFormat.amountWithTicker(listing.price, .ton))
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .monospacedDigit()
                        }
                    }
                    Spacer()
                    DemoBadge(size: .large)
                }
                .padding(16)
                .demoCard()
                .padding(.horizontal, 16)
                if let seller = self.model.state.seller(id: listing.sellerId) {
                    DemoSellerCard(seller: seller, listingCount: self.model.state.listings.filter { $0.sellerId == seller.id }.count)
                        .padding(.horizontal, 16)
                }
                VStack(spacing: 0) {
                    DemoDetailRow(title: "Collection", value: listing.nft.collection).padding(14)
                    Divider().padding(.leading, 14)
                    DemoDetailRow(title: "Model", value: listing.nft.model).padding(14)
                    Divider().padding(.leading, 14)
                    DemoDetailRow(title: "Backdrop", value: listing.nft.backdrop.name).padding(14)
                    Divider().padding(.leading, 14)
                    DemoDetailRow(title: "Listed", value: DemoFormat.relative(listing.listedAt)).padding(14)
                }
                .demoCard()
                .padding(.horizontal, 16)
                Button {
                    DemoHaptics.tap()
                    self.showBuy = true
                } label: {
                    HStack {
                        Image(systemName: "bag.fill")
                        Text("Simulate purchase")
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .foregroundColor(.white)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(DemoPalette.ton))
                }
                .buttonStyle(DemoPressStyle())
                .disabled(!self.model.state.demoModeEnabled)
                .padding(.horizontal, 16)
                Text("Paid with demo TON from your local demo balance. No real payment or transfer is made.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
                    .padding(.bottom, 30)
            }
        }
        .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(listing.nft.title)
        .demoScreen()
        .sheet(isPresented: self.$showBuy) {
            DemoPurchaseSheet(model: self.model, listing: listing)
        }
    }
}

struct DemoSellerCard: View {
    let seller: DemoSeller
    let listingCount: Int

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color(demoHex: self.seller.avatarColor))
                Text(String(self.seller.displayName.prefix(1)))
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
            }
            .frame(width: 46, height: 46)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(self.seller.displayName).font(.headline)
                    Text("DEMO SELLER")
                        .font(.system(size: 9, weight: .heavy))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(DemoPalette.demoOrange.opacity(0.2)))
                        .foregroundColor(DemoPalette.demoOrange)
                }
                Text("\(self.seller.handle) · fictional")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                HStack(spacing: 10) {
                    Label(String(format: "%.1f", self.seller.rating), systemImage: "star.fill")
                    Label("\(self.seller.completedSales) demo sales", systemImage: "bag")
                    Label("\(self.listingCount) listed", systemImage: "tag")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .demoCard()
    }
}

/// Choose: keep the NFT, or simulate sending it to @username.
struct DemoPurchaseSheet: View {
    @ObservedObject var model: DemoAssetsModel
    let listing: DemoListing
    @Environment(\.presentationMode) private var presentationMode
    @State private var sendToSomeone = false
    @State private var recipient = ""
    @State private var failure: String?

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack(spacing: 12) {
                        DemoArtworkView(backdrop: self.listing.nft.backdrop, symbol: self.listing.nft.symbol, image: self.model.image(for: self.listing.nft.imageFileName), showsPattern: false)
                            .frame(width: 56, height: 56)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading) {
                            Text(self.listing.nft.title).font(.headline)
                            Text(DemoFormat.amountWithTicker(self.listing.price, .ton) + " (demo)")
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        DemoBadge()
                    }
                }
                Section(header: Text("Recipient")) {
                    Toggle("Simulate sending to a username", isOn: self.$sendToSomeone)
                    if self.sendToSomeone {
                        HStack {
                            Text("@").foregroundColor(.secondary)
                            TextField("username", text: self.$recipient)
                                .textInputAutocapitalization(.never)
                                .disableAutocorrection(true)
                        }
                    }
                }
                Section(header: Text("Demo balance")) {
                    DemoDetailRow(title: "Demo TON now", value: DemoFormat.amountWithTicker(self.model.state.balance(.ton), .ton))
                    DemoDetailRow(title: "After", value: DemoFormat.amountWithTicker(self.model.state.balance(.ton) - self.listing.price, .ton))
                }
                Section {
                    DemoLocalOnlyNote()
                        .listRowInsets(EdgeInsets())
                }
                if let failure = self.failure {
                    Section {
                        Text(failure).foregroundColor(DemoPalette.danger)
                    }
                }
            }
            .navigationTitle("Simulated purchase")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { self.presentationMode.wrappedValue.dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Simulate") { self.buy() }
                }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            self.recipient = self.model.state.lastRecipient ?? ""
        }
    }

    private func buy() {
        var outcome: DemoAssetsStore.PurchaseOutcome?
        let listing = self.listing
        self.failure = self.model.attempt {
            outcome = try self.model.store.simulatePurchase(listingId: listing.id, recipientUsername: self.sendToSomeone ? self.recipient : nil)
        }
        guard self.failure == nil, let outcome else {
            return
        }
        self.presentationMode.wrappedValue.dismiss()
        let accent = Color(demoHex: listing.nft.backdrop.centerColor)
        switch outcome {
        case let .addedToCollection(nft):
            self.model.showSuccess(symbol: nft.symbol, title: "Added to your demo collection", subtitle: "\(nft.title) · \(DemoFormat.amountWithTicker(listing.price, .ton)) of demo TON spent.", accent: accent, localOnly: true)
        case let .sentLocally(nft, username):
            self.model.showSuccess(symbol: nft.symbol, title: "Simulated send to @\(username)", subtitle: "\(nft.title) was bought with demo TON and the send was recorded locally.", accent: accent, localOnly: true)
        }
    }
}
