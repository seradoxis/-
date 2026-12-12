import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

private enum VisualLabGiftFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case limited = "Limited"
    case upgradable = "Upgradable"
    case regular = "Not upgradable"

    var id: String {
        return self.rawValue
    }
}

/// Telegram's gift catalog (artwork only) and the user's demo gifts.
struct VisualLabGiftsScreen: View {
    @ObservedObject var model: VisualLabModel

    @State private var tab = 0
    @State private var filter: VisualLabGiftFilter = .all
    @State private var selectedCatalogGift: VisualLabCatalogGift?
    @State private var selectedOwned: DemoNativeGift?

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    private var filteredCatalog: [VisualLabCatalogGift] {
        switch self.filter {
        case .all:
            return self.model.catalog
        case .limited:
            return self.model.catalog.filter { $0.isLimited }
        case .upgradable:
            return self.model.catalog.filter { $0.isUpgradable }
        case .regular:
            return self.model.catalog.filter { !$0.isUpgradable }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker("", selection: self.$tab) {
                    Text("Catalog").tag(0)
                    Text("My Gifts (\(self.model.ownPlainGifts.count))").tag(1)
                }
                .pickerStyle(.segmented)

                if self.tab == 0 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(VisualLabGiftFilter.allCases) { filter in
                                VisualLabChip(title: filter.rawValue, isSelected: self.filter == filter) {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        self.filter = filter
                                    }
                                }
                            }
                        }
                    }
                    if !self.model.catalogLoaded {
                        ProgressView().frame(maxWidth: .infinity).padding(40)
                    } else if self.filteredCatalog.isEmpty {
                        DemoEmptyState(symbol: "gift", title: "No gifts here", subtitle: "Telegram's gift catalog has nothing for this filter yet. Open Telegram's gift shop once to load it.")
                    } else {
                        LazyVGrid(columns: self.columns, spacing: 14) {
                            ForEach(self.filteredCatalog) { gift in
                                Button(action: {
                                    DemoHaptics.tap()
                                    self.selectedCatalogGift = gift
                                }) {
                                    VisualLabGiftTile(environment: self.model.environment, entry: self.model.previewEntry(catalogGiftId: gift.id), title: gift.displayTitle, caption: VisualLabFormat.stars(gift.price))
                                }
                                .buttonStyle(VisualLabPressStyle())
                            }
                        }
                    }
                } else {
                    if self.model.ownPlainGifts.isEmpty {
                        DemoEmptyState(symbol: "gift", title: "No demo gifts yet", subtitle: "Pick one in the catalog. It appears in your profile's Gifts tab with a DEMO ribbon.")
                    } else {
                        LazyVGrid(columns: self.columns, spacing: 14) {
                            ForEach(self.model.ownPlainGifts) { entry in
                                Button(action: {
                                    DemoHaptics.tap()
                                    self.selectedOwned = entry
                                }) {
                                    VisualLabGiftTile(environment: self.model.environment, entry: entry, title: self.model.title(for: entry), caption: DemoFormat.relative(entry.date))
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
        .navigationTitle("Gifts")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: self.$selectedCatalogGift) { gift in
            VisualLabCatalogGiftSheet(model: self.model, gift: gift)
        }
        .sheet(item: self.$selectedOwned) { entry in
            VisualLabOwnedGiftSheet(model: self.model, entry: entry)
        }
    }
}

/// A catalog gift: details, quantity, "Add to My Profile".
struct VisualLabCatalogGiftSheet: View {
    @ObservedObject var model: VisualLabModel
    let gift: VisualLabCatalogGift
    @Environment(\.presentationMode) private var presentationMode
    @State private var quantity = 1

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    VisualLabArtwork(environment: self.model.environment, entry: self.model.previewEntry(catalogGiftId: self.gift.id))
                        .aspectRatio(1.0, contentMode: .fit)
                        .frame(maxWidth: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    Text(self.gift.displayTitle)
                        .font(.system(size: 24, weight: .bold))
                    VisualLabLocalLine()

                    VStack(spacing: 0) {
                        VisualLabInfoRow(title: "Catalog price", value: VisualLabFormat.stars(self.gift.price))
                        Divider()
                        VisualLabInfoRow(title: "Type", value: self.gift.isLimited ? "Limited" : "Regular")
                        if let total = self.gift.totalSupply {
                            Divider()
                            VisualLabInfoRow(title: "Supply", value: DemoAmount.format(Int64(total), currency: .stars))
                        }
                        Divider()
                        VisualLabInfoRow(title: "Upgradable", value: self.gift.isUpgradable ? "Yes" : "No")
                    }
                    .padding(.horizontal, 14)
                    .demoCard(cornerRadius: 16)

                    Stepper(value: self.$quantity, in: 1 ... 99) {
                        Text("Quantity: \(self.quantity)")
                            .font(.system(size: 17, weight: .medium))
                    }
                    .padding(14)
                    .demoCard(cornerRadius: 16)

                    VisualLabPrimaryButton(title: self.quantity == 1 ? "Add to My Profile" : "Add \(self.quantity) to My Profile", symbol: "gift.fill") {
                        self.model.addGift(self.gift, quantity: self.quantity)
                        self.presentationMode.wrappedValue.dismiss()
                    }
                    Text("Added as a regular gift, no upgrade needed. Nothing is bought: it is shown only on this device.")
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
    }
}

/// One of the user's demo gifts: details and Remove.
struct VisualLabOwnedGiftSheet: View {
    @ObservedObject var model: VisualLabModel
    let entry: DemoNativeGift
    /// Set when shown outside Visual Lab (from a profile's Gifts tab).
    var onClose: (() -> Void)?
    /// Called with the collectible after "Upgrade"; when nil the sheet closes.
    var onUpgraded: ((DemoNativeGift) -> Void)?
    @Environment(\.presentationMode) private var presentationMode
    @State private var confirmRemove = false
    @State private var confirmUpgrade = false

    private func close() {
        if let onClose = self.onClose {
            onClose()
        } else {
            self.presentationMode.wrappedValue.dismiss()
        }
    }

    private var canUpgrade: Bool {
        return self.model.catalogGift(id: self.entry.catalogGiftId)?.isUpgradable ?? true
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    VisualLabArtwork(environment: self.model.environment, entry: self.entry)
                        .aspectRatio(1.0, contentMode: .fit)
                        .frame(maxWidth: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    Text(self.model.title(for: self.entry))
                        .font(.system(size: 24, weight: .bold))
                    VisualLabLocalLine()

                    VStack(spacing: 0) {
                        if let gift = self.model.catalogGift(id: self.entry.catalogGiftId) {
                            VisualLabInfoRow(title: "Catalog price", value: VisualLabFormat.stars(gift.price))
                            Divider()
                            VisualLabInfoRow(title: "Type", value: gift.isLimited ? "Limited" : "Regular")
                            Divider()
                        }
                        VisualLabInfoRow(title: "Added", value: DemoFormat.date(self.entry.date))
                        Divider()
                        VisualLabInfoRow(title: "Visible", value: "On this device only")
                    }
                    .padding(.horizontal, 14)
                    .demoCard(cornerRadius: 16)

                    if self.canUpgrade {
                        VisualLabPrimaryButton(title: "Upgrade", symbol: "sparkles") {
                            self.confirmUpgrade = true
                        }
                    }
                    VisualLabSecondaryButton(title: "Remove Gift", symbol: "trash", color: .red) {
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
            .confirmationDialog("Remove this demo gift?", isPresented: self.$confirmRemove, titleVisibility: .visible) {
                Button("Remove", role: .destructive) {
                    self.model.removeGift(self.entry)
                    self.close()
                }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog("Upgrade to a collectible?", isPresented: self.$confirmUpgrade, titleVisibility: .visible) {
                Button("Upgrade (DEMO)") {
                    if let upgraded = self.model.upgradeGift(self.entry) {
                        if let onUpgraded = self.onUpgraded {
                            onUpgraded(upgraded)
                        } else {
                            self.close()
                        }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("A free local upgrade: the gift gets a model, symbol and backdrop from Telegram's catalog and a number. No Stars are spent and nothing changes on Telegram.")
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            self.model.loadCatalogIfNeeded()
        }
    }
}
