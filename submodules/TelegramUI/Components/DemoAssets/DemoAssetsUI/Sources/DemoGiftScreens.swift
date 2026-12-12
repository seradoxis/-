import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// Demo gifts: the user's local collection and the demo catalog. Telegram's real gifts stay where they are
/// (Settings ▸ Send a Gift, profile Gifts tab) and are never mixed with these.
struct DemoGiftsScreen: View {
    @ObservedObject var model: DemoAssetsModel
    @State private var segment = 0
    @State private var rarityFilter: DemoRarity?
    @State private var buyTemplate: DemoGiftTemplate?

    private let columns = [GridItem(.adaptive(minimum: 104, maximum: 140), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                DemoModeOffNotice(model: self.model)
                    .padding(.top, 34)
                Picker("", selection: self.$segment) {
                    Text("My Demo Gifts").tag(0)
                    Text("Demo Catalog").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button {
                            self.rarityFilter = nil
                        } label: {
                            DemoChip(title: "All", systemImage: "gift", isActive: self.rarityFilter == nil)
                        }
                        ForEach(DemoRarity.allCases.reversed(), id: \.self) { rarity in
                            Button {
                                DemoHaptics.selection()
                                self.rarityFilter = self.rarityFilter == rarity ? nil : rarity
                            } label: {
                                DemoChip(title: rarity.displayName, systemImage: "sparkles", isActive: self.rarityFilter == rarity)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.top, 12)
                if self.segment == 0 {
                    self.myGifts
                } else {
                    self.catalog
                }
            }
        }
        .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Demo Gifts")
        .navigationBarTitleDisplayMode(.inline)
        .demoScreen()
        .sheet(item: self.$buyTemplate) { template in
            DemoGiftBuySheet(model: self.model, template: template)
        }
    }

    private var myGifts: some View {
        let gifts = self.model.state.gifts.filter { self.rarityFilter == nil || $0.rarity == self.rarityFilter }
        return Group {
            if gifts.isEmpty {
                DemoEmptyState(symbol: "gift", title: "No demo gifts yet", subtitle: "Get one from the demo catalog or the control panel.")
            } else {
                VStack(spacing: 0) {
                    HStack {
                        Text("\(gifts.count) demo gifts · \(gifts.filter { $0.isCollectible }.count) collectible")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    LazyVGrid(columns: self.columns, spacing: 10) {
                        ForEach(gifts) { gift in
                            NavigationLink(destination: DemoGiftDetailScreen(model: self.model, giftId: gift.id)) {
                                DemoGiftTile(title: gift.title, symbol: gift.symbol, rarity: gift.rarity, backdrop: gift.backdrop, footer: "\(gift.starValue) ⭐️", isWrapped: !gift.isOpened)
                            }
                            .buttonStyle(DemoPressStyle())
                        }
                    }
                    .padding(16)
                }
            }
        }
    }

    private var catalog: some View {
        let templates = DemoCatalog.giftTemplates.filter { self.rarityFilter == nil || $0.rarity == self.rarityFilter }
        return VStack(spacing: 0) {
            HStack {
                DemoCurrencyIcon(currency: .stars, size: 20)
                Text("Demo Stars: \(DemoFormat.amount(self.model.state.balance(.stars), .stars))")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                DemoBadge(size: .small)
            }
            .padding(12)
            .demoCard(cornerRadius: 14)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            LazyVGrid(columns: self.columns, spacing: 10) {
                ForEach(templates) { template in
                    Button {
                        DemoHaptics.tap()
                        self.buyTemplate = template
                    } label: {
                        DemoGiftTile(title: template.title, symbol: template.symbol, rarity: template.rarity, backdrop: template.backdrop, footer: "\(template.starValue) ⭐️", isWrapped: false)
                    }
                    .buttonStyle(DemoPressStyle())
                }
            }
            .padding(16)
        }
    }
}

struct DemoGiftTile: View {
    let title: String
    let symbol: String
    let rarity: DemoRarity
    let backdrop: DemoBackdrop
    let footer: String
    let isWrapped: Bool

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                if self.isWrapped {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(LinearGradient(colors: [Color(demoHex: self.backdrop.centerColor), Color(demoHex: self.backdrop.edgeColor)], startPoint: .top, endPoint: .bottom))
                    Rectangle().fill(Color.white.opacity(0.8)).frame(width: 8)
                    Rectangle().fill(Color.white.opacity(0.8)).frame(height: 8)
                    Text("🎀").font(.system(size: 30)).offset(y: -2)
                } else {
                    DemoArtworkView(backdrop: self.backdrop, symbol: self.symbol)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .overlay(alignment: .topLeading) {
                DemoBadge(size: .small).padding(5)
            }
            Text(self.title)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
            HStack(spacing: 4) {
                Circle().fill(DemoPalette.rarity(self.rarity)).frame(width: 6, height: 6)
                Text(self.footer)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)
            }
        }
        .padding(8)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(DemoBranding.tagged(self.title)))
    }
}

struct DemoGiftDetailScreen: View {
    @ObservedObject var model: DemoAssetsModel
    let giftId: UUID
    @State private var showSend = false
    @State private var opening = false
    @State private var lidOffset: CGFloat = 0

    var body: some View {
        Group {
            if let gift = self.model.gift(id: self.giftId) {
                self.content(gift)
            } else {
                DemoEmptyState(symbol: "gift", title: "Not in your demo gifts", subtitle: "This demo gift was sent, converted or deleted.")
                    .demoScreen()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ gift: DemoGift) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                ZStack {
                    if gift.isOpened {
                        DemoArtworkView(backdrop: gift.backdrop, symbol: gift.symbol)
                            .frame(width: 220, height: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
                            .transition(.scale(scale: 0.3).combined(with: .opacity))
                    } else {
                        self.wrappedBox(gift)
                            .transition(.asymmetric(insertion: .opacity, removal: .scale(scale: 1.4).combined(with: .opacity)))
                    }
                }
                .overlay(alignment: .topLeading) { DemoBadge(size: .large).offset(x: -8, y: -8) }
                .padding(.top, 44)
                Text(gift.title)
                    .font(.title2.weight(.bold))
                HStack(spacing: 8) {
                    DemoRarityPill(rarity: gift.rarity)
                    if gift.isCollectible {
                        Text("Collectible")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().stroke(Color.accentColor))
                            .foregroundColor(.accentColor)
                    }
                }
                if !gift.isOpened {
                    Button {
                        self.open(gift)
                    } label: {
                        Text("Open demo gift")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundColor(.white)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(demoHex: gift.backdrop.centerColor)))
                    }
                    .buttonStyle(DemoPressStyle())
                    .padding(.horizontal, 16)
                } else {
                    HStack(spacing: 10) {
                        DemoActionButton(title: "Simulate send", symbol: "paperplane.fill", color: DemoPalette.ton) {
                            self.showSend = true
                        }
                        DemoActionButton(title: "To demo Stars", symbol: "star.circle.fill", color: DemoPalette.stars) {
                            if self.model.perform({ try self.model.store.convertGiftToStars(id: gift.id) }) {
                                self.model.showSuccess(symbol: "⭐️", title: "+\(gift.starValue) demo Stars", subtitle: "\(gift.title) was converted in your local demo store.", accent: DemoPalette.stars, localOnly: false)
                            }
                        }
                        DemoActionButton(title: "Delete", symbol: "trash.fill", color: DemoPalette.danger) {
                            self.model.perform { try self.model.store.removeGift(id: gift.id) }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                VStack(spacing: 0) {
                    DemoDetailRow(title: "Demo value", value: "\(gift.starValue) demo Stars").padding(14)
                    Divider().padding(.leading, 14)
                    DemoDetailRow(title: "Received", value: DemoFormat.date(gift.receivedAt)).padding(14)
                    Divider().padding(.leading, 14)
                    DemoDetailRow(title: "From", value: "\(gift.sourceLabel) (demo)").padding(14)
                    if !gift.note.isEmpty {
                        Divider().padding(.leading, 14)
                        DemoDetailRow(title: "Note", value: gift.note).padding(14)
                    }
                }
                .demoCard()
                .padding(.horizontal, 16)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(gift.history) { entry in
                        HStack {
                            Text(entry.detail).font(.subheadline)
                            Spacer()
                            Text(DemoFormat.relative(entry.date)).font(.caption).foregroundColor(.secondary)
                        }
                        .padding(14)
                    }
                }
                .demoCard()
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
        }
        .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Demo gift")
        .demoScreen()
        .sheet(isPresented: self.$showSend) {
            DemoRecipientSheet(title: "Simulated gift send", itemDescription: gift.title, initialRecipient: self.model.state.lastRecipient ?? "") { recipient in
                let failure = self.model.attempt { try self.model.store.simulateSendGift(id: gift.id, toUsername: recipient) }
                if failure == nil {
                    let name = DemoAssetsStore.normalizeUsername(recipient) ?? recipient
                    self.model.showSuccess(symbol: gift.symbol, title: "Simulated send to @\(name)", subtitle: "\(gift.title) left your local demo gifts.", accent: Color(demoHex: gift.backdrop.centerColor), localOnly: true)
                }
                return failure
            }
        }
    }

    private func wrappedBox(_ gift: DemoGift) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(LinearGradient(colors: [Color(demoHex: gift.backdrop.centerColor), Color(demoHex: gift.backdrop.edgeColor)], startPoint: .top, endPoint: .bottom))
                .frame(width: 200, height: 180)
                .offset(y: 20)
            Rectangle().fill(Color.white.opacity(0.85)).frame(width: 22, height: 180).offset(y: 20)
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(demoHex: gift.backdrop.edgeColor))
                .frame(width: 220, height: 46)
                .overlay(Rectangle().fill(Color.white.opacity(0.85)).frame(width: 22))
                .offset(y: -70 + self.lidOffset)
                .rotationEffect(.degrees(Double(self.lidOffset) / -4))
            Text("🎀").font(.system(size: 54)).offset(y: -100 + self.lidOffset)
        }
        .frame(width: 230, height: 240)
        .scaleEffect(self.opening ? 1.06 : 1)
    }

    private func open(_ gift: DemoGift) {
        DemoHaptics.tap()
        withAnimation(.easeInOut(duration: 0.12).repeatCount(5, autoreverses: true)) {
            self.opening = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) {
                self.lidOffset = -90
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.7)) {
                _ = self.model.perform { try self.model.store.openGift(id: gift.id) }
            }
            self.opening = false
            self.lidOffset = 0
            DemoHaptics.success()
        }
    }
}

struct DemoGiftBuySheet: View {
    @ObservedObject var model: DemoAssetsModel
    let template: DemoGiftTemplate
    @Environment(\.presentationMode) private var presentationMode
    @State private var sendToSomeone = false
    @State private var recipient = ""
    @State private var failure: String?

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack {
                        Spacer()
                        DemoGiftTile(title: self.template.title, symbol: self.template.symbol, rarity: self.template.rarity, backdrop: self.template.backdrop, footer: "\(self.template.starValue) ⭐️", isWrapped: false)
                            .frame(width: 140)
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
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
                Section(header: Text("Demo Stars")) {
                    DemoDetailRow(title: "Balance", value: "\(DemoFormat.amount(self.model.state.balance(.stars), .stars)) ⭐️")
                    DemoDetailRow(title: "Cost", value: "\(self.template.starValue) ⭐️")
                }
                Section {
                    DemoLocalOnlyNote().listRowInsets(EdgeInsets())
                }
                if let failure = self.failure {
                    Section {
                        Text(failure).foregroundColor(DemoPalette.danger)
                    }
                }
            }
            .navigationTitle("Demo gift")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { self.presentationMode.wrappedValue.dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(self.sendToSomeone ? "Simulate" : "Get") { self.buy() }
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private func buy() {
        let template = self.template
        let recipient = self.sendToSomeone ? self.recipient : nil
        self.failure = self.model.attempt { try self.model.store.simulateBuyGift(template: template, sendToUsername: recipient) }
        guard self.failure == nil else {
            return
        }
        self.presentationMode.wrappedValue.dismiss()
        if let recipient, let name = DemoAssetsStore.normalizeUsername(recipient) {
            self.model.showSuccess(symbol: template.symbol, title: "Simulated gift send to @\(name)", subtitle: "\(template.title) · \(template.starValue) demo Stars spent.", accent: Color(demoHex: template.backdrop.centerColor), localOnly: true)
        } else {
            self.model.showSuccess(symbol: template.symbol, title: "Demo gift received", subtitle: "\(template.title) was added to your local demo gifts.", accent: Color(demoHex: template.backdrop.centerColor), localOnly: false)
        }
    }
}
