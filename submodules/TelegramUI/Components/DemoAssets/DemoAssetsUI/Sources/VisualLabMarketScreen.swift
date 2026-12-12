import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// A local copy of the gift shop. Purchases use demo Stars, add the item to the user's profile on this device and
/// hide the lot from this device's market until "Restore Marketplace".
struct VisualLabMarketScreen: View {
    /// The user's own items with a local price. Only this device shows them; nobody can buy them.
    @ViewBuilder
    private var listings: some View {
        if self.model.ownListings.isEmpty {
            DemoEmptyState(symbol: "tag", title: "No listings", subtitle: "Open one of your demo NFT and tap List for Sale. The price shows on your profile only on this device.")
        } else {
            Text("Only you see these listings. Nobody else can see or buy them.")
                .font(.footnote)
                .foregroundColor(.secondary)
            LazyVGrid(columns: self.columns, spacing: 14) {
                ForEach(self.model.ownListings) { entry in
                    Button(action: {
                        DemoHaptics.tap()
                        self.selectedListing = entry
                    }) {
                        VStack(spacing: 6) {
                            VisualLabArtwork(environment: self.model.environment, entry: entry)
                                .aspectRatio(1.0, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            Text(self.model.title(for: entry))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                            Text(VisualLabFormat.stars(entry.salePrice ?? 0))
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(Color.orange))
                        }
                    }
                    .buttonStyle(VisualLabPressStyle())
                }
            }
        }
    }

    @ObservedObject var model: VisualLabModel

    @State private var tab = 0
    @State private var selected: VisualLabOffer?
    @State private var selectedListing: DemoNativeGift?
    @State private var confirmRestore = false

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    private var visibleOffers: [VisualLabOffer] {
        return self.model.offers.filter { $0.isUnique == (self.tab == 1) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    DemoCurrencyIcon(currency: .stars, size: 22)
                    Text("Balance: " + DemoAmount.format(self.model.balance(.stars), currency: .stars))
                        .font(.system(size: 15, weight: .semibold))
                    Spacer()
                    DemoBadge(size: .small)
                }
                .padding(12)
                .demoCard(cornerRadius: 14)

                Picker("", selection: self.$tab) {
                    Text("Gifts").tag(0)
                    Text("Collectibles").tag(1)
                    Text("My Listings").tag(2)
                }
                .pickerStyle(.segmented)

                if self.tab == 2 {
                    self.listings
                } else if !self.model.catalogLoaded {
                    ProgressView().frame(maxWidth: .infinity).padding(40)
                } else if self.visibleOffers.isEmpty {
                    DemoEmptyState(symbol: "bag", title: "Nothing left here", subtitle: "You bought every lot on this device. Restore Marketplace to bring them back.")
                    VisualLabSecondaryButton(title: "Restore Marketplace", symbol: "arrow.uturn.backward") {
                        self.model.restoreMarketplace()
                    }
                } else {
                    LazyVGrid(columns: self.columns, spacing: 14) {
                        ForEach(self.visibleOffers) { offer in
                            Button(action: {
                                DemoHaptics.tap()
                                self.selected = offer
                            }) {
                                VStack(spacing: 6) {
                                    VisualLabArtwork(environment: self.model.environment, entry: self.model.previewEntry(catalogGiftId: offer.gift.id, unique: offer.isUnique, seed: offer.seed, number: offer.number))
                                        .aspectRatio(1.0, contentMode: .fit)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    Text(offer.title)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                    Text(VisualLabFormat.stars(offer.price))
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(Color.accentColor))
                                }
                            }
                            .buttonStyle(VisualLabPressStyle())
                            .transition(.scale(scale: 0.8).combined(with: .opacity))
                        }
                    }
                    .animation(.spring(response: 0.4, dampingFraction: 0.85), value: self.visibleOffers.map { $0.id })
                }
            }
            .padding(16)
        }
        .visualLabBackground()
        .sheet(item: self.$selectedListing) { entry in
            VisualLabNFTDetailSheet(model: self.model, entry: entry)
        }
        .navigationTitle("Marketplace")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Restore") {
                    self.confirmRestore = true
                }
                .disabled(self.model.soldOfferIds.isEmpty)
            }
        }
        .confirmationDialog("Restore Marketplace?", isPresented: self.$confirmRestore, titleVisibility: .visible) {
            Button("Restore") {
                self.model.restoreMarketplace()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Brings back every lot you bought on this device. Items already in your profile stay there.")
        }
        .sheet(item: self.$selected) { offer in
            VisualLabOfferSheet(model: self.model, offer: offer)
        }
    }
}

struct VisualLabOfferSheet: View {
    @ObservedObject var model: VisualLabModel
    let offer: VisualLabOffer
    @Environment(\.presentationMode) private var presentationMode

    @State private var attributes: [VisualLabAttribute] = []
    @State private var isLoading = true
    @State private var confirmBuy = false
    @State private var inlineError: String?

    private var entry: DemoNativeGift {
        return self.model.previewEntry(catalogGiftId: self.offer.gift.id, unique: self.offer.isUnique, seed: self.offer.seed, number: self.offer.number)
    }

    private var canAfford: Bool {
        return self.model.balance(.stars) >= self.offer.price
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    VisualLabArtwork(environment: self.model.environment, entry: self.entry)
                        .aspectRatio(1.0, contentMode: .fit)
                        .frame(maxWidth: 230)
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    Text(self.offer.title)
                        .font(.system(size: 24, weight: .bold))
                    VisualLabLocalLine(text: "Local market lot · not Telegram's marketplace")

                    if self.offer.isUnique {
                        VisualLabAttributesCard(attributes: self.attributes, isLoading: self.isLoading)
                    }

                    VStack(spacing: 0) {
                        VisualLabInfoRow(title: "Price", value: VisualLabFormat.stars(self.offer.price))
                        Divider()
                        VisualLabInfoRow(title: "Your demo balance", value: VisualLabFormat.stars(self.model.balance(.stars)))
                        Divider()
                        VisualLabInfoRow(title: "Type", value: self.offer.isUnique ? "Collectible" : (self.offer.gift.isLimited ? "Limited gift" : "Gift"))
                    }
                    .padding(.horizontal, 14)
                    .demoCard(cornerRadius: 16)

                    if let inlineError = self.inlineError {
                        Text(inlineError)
                            .font(.footnote)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                    }

                    VisualLabPrimaryButton(title: "Buy for " + VisualLabFormat.stars(self.offer.price), symbol: "bag.fill", isEnabled: self.canAfford) {
                        self.confirmBuy = true
                    }
                    if !self.canAfford {
                        Text("Not enough demo Stars. Add some in Visual Lab → Stars.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    Text("A local DEMO purchase: no real payment is made, Telegram's marketplace does not change, and other people still see this lot.")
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
            .confirmationDialog("Buy \(self.offer.title)?", isPresented: self.$confirmBuy, titleVisibility: .visible) {
                Button("Buy for " + VisualLabFormat.stars(self.offer.price) + " (DEMO)") {
                    if self.model.buy(self.offer) {
                        self.presentationMode.wrappedValue.dismiss()
                    } else {
                        self.inlineError = self.model.errorMessage
                        self.model.errorMessage = nil
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Pays with demo Stars on this device only. No real Stars are spent.")
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            guard self.offer.isUnique else {
                return
            }
            self.model.environment.loadAttributes(entry: self.entry) { attributes in
                withAnimation(.easeInOut(duration: 0.2)) {
                    self.attributes = attributes
                    self.isLoading = false
                }
            }
        }
    }
}
