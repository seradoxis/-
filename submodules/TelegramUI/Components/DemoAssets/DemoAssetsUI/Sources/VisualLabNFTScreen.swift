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
                        DemoEmptyState(symbol: "sparkles", title: "No demo NFT yet", subtitle: "Open Add NFT and pick a collection. Each item gets a model, symbol and backdrop from Telegram's catalog.")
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
                                    VisualLabGiftTile(environment: self.model.environment, entry: entry, title: self.model.title(for: entry), caption: entry.visualValue.map { VisualLabFormat.stars($0) } ?? "Collectible")
                                }
                                .buttonStyle(VisualLabPressStyle())
                            }
                        }
                    }
                } else {
                    Text("Pick a collection")
                        .font(.system(size: 15))
                        .foregroundColor(.secondary)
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
                                    VisualLabGiftTile(environment: self.model.environment, entry: self.model.previewEntry(catalogGiftId: gift.id, unique: true, seed: VisualLabModel.mix(UInt64(bitPattern: gift.id)), number: 1), title: gift.displayTitle, caption: "Collection")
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
            VisualLabNFTComposerSheet(model: self.model, gift: gift)
        }
        .sheet(item: self.$selected) { entry in
            VisualLabNFTDetailSheet(model: self.model, entry: entry)
        }
    }
}

/// Shows the attributes the seed picks, with their rarity.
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

/// Pick a look (shuffle), quantity and visual value, then add to the local collection.
struct VisualLabNFTComposerSheet: View {
    @ObservedObject var model: VisualLabModel
    let gift: VisualLabCatalogGift
    @Environment(\.presentationMode) private var presentationMode

    @State private var seed: UInt64 = UInt64.random(in: 0 ... UInt64.max)
    @State private var attributes: [VisualLabAttribute] = []
    @State private var isLoading = true
    @State private var quantity = 1
    @State private var valueText = ""

    private var entry: DemoNativeGift {
        return self.model.previewEntry(catalogGiftId: self.gift.id, unique: true, seed: self.seed, number: self.model.gifts.nextNumber(catalogGiftId: self.gift.id))
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    VisualLabArtwork(environment: self.model.environment, entry: self.entry)
                        .aspectRatio(1.0, contentMode: .fit)
                        .frame(maxWidth: 230)
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .id(self.seed)
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                    Text("\(self.gift.displayTitle) #\(self.entry.number)")
                        .font(.system(size: 24, weight: .bold))
                    VisualLabLocalLine()

                    VisualLabSecondaryButton(title: "Shuffle Look", symbol: "shuffle") {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            self.seed = UInt64.random(in: 0 ... UInt64.max)
                        }
                        self.loadAttributes()
                    }

                    VisualLabAttributesCard(attributes: self.attributes, isLoading: self.isLoading)

                    VStack(spacing: 12) {
                        Stepper(value: self.$quantity, in: 1 ... 20) {
                            Text("Quantity: \(self.quantity)")
                                .font(.system(size: 17, weight: .medium))
                        }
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
                    }
                    .padding(14)
                    .demoCard(cornerRadius: 16)

                    VisualLabPrimaryButton(title: self.quantity == 1 ? "Add to Collection" : "Add \(self.quantity) to Collection", symbol: "sparkles") {
                        let value = DemoAmount.parse(self.valueText, currency: .stars)
                        self.model.addCollectible(self.gift, seed: self.seed, quantity: self.quantity, visualValue: (value ?? 0) > 0 ? value : nil)
                        self.presentationMode.wrappedValue.dismiss()
                    }
                    Text("Extra copies get their own random look. This is a local visual item, not an on-chain NFT, and does not mean real ownership.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(16)
            }
            .visualLabBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        self.presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            self.loadAttributes()
        }
    }

    private func loadAttributes() {
        self.isLoading = true
        let requestedSeed = self.seed
        self.model.environment.loadAttributes(entry: self.entry) { attributes in
            guard requestedSeed == self.seed else {
                return
            }
            withAnimation(.easeInOut(duration: 0.2)) {
                self.attributes = attributes
                self.isLoading = false
            }
        }
    }
}

/// One of the user's demo collectibles: attributes, visual value, Remove.
struct VisualLabNFTDetailSheet: View {
    @ObservedObject var model: VisualLabModel
    let entry: DemoNativeGift
    /// Set when shown outside Visual Lab (from a profile's Gifts tab).
    var onClose: (() -> Void)?
    @Environment(\.presentationMode) private var presentationMode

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
    @State private var confirmRemove = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    VisualLabArtwork(environment: self.model.environment, entry: self.entry)
                        .aspectRatio(1.0, contentMode: .fit)
                        .frame(maxWidth: 230)
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    Text(self.model.title(for: self.entry))
                        .font(.system(size: 24, weight: .bold))
                    VisualLabLocalLine()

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
