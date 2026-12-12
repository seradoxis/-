import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// One action button under the header (like Telegram's transfer / wear / sell row).
struct VisualLabCardAction: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let action: () -> Void
}

/// One row of the attribute table.
struct VisualLabCardRow: Identifiable {
    var id: String { return self.title }
    let title: String
    let value: String
    var detail: String = ""
    var isAccent: Bool = false
}

/// The layout of Telegram's own gift screen: big header with backdrop and symbols, title, three action buttons, a
/// two-column table and a wide button. Always marked DEMO: a badge on the header and a local note under it.
struct VisualLabGiftCardLayout: View {
    let environment: VisualLabEnvironment
    let entry: DemoNativeGift
    let title: String
    let number: String
    let subtitle: String
    let actions: [VisualLabCardAction]
    let rows: [VisualLabCardRow]
    let note: String
    let primaryTitle: String
    let primaryAction: () -> Void
    let close: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ZStack(alignment: .bottom) {
                    LinearGradient(colors: [Color(demoHex: 0x5B8DEF), Color(demoHex: 0x3A5BC7)], startPoint: .top, endPoint: .bottom)
                    VisualLabArtwork(environment: self.environment, entry: self.entry, isHeader: true)
                        .frame(height: 360)
                        .frame(maxWidth: .infinity)
                    VStack(spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(self.title)
                                .font(.system(size: 26, weight: .bold))
                            if !self.number.isEmpty {
                                Text(self.number)
                                    .font(.system(size: 22, weight: .semibold))
                                    .opacity(0.65)
                            }
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        Text(self.subtitle)
                            .font(.system(size: 16, weight: .medium))
                            .opacity(0.7)
                        HStack(spacing: 10) {
                            ForEach(self.actions) { action in
                                Button(action: {
                                    DemoHaptics.tap()
                                    action.action()
                                }) {
                                    VStack(spacing: 5) {
                                        Image(systemName: action.symbol)
                                            .font(.system(size: 20, weight: .semibold))
                                        Text(action.title)
                                            .font(.system(size: 14, weight: .semibold))
                                    }
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 68)
                                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.18)))
                                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.25), lineWidth: 0.5))
                                }
                                .buttonStyle(VisualLabPressStyle())
                            }
                        }
                        .padding(.top, 12)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 20)
                }
                .frame(height: 360)
                .clipped()
                .overlay(alignment: .top) {
                    HStack {
                        Button(action: self.close) {
                            Image(systemName: "xmark")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 44, height: 44)
                                .background(Circle().fill(Color.white.opacity(0.2)))
                        }
                        Spacer()
                        DemoBadge(size: .regular)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                }

                VStack(spacing: 16) {
                    HStack(spacing: 6) {
                        DemoBadge(size: .small)
                        Text(self.note)
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 16)

                    VStack(spacing: 0) {
                        ForEach(Array(self.rows.enumerated()), id: \.element.id) { index, row in
                            if index > 0 {
                                Divider()
                            }
                            HStack(spacing: 0) {
                                Text(row.title)
                                    .font(.system(size: 16, weight: .semibold))
                                    .frame(width: 118, alignment: .leading)
                                    .padding(.horizontal, 14)
                                    .frame(maxHeight: .infinity)
                                    .background(Color(UIColor.tertiarySystemFill).opacity(0.6))
                                Divider()
                                HStack(spacing: 6) {
                                    Text(row.value)
                                        .font(.system(size: 16))
                                        .foregroundColor(row.isAccent ? .accentColor : .primary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.7)
                                    if !row.detail.isEmpty {
                                        Text(row.detail)
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundColor(.accentColor)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Capsule().fill(Color.accentColor.opacity(0.15)))
                                    }
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 14)
                            }
                            .frame(height: 50)
                        }
                    }
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(UIColor.secondarySystemGroupedBackground)))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color(UIColor.separator), lineWidth: 0.5))

                    VisualLabPrimaryButton(title: self.primaryTitle, action: self.primaryAction)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
        .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
    }
}

/// A small sheet that asks for an amount in Stars (sale price, visual value).
struct VisualLabAmountSheet: View {
    let title: String
    let message: String
    let initial: Int64?
    let saveTitle: String
    let onSave: (Int64?) -> Void
    let onCancel: () -> Void

    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                HStack {
                    Text("⭐️")
                        .font(.system(size: 26))
                    TextField("0", text: self.$text)
                        .keyboardType(.numberPad)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .focused(self.$focused)
                }
                .padding(16)
                .demoCard(cornerRadius: 16)
                Text(self.message)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                VisualLabPrimaryButton(title: self.saveTitle) {
                    let value = DemoAmount.parse(self.text, currency: .stars) ?? 0
                    self.onSave(value > 0 ? value : nil)
                }
                Spacer()
            }
            .padding(16)
            .visualLabBackground()
            .navigationTitle(self.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel", action: self.onCancel)
                }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            if let initial = self.initial {
                self.text = "\(initial)"
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                self.focused = true
            }
        }
    }
}

private enum VisualLabAmountKind: Int, Identifiable {
    case price
    case value

    var id: Int {
        return self.rawValue
    }
}

/// One of the user's demo collectibles, laid out like Telegram's gift screen.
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

    @State private var attributes: [VisualLabAttribute] = []
    @State private var amountKind: VisualLabAmountKind?
    @State private var confirmRemove = false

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

    private var collectionTitle: String {
        return self.model.catalogGift(id: self.entry.catalogGiftId)?.displayTitle ?? "Gift"
    }

    private func attribute(_ kind: VisualLabAttribute.Kind) -> VisualLabAttribute? {
        return self.attributes.first(where: { $0.kind == kind })
    }

    private var rows: [VisualLabCardRow] {
        var rows: [VisualLabCardRow] = [
            VisualLabCardRow(title: "Owner", value: "You · on this device", isAccent: true)
        ]
        if let model = self.attribute(.model) {
            rows.append(VisualLabCardRow(title: "Model", value: model.name, detail: model.rarityText))
        }
        if let symbol = self.attribute(.pattern) {
            rows.append(VisualLabCardRow(title: "Symbol", value: symbol.name, detail: symbol.rarityText))
        }
        if let backdrop = self.attribute(.backdrop) {
            rows.append(VisualLabCardRow(title: "Backdrop", value: backdrop.name, detail: backdrop.rarityText))
        }
        rows.append(VisualLabCardRow(title: "Number", value: "#\(self.entry.number)"))
        if let value = self.entry.visualValue {
            rows.append(VisualLabCardRow(title: "Value", value: VisualLabFormat.stars(value), detail: "DEMO"))
        }
        if let price = self.entry.salePrice {
            rows.append(VisualLabCardRow(title: "For sale", value: VisualLabFormat.stars(price), detail: "only you"))
        }
        rows.append(VisualLabCardRow(title: "Added", value: DemoFormat.date(self.entry.date)))
        return rows
    }

    var body: some View {
        VisualLabGiftCardLayout(
            environment: self.model.environment,
            entry: self.entry,
            title: self.collectionTitle,
            number: "#\(self.entry.number)",
            subtitle: self.attribute(.model)?.name ?? "Collectible",
            actions: [
                VisualLabCardAction(id: "sell", title: self.entry.salePrice == nil ? "sell" : "price", symbol: "tag.fill") {
                    self.amountKind = .price
                },
                VisualLabCardAction(id: "value", title: "value", symbol: "chart.line.uptrend.xyaxis") {
                    self.amountKind = .value
                },
                VisualLabCardAction(id: "remove", title: "remove", symbol: "trash.fill") {
                    self.confirmRemove = true
                }
            ],
            rows: self.rows,
            note: "Local visual item on this device. Not on the blockchain.",
            primaryTitle: "OK",
            primaryAction: self.close,
            close: self.close
        )
        .sheet(item: self.$amountKind) { kind in
            switch kind {
            case .price:
                VisualLabAmountSheet(
                    title: "Sell (DEMO)",
                    message: "The price shows on your profile tile and in Market → My Listings, only on this device. Nobody else sees it or can buy it. Leave empty to unlist.",
                    initial: self.entry.salePrice,
                    saveTitle: "Save Price",
                    onSave: { value in
                        self.model.setSalePrice(self.entry, price: value)
                        self.amountKind = nil
                    },
                    onCancel: {
                        self.amountKind = nil
                    }
                )
            case .value:
                VisualLabAmountSheet(
                    title: "Visual Value (DEMO)",
                    message: "A number shown on this item with a DEMO mark. It is not a real price.",
                    initial: self.entry.visualValue,
                    saveTitle: "Save Value",
                    onSave: { value in
                        self.model.setVisualValue(self.entry, value: value)
                        self.amountKind = nil
                    },
                    onCancel: {
                        self.amountKind = nil
                    }
                )
            }
        }
        .confirmationDialog("Remove this demo NFT?", isPresented: self.$confirmRemove, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                self.model.removeGift(self.entry)
                self.close()
            }
            Button("Cancel", role: .cancel) {}
        }
        .onAppear {
            self.model.loadCatalogIfNeeded()
            self.model.environment.loadAttributes(entry: self.entry) { attributes in
                withAnimation(.easeInOut(duration: 0.2)) {
                    self.attributes = attributes
                }
            }
        }
    }
}

/// One of the user's demo gifts (not upgraded), laid out like Telegram's gift screen.
struct VisualLabOwnedGiftSheet: View {
    @ObservedObject var model: VisualLabModel
    let entry: DemoNativeGift
    /// Set when shown outside Visual Lab (from a profile's Gifts tab).
    var onClose: (() -> Void)?
    /// Called with the collectible after "Upgrade"; when nil the sheet closes.
    var onUpgraded: ((DemoNativeGift) -> Void)?
    @Environment(\.presentationMode) private var presentationMode
    @State private var confirmRemove = false
    @State private var upgradeGift: VisualLabCatalogGift?

    private func close() {
        if let onClose = self.onClose {
            onClose()
        } else {
            self.presentationMode.wrappedValue.dismiss()
        }
    }

    private var catalogGift: VisualLabCatalogGift? {
        return self.model.catalogGift(id: self.entry.catalogGiftId)
    }

    private var canUpgrade: Bool {
        return self.catalogGift?.isUpgradable ?? true
    }

    private var rows: [VisualLabCardRow] {
        var rows: [VisualLabCardRow] = [
            VisualLabCardRow(title: "Owner", value: "You · on this device", isAccent: true),
            VisualLabCardRow(title: "Date", value: DemoFormat.date(self.entry.date))
        ]
        if let gift = self.catalogGift {
            rows.append(VisualLabCardRow(title: "Value", value: VisualLabFormat.stars(gift.price), detail: "DEMO"))
            if let total = gift.totalSupply {
                rows.append(VisualLabCardRow(title: "Availability", value: "Limited · \(total) total"))
            }
        }
        return rows
    }

    var body: some View {
        VisualLabGiftCardLayout(
            environment: self.model.environment,
            entry: self.entry,
            title: self.model.title(for: self.entry),
            number: "",
            subtitle: "Gift",
            actions: (self.canUpgrade ? [
                VisualLabCardAction(id: "upgrade", title: "upgrade", symbol: "sparkles") {
                    self.upgradeGift = self.catalogGift ?? VisualLabCatalogGift(id: self.entry.catalogGiftId, title: "", emoji: "", price: 0, totalSupply: nil, isUpgradable: true, upgradePrice: nil)
                }
            ] : []) + [
                VisualLabCardAction(id: "remove", title: "remove", symbol: "trash.fill") {
                    self.confirmRemove = true
                }
            ],
            rows: self.rows,
            note: "Local visual gift on this device. Nothing was bought or sent.",
            primaryTitle: "OK",
            primaryAction: self.close,
            close: self.close
        )
        .confirmationDialog("Remove this demo gift?", isPresented: self.$confirmRemove, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                self.model.removeGift(self.entry)
                self.close()
            }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(item: self.$upgradeGift) { gift in
            VisualLabNFTBuilderSheet(model: self.model, gift: gift, upgrading: self.entry, onDone: { upgraded in
                self.upgradeGift = nil
                guard let upgraded else {
                    return
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    if let onUpgraded = self.onUpgraded {
                        onUpgraded(upgraded)
                    } else {
                        self.close()
                    }
                }
            })
        }
        .onAppear {
            self.model.loadCatalogIfNeeded()
        }
    }
}
