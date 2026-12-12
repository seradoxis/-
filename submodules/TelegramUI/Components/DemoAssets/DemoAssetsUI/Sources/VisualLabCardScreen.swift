import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// The DEMO card itself: backdrop, balance, stickers. It always says DEMO and never shows a wallet address.
struct VisualLabCardView: View {
    @ObservedObject var model: VisualLabModel
    let backdrop: VisualLabAttribute?
    var isEditable: Bool = false

    @State private var dragOffsets: [UUID: CGSize] = [:]

    private var colors: [Color] {
        if let backdrop = self.backdrop, let inner = backdrop.innerColor, let outer = backdrop.outerColor {
            return [Color(demoHex: inner), Color(demoHex: outer)]
        }
        return [Color(demoHex: 0x3EA6FF), Color(demoHex: 0x1A6CF2)]
    }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(RadialGradient(colors: self.colors, center: .center, startRadius: 4, endRadius: size.width * 0.75))

                VStack(alignment: .leading, spacing: 10) {
                    Text("Gram · Visual Lab card")
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white.opacity(0.2)))
                    Text(DemoFormat.amountWithTicker(self.model.card.balance, .gram))
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Spacer()
                    Text("DEMO · LOCAL ONLY")
                        .font(.system(size: 13, weight: .heavy))
                        .opacity(0.85)
                }
                .foregroundColor(.white)
                .padding(18)

                Text("DEMO")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundColor(Color(demoHex: 0x1A6CF2))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.white))
                    .position(x: size.width - 36, y: 26)

                ForEach(self.model.card.stickers) { sticker in
                    if let entry = self.model.gifts.gift(id: sticker.giftId) {
                        let side = 74.0 * sticker.scale
                        let offset = self.dragOffsets[sticker.id] ?? .zero
                        VisualLabArtwork(environment: self.model.environment, entry: entry, isSticker: true)
                            .frame(width: side, height: side)
                            .position(x: size.width * sticker.x + offset.width, y: size.height * sticker.y + offset.height)
                            .gesture(DragGesture()
                                .onChanged { value in
                                    if self.isEditable {
                                        self.dragOffsets[sticker.id] = value.translation
                                    }
                                }
                                .onEnded { value in
                                    guard self.isEditable else {
                                        return
                                    }
                                    self.dragOffsets[sticker.id] = nil
                                    self.model.moveCardSticker(id: sticker.id, x: sticker.x + value.translation.width / max(size.width, 1), y: sticker.y + value.translation.height / max(size.height, 1))
                                })
                            .contextMenu {
                                if self.isEditable {
                                    Button("Bigger") {
                                        self.model.resizeCardSticker(id: sticker.id, scale: sticker.scale + 0.2)
                                    }
                                    Button("Smaller") {
                                        self.model.resizeCardSticker(id: sticker.id, scale: sticker.scale - 0.2)
                                    }
                                    Button("Remove Sticker", role: .destructive) {
                                        self.model.removeCardSticker(id: sticker.id)
                                    }
                                }
                            }
                    }
                }
            }
        }
        .aspectRatio(1.6, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: self.colors.last?.opacity(0.35) ?? .clear, radius: 18, x: 0, y: 10)
    }
}

private enum VisualLabCardAmountKind: Int, Identifiable {
    case topUp
    case withdraw

    var id: Int {
        return self.rawValue
    }
}

/// Visual Lab → DEMO Card: move demo Gram onto the card, stick your demo NFT on it, pick a backdrop.
struct VisualLabCardScreen: View {
    @ObservedObject var model: VisualLabModel

    @State private var backdrops: [(collection: VisualLabCatalogGift, attribute: VisualLabAttribute)] = []
    @State private var backdropsLoaded = false
    @State private var amountKind: VisualLabCardAmountKind?
    @State private var amountText = ""
    @State private var showStickerPicker = false

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    private var selectedBackdrop: VisualLabAttribute? {
        let card = self.model.card
        return self.backdrops.first(where: { $0.collection.id == card.backdropCollectionId && $0.attribute.name == card.backdropName })?.attribute
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VisualLabCardView(model: self.model, backdrop: self.selectedBackdrop, isEditable: true)

                Text("Drag stickers to move them. Long-press a sticker to resize or remove it.")
                    .font(.footnote)
                    .foregroundColor(.secondary)

                HStack(spacing: 10) {
                    VisualLabPrimaryButton(title: "Add Gram", symbol: "plus") {
                        self.amountText = ""
                        self.amountKind = .topUp
                    }
                    VisualLabSecondaryButton(title: "Move Back", symbol: "arrow.uturn.backward", isEnabled: self.model.card.balance > 0) {
                        self.amountText = ""
                        self.amountKind = .withdraw
                    }
                }
                Text("Visual Lab Gram: \(DemoFormat.amountWithTicker(self.model.balance(.gram), .gram)) · DEMO")
                    .font(.footnote)
                    .foregroundColor(.secondary)

                VisualLabSectionTitle(title: "Stickers (\(self.model.card.stickers.count)/\(DemoLabCard.maxStickers))")
                VisualLabSecondaryButton(title: "Add Sticker from My Gifts", symbol: "face.smiling", isEnabled: !self.model.ownGifts.isEmpty && self.model.card.stickers.count < DemoLabCard.maxStickers) {
                    self.showStickerPicker = true
                }
                if self.model.ownGifts.isEmpty {
                    Text("Add a demo gift or build an NFT first: its model becomes a sticker.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                VisualLabSectionTitle(title: "Backdrop")
                if !self.backdropsLoaded {
                    ProgressView().frame(maxWidth: .infinity).padding(20)
                } else if self.backdrops.isEmpty {
                    Text("Backdrops from \(VisualLabModel.cardBackdropCollections.joined(separator: ", ")) are not on this device yet. Open Telegram's gift shop once, then come back.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                } else {
                    LazyVGrid(columns: self.columns, spacing: 10) {
                        Button(action: {
                            self.model.setCardBackdrop(collectionId: nil, name: nil)
                        }) {
                            self.backdropSwatch(colors: [Color(demoHex: 0x3EA6FF), Color(demoHex: 0x1A6CF2)], title: "Default", isSelected: self.model.card.backdropName == nil)
                        }
                        .buttonStyle(VisualLabPressStyle())
                        ForEach(Array(self.backdrops.enumerated()), id: \.offset) { _, item in
                            Button(action: {
                                self.model.setCardBackdrop(collectionId: item.collection.id, name: item.attribute.name)
                            }) {
                                self.backdropSwatch(colors: [Color(demoHex: item.attribute.innerColor ?? 0x888888), Color(demoHex: item.attribute.outerColor ?? 0x444444)], title: item.attribute.name, isSelected: self.model.card.backdropCollectionId == item.collection.id && self.model.card.backdropName == item.attribute.name)
                            }
                            .buttonStyle(VisualLabPressStyle())
                        }
                    }
                }

                Text("This card exists only in Visual Lab on this device. It is not Telegram's wallet, has no address and its Gram cannot be sent or withdrawn.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            .padding(16)
        }
        .visualLabBackground()
        .navigationTitle("DEMO Card")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: self.$amountKind) { kind in
            VisualLabGramAmountSheet(
                title: kind == .topUp ? "Add Gram to Card" : "Move Gram Back",
                available: kind == .topUp ? self.model.balance(.gram) : self.model.card.balance,
                onSave: { amount in
                    if kind == .topUp {
                        self.model.topUpCard(amount: amount)
                    } else {
                        self.model.withdrawCard(amount: amount)
                    }
                    self.amountKind = nil
                },
                onCancel: {
                    self.amountKind = nil
                }
            )
        }
        .sheet(isPresented: self.$showStickerPicker) {
            VisualLabStickerPicker(model: self.model, onPick: { entry in
                self.model.addCardSticker(entry)
                self.showStickerPicker = false
            }, onCancel: {
                self.showStickerPicker = false
            })
        }
        .onAppear {
            self.model.loadCatalogIfNeeded()
            self.loadBackdrops()
        }
        .onChange(of: self.model.catalogLoaded) { _ in
            self.loadBackdrops()
        }
    }

    private func backdropSwatch(colors: [Color], title: String, isSelected: Bool) -> some View {
        VStack(spacing: 4) {
            Circle()
                .fill(RadialGradient(colors: colors, center: .center, startRadius: 2, endRadius: 30))
                .frame(width: 52, height: 52)
                .overlay(Circle().stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 3).padding(-4))
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.top, 4)
    }

    private func loadBackdrops() {
        guard self.model.catalogLoaded else {
            return
        }
        let allowed = VisualLabModel.cardBackdropCollections.map { $0.lowercased() }
        let collections = self.model.catalog.filter { gift in
            gift.isUpgradable && allowed.contains(where: { gift.title.lowercased().contains($0) })
        }
        if collections.isEmpty {
            self.backdropsLoaded = true
            return
        }
        var pending = collections.count
        var result: [(collection: VisualLabCatalogGift, attribute: VisualLabAttribute)] = []
        for collection in collections {
            self.model.environment.loadAllAttributes(catalogGiftId: collection.id) { attributes in
                for attribute in attributes where attribute.kind == .backdrop {
                    result.append((collection, attribute))
                }
                pending -= 1
                if pending == 0 {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        self.backdrops = result
                        self.backdropsLoaded = true
                    }
                }
            }
        }
    }
}

/// Amount of demo Gram to move between the Visual Lab balance and the DEMO card.
private struct VisualLabGramAmountSheet: View {
    let title: String
    let available: Int64
    let onSave: (Int64) -> Void
    let onCancel: () -> Void

    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                HStack {
                    DemoCurrencyIcon(currency: .gram, size: 26)
                    TextField("0", text: self.$text)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .focused(self.$focused)
                }
                .padding(16)
                .demoCard(cornerRadius: 16)
                HStack {
                    Text("Available: \(DemoFormat.amountWithTicker(self.available, .gram))")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    Spacer()
                    Button("Max") {
                        self.text = DemoAmount.format(self.available, currency: .gram)
                    }
                    .font(.footnote.weight(.semibold))
                }
                VisualLabPrimaryButton(title: "Move (DEMO)") {
                    let value = DemoAmount.parse(self.text, currency: .gram) ?? 0
                    if value > 0 {
                        self.onSave(min(value, self.available))
                    }
                }
                Text("Only demo Gram moves, inside Visual Lab on this device. Your real Gram and wallet are not touched.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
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
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                self.focused = true
            }
        }
    }
}

/// Pick one of your demo gifts or NFT; its model becomes a sticker on the card.
private struct VisualLabStickerPicker: View {
    @ObservedObject var model: VisualLabModel
    let onPick: (DemoNativeGift) -> Void
    let onCancel: () -> Void

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: self.columns, spacing: 14) {
                    ForEach(self.model.ownGifts) { entry in
                        Button(action: {
                            DemoHaptics.tap()
                            self.onPick(entry)
                        }) {
                            VStack(spacing: 6) {
                                VisualLabArtwork(environment: self.model.environment, entry: entry, isSticker: true)
                                    .frame(width: 80, height: 80)
                                    .padding(8)
                                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(UIColor.secondarySystemGroupedBackground)))
                                Text(self.model.title(for: entry))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.primary)
                                    .lineLimit(1)
                            }
                        }
                        .buttonStyle(VisualLabPressStyle())
                    }
                }
                .padding(16)
            }
            .visualLabBackground()
            .navigationTitle("Choose Sticker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel", action: self.onCancel)
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}
