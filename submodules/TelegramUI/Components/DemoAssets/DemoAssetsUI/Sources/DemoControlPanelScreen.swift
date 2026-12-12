import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// The control panel for local demo data. It changes only this device's demo store; it cannot reach any real
/// account, balance or other user.
struct DemoControlPanelScreen: View {
    @ObservedObject var model: DemoAssetsModel

    private enum SheetKind: Identifiable {
        case credit(DemoCurrency)
        case setBalance(DemoCurrency)
        case createNFT
        case editNFT(DemoNFT)
        case sendNFT(DemoNFT)
        case giftEdit(DemoGift)
        case testListing
        case listingPrice(DemoListing)
        case simulatePurchase(DemoListing)
        case rates

        var id: String {
            switch self {
            case let .credit(currency):
                return "credit-\(currency.rawValue)"
            case let .setBalance(currency):
                return "set-\(currency.rawValue)"
            case .createNFT:
                return "create-nft"
            case let .editNFT(nft):
                return "edit-\(nft.id)"
            case let .sendNFT(nft):
                return "send-\(nft.id)"
            case let .giftEdit(gift):
                return "gift-\(gift.id)"
            case .testListing:
                return "test-listing"
            case let .listingPrice(listing):
                return "price-\(listing.id)"
            case let .simulatePurchase(listing):
                return "buy-\(listing.id)"
            case .rates:
                return "rates"
            }
        }
    }

    @State private var sheet: SheetKind?
    @State private var confirmErase = false
    @State private var confirmRegenerate = false

    var body: some View {
        List {
            Section(footer: Text("Demo Mode lets you add and change local demo assets. Everything stays on this device and is always marked DEMO. Turning it off keeps your demo data but freezes it.")) {
                Toggle(isOn: Binding(get: { self.model.state.demoModeEnabled }, set: { self.model.setDemoMode($0) })) {
                    HStack {
                        Image(systemName: "wand.and.stars")
                            .foregroundColor(DemoPalette.demoOrange)
                        Text("Demo Mode")
                        DemoBadge(size: .small)
                    }
                }
            }

            Group {
                self.nftSection
                self.balanceSection(.gram)
                self.balanceSection(.ton)
                self.balanceSection(.stars)
                self.giftsSection
                self.marketSection
            }
            .disabled(!self.model.state.demoModeEnabled)

            Section(header: Text("Demo rates"), footer: Text("Used only to show approximate demo values. Never fetched from or sent to any service.")) {
                DemoDetailRow(title: "1 Gram", value: DemoAmount.formatUsdCents(self.model.state.rates.gramUsdCents))
                DemoDetailRow(title: "1 TON", value: DemoAmount.formatUsdCents(self.model.state.rates.tonUsdCents))
                DemoDetailRow(title: "1 Star", value: DemoFormat.amountWithTicker(self.model.state.rates.tonNanoPerStar, .ton))
                Button("Edit Demo Rates…") { self.sheet = .rates }
                    .disabled(!self.model.state.demoModeEnabled)
            }

            Section(footer: Text("Deletes every demo asset, listing and operation for this account from this device. Real Telegram data is not affected.")) {
                Button("Erase All Demo Data", role: .destructive) {
                    self.confirmErase = true
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Control Panel")
        .navigationBarTitleDisplayMode(.inline)
        .demoScreen()
        .sheet(item: self.$sheet) { kind in
            self.sheetView(kind)
        }
        .alert("Erase all demo data?", isPresented: self.$confirmErase) {
            Button("Erase", role: .destructive) {
                self.model.store.eraseAllDemoData()
                DemoHaptics.success()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Demo NFTs, gifts, balances, listings and history are deleted from this device.")
        }
        .alert("Regenerate the demo market?", isPresented: self.$confirmRegenerate) {
            Button("Regenerate") {
                self.model.store.seedMarket()
                DemoHaptics.success()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Fictional sellers and their listings are replaced. Your own listings stay.")
        }
    }

    // MARK: NFT CONTROL

    private var nftSection: some View {
        Section(header: Text("NFT Control")) {
            Button {
                self.sheet = .createNFT
            } label: {
                Label("Add NFT…", systemImage: "plus.square.on.square")
            }
            Menu {
                ForEach(DemoCatalog.collections.map { $0.name }, id: \.self) { name in
                    Button(name) {
                        self.addRandom(collection: name)
                    }
                }
            } label: {
                Label("Add Random NFT to Collection", systemImage: "dice")
            }
            if self.model.state.nfts.isEmpty {
                Text("No demo NFTs").foregroundColor(.secondary)
            }
            ForEach(self.model.state.nfts.prefix(30)) { nft in
                HStack(spacing: 10) {
                    DemoArtworkView(backdrop: nft.backdrop, symbol: nft.symbol, image: self.model.image(for: nft.imageFileName), showsPattern: false)
                        .frame(width: 34, height: 34)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(nft.title).lineLimit(1)
                        Text("\(nft.collection) · \(nft.rarity.displayName)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Menu {
                        Button("Edit Name, Rarity, Collection…") { self.sheet = .editNFT(nft) }
                        Menu("Set Rarity") {
                            ForEach(DemoRarity.allCases, id: \.self) { rarity in
                                Button(rarity.displayName) {
                                    self.model.perform { try self.model.store.updateNFT(id: nft.id) { $0.rarity = rarity } }
                                }
                            }
                        }
                        Menu("Move to Collection") {
                            ForEach(DemoCatalog.collections.map { $0.name } + ["My Test Collection"], id: \.self) { name in
                                Button(name) {
                                    self.model.perform { try self.model.store.updateNFT(id: nft.id) { $0.collection = name } }
                                }
                            }
                        }
                        Button("Simulate Send to Username…") { self.sheet = .sendNFT(nft) }
                        Button("Delete", role: .destructive) {
                            self.model.perform { try self.model.store.removeNFT(id: nft.id) }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            if self.model.state.nfts.count > 30 {
                Text("Showing 30 of \(self.model.state.nfts.count). Open Demo NFTs for all.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func addRandom(collection: String) {
        var added: DemoNFT?
        if self.model.perform({ added = try self.model.store.addRandomNFT(collectionName: collection) }), let added {
            self.model.showSuccess(symbol: added.symbol, title: "Demo NFT added", subtitle: "\(added.title) · \(added.rarity.displayName)", accent: Color(demoHex: added.backdrop.centerColor), localOnly: false)
        }
    }

    // MARK: GRAM / TON / STARS CONTROL

    private func balanceSection(_ currency: DemoCurrency) -> some View {
        Section(header: Text("\(currency.displayName) Control")) {
            HStack {
                DemoCurrencyIcon(currency: currency, size: 28)
                Text("Demo balance")
                Spacer()
                Text(DemoFormat.amountWithTicker(self.model.state.balance(currency), currency))
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
            }
            Button {
                self.sheet = .credit(currency)
            } label: {
                Label("Add Demo \(currency.displayName)…", systemImage: "plus.circle")
            }
            Button {
                self.sheet = .setBalance(currency)
            } label: {
                Label("Set Exact Balance…", systemImage: "slider.horizontal.3")
            }
            Button(role: .destructive) {
                self.model.perform { try self.model.store.resetBalance(currency) }
            } label: {
                Label("Reset to Zero", systemImage: "arrow.counterclockwise")
            }
        }
    }

    // MARK: GIFTS CONTROL

    private var giftsSection: some View {
        Section(header: Text("Gifts Control")) {
            Menu {
                ForEach(DemoCatalog.giftTemplates) { template in
                    Button("\(template.symbol) \(template.title) · \(template.rarity.displayName)") {
                        if self.model.perform({ _ = try self.model.store.addGift(template: template) }) {
                            self.model.showSuccess(symbol: template.symbol, title: "Demo gift added", subtitle: "\(template.title) was put into your local demo gifts.", accent: Color(demoHex: template.backdrop.centerColor), localOnly: false)
                        }
                    }
                }
            } label: {
                Label("Add Gift to Collection", systemImage: "gift")
            }
            if self.model.state.gifts.isEmpty {
                Text("No demo gifts").foregroundColor(.secondary)
            }
            ForEach(self.model.state.gifts.prefix(30)) { gift in
                HStack {
                    Text(gift.symbol)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(gift.title)
                        Text("\(gift.rarity.displayName) · \(gift.starValue) ⭐️\(gift.isCollectible ? " · collectible" : "")")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Menu {
                        Button("Edit Parameters…") { self.sheet = .giftEdit(gift) }
                        Button("Delete", role: .destructive) {
                            self.model.perform { try self.model.store.removeGift(id: gift.id) }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }

    // MARK: MARKET CONTROL

    private var marketSection: some View {
        Section(header: Text("Market Control"), footer: Text("Listings belong to fictional demo sellers. Simulated purchases spend demo TON only.")) {
            Button {
                self.sheet = .testListing
            } label: {
                Label("Create Test Listing…", systemImage: "tag")
            }
            Button {
                self.confirmRegenerate = true
            } label: {
                Label("Regenerate Demo Market", systemImage: "arrow.triangle.2.circlepath")
            }
            ForEach(self.model.state.listings.prefix(25)) { listing in
                HStack {
                    Text(listing.nft.symbol)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(listing.nft.title).lineLimit(1)
                        Text("\(DemoFormat.amountWithTicker(listing.price, .ton)) · \(listing.isOwn ? "your listing" : (self.model.state.seller(id: listing.sellerId)?.displayName ?? "demo seller"))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Menu {
                        Button("Change Price…") { self.sheet = .listingPrice(listing) }
                        if listing.isOwn {
                            Button("Simulate Sale to Demo Buyer") {
                                if self.model.perform({ try self.model.store.simulateSaleOfOwnListing(id: listing.id) }) {
                                    self.model.showSuccess(symbol: listing.nft.symbol, title: "Simulated sale", subtitle: "+\(DemoFormat.amountWithTicker(listing.price, .ton)) demo TON from a fictional buyer.", accent: DemoPalette.ton, localOnly: true)
                                }
                            }
                        } else {
                            Button("Simulate Purchase…") { self.sheet = .simulatePurchase(listing) }
                        }
                        Button("Delete Listing", role: .destructive) {
                            self.model.perform { try self.model.store.removeListing(id: listing.id) }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }

    // MARK: Sheets

    @ViewBuilder
    private func sheetView(_ kind: SheetKind) -> some View {
        switch kind {
        case let .credit(currency):
            DemoAmountSheet(title: "Add demo \(currency.displayName)", currency: currency, actionTitle: "Add") { amount, _ in
                return self.model.attempt { try self.model.store.credit(currency, amount: amount, note: "Control panel") }
            }
        case let .setBalance(currency):
            DemoAmountSheet(title: "Set demo \(currency.displayName)", currency: currency, actionTitle: "Set") { amount, _ in
                return self.model.attempt { try self.model.store.setBalance(currency, to: amount) }
            }
        case .createNFT:
            DemoNFTEditorSheet(model: self.model, mode: .create)
        case let .editNFT(nft):
            DemoNFTEditorSheet(model: self.model, mode: .edit(nft))
        case let .sendNFT(nft):
            DemoRecipientSheet(title: "Simulated send", itemDescription: nft.title, initialRecipient: self.model.state.lastRecipient ?? "") { recipient in
                return self.model.attempt { try self.model.store.simulateSendNFT(id: nft.id, toUsername: recipient) }
            }
        case let .giftEdit(gift):
            DemoGiftEditorSheet(model: self.model, gift: gift)
        case .testListing:
            DemoTestListingSheet(model: self.model)
        case let .listingPrice(listing):
            DemoAmountSheet(title: "Demo price", currency: .ton, actionTitle: "Save", presets: [listing.price]) { price, _ in
                return self.model.attempt { try self.model.store.updateListingPrice(id: listing.id, price: price) }
            }
        case let .simulatePurchase(listing):
            DemoPurchaseSheet(model: self.model, listing: listing)
        case .rates:
            DemoRatesSheet(model: self.model)
        }
    }
}

struct DemoGiftEditorSheet: View {
    @ObservedObject var model: DemoAssetsModel
    let gift: DemoGift
    @Environment(\.presentationMode) private var presentationMode
    @State private var title = ""
    @State private var rarity: DemoRarity = .common
    @State private var collectible = false
    @State private var value = ""
    @State private var note = ""
    @State private var opened = false
    @State private var failure: String?

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Gift")) {
                    TextField("Title", text: self.$title)
                    Picker("Rarity", selection: self.$rarity) {
                        ForEach(DemoRarity.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    Toggle("Collectible", isOn: self.$collectible)
                    Toggle("Opened", isOn: self.$opened)
                    HStack {
                        Text("Demo value")
                        TextField("0", text: self.$value)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                        Text("⭐️")
                    }
                    TextField("Note", text: self.$note)
                }
                if let failure = self.failure {
                    Section { Text(failure).foregroundColor(DemoPalette.danger) }
                }
            }
            .navigationTitle("Edit Demo Gift")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { self.presentationMode.wrappedValue.dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { self.save() }
                }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            self.title = self.gift.title
            self.rarity = self.gift.rarity
            self.collectible = self.gift.isCollectible
            self.value = String(self.gift.starValue)
            self.note = self.gift.note
            self.opened = self.gift.isOpened
        }
    }

    private func save() {
        guard let stars = DemoAmount.parse(self.value.isEmpty ? "0" : self.value, currency: .stars) else {
            self.failure = "Enter a whole number of demo Stars."
            return
        }
        self.failure = self.model.attempt {
            try self.model.store.updateGift(id: self.gift.id) { gift in
                gift.title = self.title
                gift.rarity = self.rarity
                gift.isCollectible = self.collectible
                gift.starValue = stars
                gift.note = self.note
                gift.isOpened = self.opened
            }
        }
        if self.failure == nil {
            self.presentationMode.wrappedValue.dismiss()
        }
    }
}

struct DemoTestListingSheet: View {
    @ObservedObject var model: DemoAssetsModel
    @Environment(\.presentationMode) private var presentationMode
    @State private var collectionIndex = 0
    @State private var rarity: DemoRarity = .rare
    @State private var price = "10"
    @State private var failure: String?

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Test listing")) {
                    Picker("Collection", selection: self.$collectionIndex) {
                        ForEach(DemoCatalog.collections.indices, id: \.self) { index in
                            Text(DemoCatalog.collections[index].name).tag(index)
                        }
                    }
                    Picker("Rarity", selection: self.$rarity) {
                        ForEach(DemoRarity.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    HStack {
                        Text("Demo price")
                        TextField("10", text: self.$price)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                        Text("TON").foregroundColor(.secondary)
                    }
                }
                Section {
                    Text("The listing gets a fictional demo seller and appears in the demo market catalog.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                if let failure = self.failure {
                    Section { Text(failure).foregroundColor(DemoPalette.danger) }
                }
            }
            .navigationTitle("Create Test Listing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { self.presentationMode.wrappedValue.dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { self.create() }
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private func create() {
        guard let price = DemoAmount.parse(self.price, currency: .ton), price > 0 else {
            self.failure = "Enter a demo price in TON."
            return
        }
        var generator = SystemRandomNumberGenerator()
        var draft = DemoCatalog.randomDraft(using: &generator, collectionName: DemoCatalog.collections[self.collectionIndex].name)
        draft.rarity = self.rarity
        self.failure = self.model.attempt { _ = try self.model.store.createTestListing(draft: draft, price: price) }
        if self.failure == nil {
            DemoHaptics.success()
            self.presentationMode.wrappedValue.dismiss()
        }
    }
}

struct DemoRatesSheet: View {
    @ObservedObject var model: DemoAssetsModel
    @Environment(\.presentationMode) private var presentationMode
    @State private var gram = ""
    @State private var ton = ""
    @State private var star = ""
    @State private var failure: String?

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("USD per unit (demo)")) {
                    HStack { Text("1 Gram, $"); TextField("0.12", text: self.$gram).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                    HStack { Text("1 TON, $"); TextField("3.20", text: self.$ton).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                }
                Section(header: Text("Simulated Stars price")) {
                    HStack { Text("1 Star, TON"); TextField("0.004", text: self.$star).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                }
                if let failure = self.failure {
                    Section { Text(failure).foregroundColor(DemoPalette.danger) }
                }
            }
            .navigationTitle("Demo Rates")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { self.presentationMode.wrappedValue.dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { self.save() }
                }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            let rates = self.model.state.rates
            self.gram = Self.centsText(rates.gramUsdCents)
            self.ton = Self.centsText(rates.tonUsdCents)
            self.star = DemoAmount.format(rates.tonNanoPerStar, currency: .ton, groupingSeparator: "")
        }
    }

    private static func centsText(_ cents: Int64) -> String {
        return "\(cents / 100).\(cents % 100 < 10 ? "0" : "")\(cents % 100)"
    }

    /// Dollars with up to two decimals, as cents, reusing the Stars parser for the whole part.
    private static func parseCents(_ text: String) -> Int64? {
        let normalized = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        let parts = normalized.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= 2, let whole = DemoAmount.parse(parts[0].isEmpty ? "0" : String(parts[0]), currency: .stars) else {
            return nil
        }
        var fraction: Int64 = 0
        if parts.count == 2 {
            let digits = String(parts[1])
            guard digits.count <= 2, digits.allSatisfy({ $0.isNumber }) else {
                return nil
            }
            fraction = Int64(digits.isEmpty ? "0" : (digits.count == 1 ? digits + "0" : digits)) ?? 0
        }
        return whole * 100 + fraction
    }

    private func save() {
        guard let gram = Self.parseCents(self.gram), let ton = Self.parseCents(self.ton), let star = DemoAmount.parse(self.star, currency: .ton), star > 0 else {
            self.failure = "Check the values."
            return
        }
        self.failure = self.model.attempt { try self.model.store.setRates(DemoRates(gramUsdCents: gram, tonUsdCents: ton, tonNanoPerStar: star)) }
        if self.failure == nil {
            self.presentationMode.wrappedValue.dismiss()
        }
    }
}
