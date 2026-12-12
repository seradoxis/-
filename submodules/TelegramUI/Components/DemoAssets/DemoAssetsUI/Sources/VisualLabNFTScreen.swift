import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// Collectibles made from Telegram's upgradable gifts (real models, symbols and backdrops), local only.
struct VisualLabNFTScreen: View {
    @ObservedObject var model: VisualLabModel

    @State private var tab = 0
    @State private var composing: VisualLabCatalogGift?
    @State private var selected: DemoNativeGift?

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    private var upgradable: [VisualLabCatalogGift] {
        return self.model.catalog.filter { $0.isUpgradable }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker("", selection: self.$tab) {
                    Text("My NFT (\(self.model.ownCollectibles.count))").tag(0)
                    Text("Add NFT").tag(1)
                }
                .pickerStyle(.segmented)

                if self.tab == 0 {
                    if self.model.ownCollectibles.isEmpty {
                        DemoEmptyState(symbol: "sparkles", title: "No demo NFT yet", subtitle: "Open Add NFT, pick a gift, then its model, backdrop, symbol and number.")
                        VisualLabPrimaryButton(title: "Add NFT", symbol: "plus") {
                            withAnimation {
                                self.tab = 1
                            }
                        }
                    } else {
                        LazyVGrid(columns: self.columns, spacing: 14) {
                            ForEach(self.model.ownCollectibles) { entry in
                                Button(action: {
                                    DemoHaptics.tap()
                                    self.selected = entry
                                }) {
                                    VisualLabGiftTile(environment: self.model.environment, entry: entry, title: self.model.title(for: entry), caption: self.caption(for: entry))
                                }
                                .buttonStyle(VisualLabPressStyle())
                            }
                        }
                    }
                } else {
                    VisualLabSectionTitle(title: "Step 1 · Pick a gift")
                    if !self.model.catalogLoaded {
                        ProgressView().frame(maxWidth: .infinity).padding(40)
                    } else if self.upgradable.isEmpty {
                        DemoEmptyState(symbol: "sparkles", title: "No collections loaded", subtitle: "Open Telegram's gift shop once so its catalog is on this device, then come back.")
                    } else {
                        LazyVGrid(columns: self.columns, spacing: 14) {
                            ForEach(self.upgradable) { gift in
                                Button(action: {
                                    DemoHaptics.tap()
                                    self.composing = gift
                                }) {
                                    // The plain gift: its collectible look is picked in the next steps.
                                    VisualLabGiftTile(environment: self.model.environment, entry: self.model.previewEntry(catalogGiftId: gift.id), title: gift.displayTitle, caption: "Build NFT")
                                }
                                .buttonStyle(VisualLabPressStyle())
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .visualLabBackground()
        .navigationTitle("NFT")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: self.$composing) { gift in
            VisualLabNFTBuilderSheet(model: self.model, gift: gift, upgrading: nil, onDone: { _ in
                self.composing = nil
                self.tab = 0
            })
        }
        .sheet(item: self.$selected) { entry in
            VisualLabNFTDetailSheet(model: self.model, entry: entry)
        }
    }

    private func caption(for entry: DemoNativeGift) -> String {
        if let price = entry.salePrice {
            return "For sale · \(VisualLabFormat.stars(price))"
        }
        return entry.visualValue.map { VisualLabFormat.stars($0) } ?? "Collectible"
    }
}

/// Shows a collectible's attributes, with their rarity.
struct VisualLabAttributesCard: View {
    let attributes: [VisualLabAttribute]
    let isLoading: Bool

    var body: some View {
        VStack(spacing: 0) {
            if self.isLoading {
                ProgressView().frame(maxWidth: .infinity).padding(16)
            } else if self.attributes.isEmpty {
                Text("Telegram has not sent this collection's models yet. Try again in a moment.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .padding(14)
            } else {
                ForEach(Array(self.attributes.enumerated()), id: \.offset) { index, attribute in
                    if index > 0 {
                        Divider()
                    }
                    VisualLabInfoRow(title: attribute.kind.rawValue, value: attribute.name, detail: attribute.rarityText)
                }
            }
        }
        .padding(.horizontal, 14)
        .demoCard(cornerRadius: 16)
    }
}

/// The big header as in Telegram's own gift screen, with the DEMO mark on it and under it.
struct VisualLabGiftHeader: View {
    let environment: VisualLabEnvironment
    let entry: DemoNativeGift
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(spacing: 10) {
            VisualLabArtwork(environment: self.environment, entry: self.entry, isHeader: true)
                .frame(height: 250)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay(alignment: .topLeading) {
                    DemoBadge(size: .small)
                        .padding(12)
                }
            Text(self.title)
                .font(.system(size: 24, weight: .bold))
                .multilineTextAlignment(.center)
            if let subtitle = self.subtitle {
                Text(subtitle)
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            VisualLabLocalLine()
        }
    }
}

/// One selectable attribute (name and rarity).
private struct VisualLabAttributeChip: View {
    let attribute: VisualLabAttribute
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: {
            DemoHaptics.selection()
            self.action()
        }) {
            VStack(spacing: 3) {
                Text(self.attribute.name)
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(self.attribute.rarityText.isEmpty ? " " : self.attribute.rarityText)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(self.isSelected ? Color.white.opacity(0.85) : .secondary)
            }
            .foregroundColor(self.isSelected ? .white : .primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .padding(.horizontal, 6)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(self.isSelected ? Color.accentColor : Color(UIColor.tertiarySystemFill)))
        }
        .buttonStyle(VisualLabPressStyle())
    }
}

/// NFT builder: gift → model → backdrop → symbol → number. The preview, the saved item and the profile tile all use
/// exactly the picked attributes. Also used for a free local upgrade of a demo gift (`upgrading`).
struct VisualLabNFTBuilderSheet: View {
    @ObservedObject var model: VisualLabModel
    let gift: VisualLabCatalogGift
    let upgrading: DemoNativeGift?
    let onDone: (DemoNativeGift?) -> Void

    @State private var seed: UInt64 = UInt64.random(in: 0 ... UInt64.max)
    @State private var all: [VisualLabAttribute] = []
    @State private var isLoading = true
    @State private var look = VisualLabLook()
    @State private var kind: VisualLabAttribute.Kind = .model
    @State private var numberText = ""
    @State private var valueText = ""
    @State private var listForSale = false
    @State private var priceText = ""

    private let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

    private var number: Int32 {
        if let value = Int32(self.numberText.filter { $0.isNumber }), value > 0 {
            return value
        }
        return self.model.gifts.nextNumber(catalogGiftId: self.gift.id)
    }

    private var entry: DemoNativeGift {
        return self.model.previewEntry(catalogGiftId: self.gift.id, unique: true, seed: self.seed, number: self.number, look: self.look)
    }

    private func options(_ kind: VisualLabAttribute.Kind) -> [VisualLabAttribute] {
        return self.all.filter { $0.kind == kind }
    }

    private func selectedName(_ kind: VisualLabAttribute.Kind) -> String? {
        switch kind {
        case .model:
            return self.look.model
        case .pattern:
            return self.look.symbol
        case .backdrop:
            return self.look.backdrop
        }
    }

    private func select(_ attribute: VisualLabAttribute) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            switch attribute.kind {
            case .model:
                self.look.model = attribute.name
            case .pattern:
                self.look.symbol = attribute.name
            case .backdrop:
                self.look.backdrop = attribute.name
            }
        }
    }

    private func randomize() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            self.seed = UInt64.random(in: 0 ... UInt64.max)
            self.look = VisualLabLook(
                model: self.options(.model).randomElement()?.name,
                symbol: self.options(.pattern).randomElement()?.name,
                backdrop: self.options(.backdrop).randomElement()?.name
            )
        }
    }

    private var stepTitle: String {
        switch self.kind {
        case .model:
            return "Step 2 · Model"
        case .backdrop:
            return "Step 3 · Backdrop"
        case .pattern:
            return "Step 4 · Symbol"
        }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    VisualLabGiftHeader(environment: self.model.environment, entry: self.entry, title: "\(self.gift.displayTitle) #\(self.number)", subtitle: self.upgrading == nil ? "Collectible" : "Upgrade preview")
                        .id(self.look)

                    if self.isLoading {
                        ProgressView().frame(maxWidth: .infinity).padding(20)
                    } else if self.all.isEmpty {
                        Text("Telegram has not sent this collection's models yet. Check your connection and open this again.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    } else {
                        Picker("", selection: self.$kind) {
                            Text("Model").tag(VisualLabAttribute.Kind.model)
                            Text("Backdrop").tag(VisualLabAttribute.Kind.backdrop)
                            Text("Symbol").tag(VisualLabAttribute.Kind.pattern)
                        }
                        .pickerStyle(.segmented)

                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(self.stepTitle)
                                    .font(.system(size: 15, weight: .semibold))
                                Spacer()
                                Button(action: self.randomize) {
                                    Label("Random", systemImage: "shuffle")
                                        .font(.system(size: 14, weight: .semibold))
                                }
                            }
                            LazyVGrid(columns: self.columns, spacing: 8) {
                                ForEach(self.options(self.kind), id: \.self) { attribute in
                                    VisualLabAttributeChip(attribute: attribute, isSelected: self.selectedName(self.kind) == attribute.name) {
                                        self.select(attribute)
                                    }
                                }
                            }
                        }
                        .padding(14)
                        .demoCard(cornerRadius: 16)
                    }

                    VStack(spacing: 0) {
                        HStack {
                            Text("Step 5 · Number")
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("#")
                                .foregroundColor(.secondary)
                            TextField("\(self.model.gifts.nextNumber(catalogGiftId: self.gift.id))", text: self.$numberText)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: 110)
                        }
                        .padding(.vertical, 10)
                        if self.upgrading == nil {
                            Divider()
                            HStack {
                                Text("Visual value")
                                    .foregroundColor(.secondary)
                                Spacer()
                                TextField("⭐️ optional", text: self.$valueText)
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.trailing)
                                    .frame(maxWidth: 140)
                            }
                            .padding(.vertical, 10)
                            Divider()
                            Toggle("List for sale (only me)", isOn: self.$listForSale.animation())
                                .padding(.vertical, 8)
                            if self.listForSale {
                                Divider()
                                HStack {
                                    Text("Price")
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    TextField("⭐️ 0", text: self.$priceText)
                                        .keyboardType(.numberPad)
                                        .multilineTextAlignment(.trailing)
                                        .frame(maxWidth: 140)
                                }
                                .padding(.vertical, 10)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .demoCard(cornerRadius: 16)

                    VisualLabPrimaryButton(title: self.upgrading == nil ? "Add to My Profile" : "Upgrade (DEMO)", symbol: "sparkles", isEnabled: !self.isLoading) {
                        self.commit()
                    }
                    Text("A local visual item with a DEMO mark, shown only on this device. It is not an on-chain NFT, nothing is bought and nothing changes on Telegram.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(16)
            }
            .visualLabBackground()
            .navigationTitle(self.upgrading == nil ? "Build NFT" : "Upgrade")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        self.onDone(nil)
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            guard self.isLoading else {
                return
            }
            self.model.environment.loadAllAttributes(catalogGiftId: self.gift.id) { attributes in
                self.all = attributes
                self.randomize()
                withAnimation(.easeInOut(duration: 0.2)) {
                    self.isLoading = false
                }
            }
        }
    }

    private func commit() {
        let look = self.all.isEmpty ? VisualLabLook() : self.look
        if let upgrading = self.upgrading {
            self.onDone(self.model.upgradeGift(upgrading, seed: self.seed, look: look, number: self.number))
        } else {
            let value = DemoAmount.parse(self.valueText, currency: .stars)
            let price = self.listForSale ? DemoAmount.parse(self.priceText, currency: .stars) : nil
            self.model.addCollectible(self.gift, seed: self.seed, look: look, number: self.number, visualValue: (value ?? 0) > 0 ? value : nil, salePrice: (price ?? 0) > 0 ? price : nil)
            self.onDone(nil)
        }
    }
}

/// One of the user's demo collectibles: Telegram-style header, attributes, sale listing, visual value, Remove.
struct VisualLabNFTDetailSheet: View {
    @ObservedObject var model: VisualLabModel
    let fallback: DemoNativeGift
    /// Set when shown outside Visual Lab (from a profile's Gifts tab).
    var onClose: (() -> Void)?
    @Environment(\.presentationMode) private var presentationMode

    init(model: VisualLabModel, entry: DemoNativeGift, onClose: (() -> Void)? = nil) {
        self.model = model
        self.fallback = entry
        self.onClose = onClose
    }

    /// The live entry, so a new price or value shows at once.
    private var entry: DemoNativeGift {
        return self.model.ownGifts.first(where: { $0.id == self.fallback.id }) ?? self.model.gifts.gift(id: self.fallback.id) ?? self.fallback
    }

    private func close() {
        if let onClose = self.onClose {
            onClose()
        } else {
            self.presentationMode.wrappedValue.dismiss()
        }
    }

    @State private var attributes: [VisualLabAttribute] = []
    @State private var isLoading = true
    @State private var valueText = ""
    @State private var priceText = ""
    @State private var confirmRemove = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    VisualLabGiftHeader(environment: self.model.environment, entry: self.entry, title: self.model.title(for: self.entry), subtitle: self.entry.salePrice.map { "For sale · \(VisualLabFormat.stars($0)) · only you see this" })

                    VisualLabAttributesCard(attributes: self.attributes, isLoading: self.isLoading)

                    VStack(spacing: 0) {
                        VisualLabInfoRow(title: "Collection", value: self.model.catalogGift(id: self.entry.catalogGiftId)?.displayTitle ?? "Gift")
                        Divider()
                        VisualLabInfoRow(title: "Number", value: "#\(self.entry.number)")
                        Divider()
                        VisualLabInfoRow(title: "Rarity", value: self.rarityLabel)
                        Divider()
                        VisualLabInfoRow(title: "Added", value: DemoFormat.date(self.entry.date))
                    }
                    .padding(.horizontal, 14)
                    .demoCard(cornerRadius: 16)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(self.entry.salePrice == nil ? "Sell (only on this device)" : "On sale (only on this device)")
                            .font(.system(size: 15, weight: .semibold))
                        HStack {
                            Text("Price")
                                .foregroundColor(.secondary)
                            Spacer()
                            TextField("⭐️ 0", text: self.$priceText)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: 140)
                        }
                        HStack(spacing: 10) {
                            VisualLabSecondaryButton(title: self.entry.salePrice == nil ? "List for Sale" : "Update Price", symbol: "tag") {
                                let price = DemoAmount.parse(self.priceText, currency: .stars) ?? 0
                                if price > 0 {
                                    self.model.setSalePrice(self.entry, price: price)
                                }
                            }
                            if self.entry.salePrice != nil {
                                VisualLabSecondaryButton(title: "Unlist", symbol: "xmark", color: .orange) {
                                    self.model.setSalePrice(self.entry, price: nil)
                                    self.priceText = ""
                                }
                            }
                        }
                        Text("The price shows on your profile's gift tile and in Market → Your listings. Nobody else sees it and nobody can buy it.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(14)
                    .demoCard(cornerRadius: 16)

                    VStack(spacing: 10) {
                        HStack {
                            Text("Visual value")
                                .foregroundColor(.secondary)
                            Spacer()
                            TextField("⭐️ 0", text: self.$valueText)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: 140)
                        }
                        VisualLabSecondaryButton(title: "Save Value", symbol: "checkmark") {
                            let value = DemoAmount.parse(self.valueText, currency: .stars)
                            self.model.setVisualValue(self.entry, value: (value ?? 0) > 0 ? value : nil)
                        }
                    }
                    .padding(14)
                    .demoCard(cornerRadius: 16)

                    VisualLabSecondaryButton(title: "Remove NFT", symbol: "trash", color: .red) {
                        self.confirmRemove = true
                    }
                }
                .padding(16)
            }
            .visualLabBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        self.close()
                    }
                }
            }
            .confirmationDialog("Remove this demo NFT?", isPresented: self.$confirmRemove, titleVisibility: .visible) {
                Button("Remove", role: .destructive) {
                    self.model.removeGift(self.entry)
                    self.close()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            self.model.loadCatalogIfNeeded()
            if let value = self.entry.visualValue {
                self.valueText = "\(value)"
            }
            if let price = self.entry.salePrice {
                self.priceText = "\(price)"
            }
            self.model.environment.loadAttributes(entry: self.entry) { attributes in
                withAnimation(.easeInOut(duration: 0.2)) {
                    self.attributes = attributes
                    self.isLoading = false
                }
            }
        }
    }

    /// The rarest attribute decides the label.
    private var rarityLabel: String {
        let values = self.attributes.map { $0.rarityPermille }.filter { $0 > 0 }
        guard let rarest = values.min() else {
            return "—"
        }
        switch rarest {
        case ..<10:
            return "Legendary"
        case ..<20:
            return "Epic"
        case ..<50:
            return "Rare"
        case ..<150:
            return "Uncommon"
        default:
            return "Common"
        }
    }
}
