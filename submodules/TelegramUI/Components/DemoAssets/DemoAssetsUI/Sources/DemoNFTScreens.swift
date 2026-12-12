import Foundation
import UIKit
import SwiftUI
import PhotosUI
import DemoAssetsCore

/// The local demo NFT collection: filters, sort, favourites, and a grid of cards.
struct DemoNFTCollectionScreen: View {
    @ObservedObject var model: DemoAssetsModel
    @State private var sort: DemoNFTSort = .newest
    @State private var collection: String?
    @State private var rarity: DemoRarity?
    @State private var favoritesOnly = false
    @State private var showCreate = false

    private let columns = [GridItem(.adaptive(minimum: 150, maximum: 220), spacing: 12)]

    var body: some View {
        let items = DemoQueries.filterNFTs(self.model.state.nfts, collection: self.collection, favoritesOnly: self.favoritesOnly, rarity: self.rarity, sort: self.sort)
        ScrollView {
            VStack(spacing: 0) {
                DemoModeOffNotice(model: self.model)
                    .padding(.top, 34)
                self.filters
                    .padding(.top, 12)
                DemoRaritySummary(nfts: self.model.state.nfts)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                if items.isEmpty {
                    DemoEmptyState(symbol: "square.grid.2x2", title: self.model.state.nfts.isEmpty ? "No demo NFTs yet" : "Nothing matches", subtitle: self.model.state.nfts.isEmpty ? "Create a test NFT, add one from the control panel, or buy one on the demo market." : "Try other filters.")
                } else {
                    LazyVGrid(columns: self.columns, spacing: 12) {
                        ForEach(items) { nft in
                            NavigationLink(destination: DemoNFTDetailScreen(model: self.model, nftId: nft.id)) {
                                DemoNFTCard(nft: nft, image: self.model.image(for: nft.imageFileName))
                            }
                            .buttonStyle(DemoPressStyle())
                            .contextMenu {
                                self.contextMenu(nft)
                            }
                        }
                    }
                    .padding(16)
                }
            }
        }
        .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Demo NFTs")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    self.showCreate = true
                } label: {
                    Image(systemName: "plus")
                }
                .disabled(!self.model.state.demoModeEnabled)
            }
        }
        .demoScreen()
        .sheet(isPresented: self.$showCreate) {
            DemoNFTEditorSheet(model: self.model, mode: .create)
        }
    }

    @ViewBuilder
    private func contextMenu(_ nft: DemoNFT) -> some View {
        Button {
            self.model.perform { try self.model.store.toggleFavorite(nftId: nft.id) }
        } label: {
            Label(nft.isFavorite ? "Remove from Favorites" : "Add to Favorites", systemImage: nft.isFavorite ? "heart.slash" : "heart")
        }
        Button(role: .destructive) {
            self.model.perform { try self.model.store.removeNFT(id: nft.id) }
        } label: {
            Label("Delete Demo NFT", systemImage: "trash")
        }
    }

    private var filters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Menu {
                    Picker("Sort", selection: self.$sort) {
                        ForEach(DemoNFTSort.allCases, id: \.self) { sort in
                            Text(sort.title).tag(sort)
                        }
                    }
                } label: {
                    DemoChip(title: "Sort: \(self.sort.title)", systemImage: "arrow.up.arrow.down", isActive: true)
                }
                Menu {
                    Button("All collections") { self.collection = nil }
                    ForEach(DemoQueries.collectionNames(self.model.state.nfts), id: \.self) { name in
                        Button(name) { self.collection = name }
                    }
                } label: {
                    DemoChip(title: self.collection ?? "Collection", systemImage: "square.stack.3d.up", isActive: self.collection != nil)
                }
                Menu {
                    Button("Any rarity") { self.rarity = nil }
                    ForEach(DemoRarity.allCases.reversed(), id: \.self) { rarity in
                        Button(rarity.displayName) { self.rarity = rarity }
                    }
                } label: {
                    DemoChip(title: self.rarity?.displayName ?? "Rarity", systemImage: "sparkles", isActive: self.rarity != nil)
                }
                Button {
                    DemoHaptics.selection()
                    self.favoritesOnly.toggle()
                } label: {
                    DemoChip(title: "Favorites", systemImage: self.favoritesOnly ? "heart.fill" : "heart", isActive: self.favoritesOnly)
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

struct DemoChip: View {
    let title: String
    let systemImage: String
    let isActive: Bool

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: self.systemImage)
                .font(.system(size: 12, weight: .semibold))
            Text(self.title)
                .font(.system(size: 14, weight: .medium))
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .foregroundColor(self.isActive ? .white : .primary)
        .background(Capsule().fill(self.isActive ? Color.accentColor : Color(UIColor.secondarySystemGroupedBackground)))
    }
}

struct DemoRaritySummary: View {
    let nfts: [DemoNFT]

    var body: some View {
        let counts = DemoQueries.rarityCounts(self.nfts)
        HStack(spacing: 0) {
            ForEach(DemoRarity.allCases.reversed(), id: \.self) { rarity in
                VStack(spacing: 2) {
                    Text("\(counts[rarity] ?? 0)")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                    Text(rarity.displayName)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(DemoPalette.rarity(rarity))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 10)
        .demoCard(cornerRadius: 14)
    }
}

// MARK: - Detail

struct DemoNFTDetailScreen: View {
    @ObservedObject var model: DemoAssetsModel
    let nftId: UUID
    @Environment(\.presentationMode) private var presentationMode

    @State private var showEditor = false
    @State private var showSend = false
    @State private var showList = false
    @State private var showFullScreen = false
    @State private var confirmDelete = false

    var body: some View {
        Group {
            if let nft = self.model.nft(id: self.nftId) {
                self.content(nft)
            } else {
                DemoEmptyState(symbol: "shippingbox", title: "Not in your demo collection", subtitle: "This demo NFT was sent, listed or deleted.")
                    .demoScreen()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ nft: DemoNFT) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                DemoFlipCard(nft: nft, image: self.model.image(for: nft.imageFileName))
                    .frame(maxWidth: 340)
                    .padding(.horizontal, 30)
                    .padding(.top, 40)
                Text("Drag to tilt · tap to flip")
                    .font(.caption)
                    .foregroundColor(.secondary)
                HStack(spacing: 10) {
                    DemoActionButton(title: nft.isFavorite ? "Favorited" : "Favorite", symbol: nft.isFavorite ? "heart.fill" : "heart", color: .pink) {
                        self.model.perform { try self.model.store.toggleFavorite(nftId: nft.id) }
                    }
                    DemoActionButton(title: "Full screen", symbol: "arrow.up.left.and.arrow.down.right", color: .accentColor) {
                        self.showFullScreen = true
                    }
                    DemoActionButton(title: "Simulate send", symbol: "paperplane.fill", color: DemoPalette.ton) {
                        self.showSend = true
                    }
                    DemoActionButton(title: "List", symbol: "tag.fill", color: DemoPalette.success) {
                        self.showList = true
                    }
                }
                .padding(.horizontal, 16)
                self.attributes(nft)
                self.history(nft)
                Button(role: .destructive) {
                    self.confirmDelete = true
                } label: {
                    Label("Delete from demo collection", systemImage: "trash")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .demoCard(cornerRadius: 14)
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
        }
        .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(nft.title)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") {
                    self.showEditor = true
                }
            }
        }
        .demoScreen()
        .sheet(isPresented: self.$showEditor) {
            DemoNFTEditorSheet(model: self.model, mode: .edit(nft))
        }
        .sheet(isPresented: self.$showSend) {
            DemoRecipientSheet(title: "Simulated send", itemDescription: nft.title, initialRecipient: self.model.state.lastRecipient ?? "") { recipient in
                let failure = self.model.attempt { try self.model.store.simulateSendNFT(id: nft.id, toUsername: recipient) }
                if failure == nil {
                    let name = DemoAssetsStore.normalizeUsername(recipient) ?? recipient
                    self.model.showSuccess(symbol: nft.symbol, title: "Simulated send to @\(name)", subtitle: "\(nft.title) left your local demo collection.", accent: Color(demoHex: nft.backdrop.centerColor), localOnly: true)
                }
                return failure
            }
        }
        .sheet(isPresented: self.$showList) {
            DemoAmountSheet(title: "List on demo market", currency: .ton, actionTitle: "List", presets: [nft.estimatedValue, nft.estimatedValue * 2]) { price, _ in
                let failure = self.model.attempt { try self.model.store.createListing(nftId: nft.id, price: price) }
                if failure == nil {
                    self.model.showSuccess(symbol: "🏷️", title: "Listed on the demo market", subtitle: "\(nft.title) for \(DemoFormat.amountWithTicker(price, .ton)) (demo).", accent: DemoPalette.success, localOnly: false)
                }
                return failure
            }
        }
        .fullScreenCover(isPresented: self.$showFullScreen) {
            DemoNFTFullScreen(nft: nft, image: self.model.image(for: nft.imageFileName))
        }
        .alert("Delete this demo NFT?", isPresented: self.$confirmDelete) {
            Button("Delete", role: .destructive) {
                self.model.perform { try self.model.store.removeNFT(id: nft.id) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("It is removed from the local demo collection only.")
        }
    }

    private func attributes(_ nft: DemoNFT) -> some View {
        VStack(spacing: 0) {
            DemoAttributeRow(title: "Collection", value: nft.collection, share: nil)
            Divider().padding(.leading, 16)
            DemoAttributeRow(title: "Model", value: nft.model, share: nft.rarity.permille)
            Divider().padding(.leading, 16)
            DemoAttributeRow(title: "Backdrop", value: nft.backdrop.name, share: nil)
            Divider().padding(.leading, 16)
            DemoAttributeRow(title: "Symbol", value: nft.symbol, share: nil)
            Divider().padding(.leading, 16)
            HStack {
                Text("Rarity").foregroundColor(.secondary)
                Spacer()
                DemoRarityPill(rarity: nft.rarity)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            Divider().padding(.leading, 16)
            DemoAttributeRow(title: "Demo value", value: DemoFormat.amountWithTicker(nft.estimatedValue, .ton), share: nil)
            Divider().padding(.leading, 16)
            DemoAttributeRow(title: "In collection since", value: DemoFormat.date(nft.createdAt), share: nil)
        }
        .demoCard()
        .overlay(alignment: .topTrailing) {
            DemoBadge(size: .small).offset(x: -10, y: -8)
        }
        .padding(.horizontal, 16)
    }

    private func history(_ nft: DemoNFT) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("DEMO HISTORY")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 16)
                .padding(.bottom, 6)
            VStack(spacing: 0) {
                ForEach(nft.history) { entry in
                    HStack(alignment: .top, spacing: 12) {
                        Circle()
                            .fill(Color.accentColor)
                            .frame(width: 8, height: 8)
                            .padding(.top, 6)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.detail)
                                .font(.subheadline)
                            Text(DemoFormat.date(entry.date))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }
            }
            .demoCard()
        }
        .padding(.horizontal, 16)
    }
}

private struct DemoAttributeRow: View {
    let title: String
    let value: String
    let share: Int?

    var body: some View {
        HStack {
            Text(self.title).foregroundColor(.secondary)
            Spacer()
            Text(self.value).fontWeight(.medium)
            if let share = self.share {
                Text("\(Double(share) / 10.0, specifier: "%.1f")%")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.accentColor.opacity(0.15)))
                    .foregroundColor(.accentColor)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

struct DemoNFTFullScreen: View {
    let nft: DemoNFT
    let image: UIImage?
    @Environment(\.presentationMode) private var presentationMode
    @State private var scale: CGFloat = 1

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            DemoArtworkView(backdrop: self.nft.backdrop, symbol: self.nft.symbol, image: self.image)
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .scaleEffect(self.scale)
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            self.scale = max(1, min(4, value))
                        }
                        .onEnded { _ in
                            withAnimation(.spring()) {
                                self.scale = 1
                            }
                        }
                )
                .padding(16)
            DemoWatermark()
            VStack {
                HStack {
                    DemoBadge(size: .large)
                    Spacer()
                    Button {
                        self.presentationMode.wrappedValue.dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 36, height: 36)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                }
                .padding(20)
                Spacer()
                VStack(spacing: 4) {
                    Text(self.nft.title)
                        .font(.title2.weight(.bold))
                    Text("\(self.nft.collection) · \(self.nft.rarity.displayName) · demo collectible")
                        .font(.subheadline)
                        .opacity(0.8)
                }
                .foregroundColor(.white)
                .padding(.bottom, 30)
            }
        }
        .statusBar(hidden: true)
    }
}

// MARK: - Create / edit

struct DemoNFTEditorSheet: View {
    enum Mode {
        case create
        case edit(DemoNFT)
    }

    @ObservedObject var model: DemoAssetsModel
    let mode: Mode
    @Environment(\.presentationMode) private var presentationMode

    @State private var name = ""
    @State private var collection = ""
    @State private var model3D = ""
    @State private var symbol = "💎"
    @State private var rarity: DemoRarity = .common
    @State private var backdropIndex = 0
    @State private var valueText = "1"
    @State private var image: UIImage?
    @State private var imageChanged = false
    @State private var showPicker = false
    @State private var failure: String?
    @State private var loaded = false

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack {
                        Spacer()
                        DemoArtworkView(backdrop: DemoCatalog.backdrops[self.backdropIndex], symbol: self.symbol.isEmpty ? "💎" : self.symbol, image: self.image)
                            .frame(width: 160, height: 160)
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .overlay(alignment: .topLeading) { DemoBadge(size: .small).padding(8) }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }
                Section(header: Text("Name")) {
                    TextField("Name", text: self.$name)
                    TextField("Collection", text: self.$collection)
                    TextField("Model", text: self.$model3D)
                    TextField("Symbol (emoji)", text: self.$symbol)
                }
                Section(header: Text("Attributes")) {
                    Picker("Rarity", selection: self.$rarity) {
                        ForEach(DemoRarity.allCases, id: \.self) { rarity in
                            Text(rarity.displayName).tag(rarity)
                        }
                    }
                    Picker("Backdrop", selection: self.$backdropIndex) {
                        ForEach(DemoCatalog.backdrops.indices, id: \.self) { index in
                            Text(DemoCatalog.backdrops[index].name).tag(index)
                        }
                    }
                    HStack {
                        Text("Demo value")
                        TextField("1", text: self.$valueText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                        Text("TON").foregroundColor(.secondary)
                    }
                }
                Section(header: Text("Picture"), footer: Text("Optional. The picture is copied into the local demo store only.")) {
                    Button(self.image == nil ? "Choose Picture…" : "Change Picture…") {
                        self.showPicker = true
                    }
                    if self.image != nil {
                        Button("Remove Picture", role: .destructive) {
                            self.image = nil
                            self.imageChanged = true
                        }
                    }
                }
                if self.isCreate {
                    Section {
                        Button("Randomize from demo catalog") {
                            self.randomize()
                        }
                    }
                }
                if let failure = self.failure {
                    Section {
                        Text(failure).foregroundColor(DemoPalette.danger)
                    }
                }
            }
            .navigationTitle(self.isCreate ? "New Test NFT" : "Edit Demo NFT")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { self.presentationMode.wrappedValue.dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(self.isCreate ? "Create" : "Save") { self.save() }
                }
            }
            .sheet(isPresented: self.$showPicker) {
                DemoPhotoPicker { picked in
                    if let picked {
                        self.image = picked
                        self.imageChanged = true
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear(perform: self.load)
    }

    private var isCreate: Bool {
        if case .create = self.mode {
            return true
        }
        return false
    }

    private func load() {
        guard !self.loaded else {
            return
        }
        self.loaded = true
        switch self.mode {
        case .create:
            self.randomize()
            self.name = ""
        case let .edit(nft):
            self.name = nft.name
            self.collection = nft.collection
            self.model3D = nft.model
            self.symbol = nft.symbol
            self.rarity = nft.rarity
            self.backdropIndex = DemoCatalog.backdrops.firstIndex(of: nft.backdrop) ?? 0
            self.valueText = DemoAmount.format(nft.estimatedValue, currency: .ton, groupingSeparator: "")
            self.image = self.model.image(for: nft.imageFileName)
        }
    }

    private func randomize() {
        var generator = SystemRandomNumberGenerator()
        let draft = DemoCatalog.randomDraft(using: &generator)
        self.name = draft.name
        self.collection = draft.collection
        self.model3D = draft.model
        self.symbol = draft.symbol
        self.rarity = draft.rarity
        self.backdropIndex = DemoCatalog.backdrops.firstIndex(of: draft.backdrop) ?? 0
        self.valueText = DemoAmount.format(draft.estimatedValue, currency: .ton, maxFractionDigits: 2, groupingSeparator: "")
    }

    private func save() {
        guard let value = DemoAmount.parse(self.valueText.isEmpty ? "0" : self.valueText, currency: .ton) else {
            self.failure = "Enter a demo value in TON."
            return
        }
        var fileName: String?
        if self.imageChanged, let image = self.image {
            let resized = DemoPhotoPicker.downscaled(image, maxSide: 1600)
            if let data = resized.jpegData(compressionQuality: 0.88) {
                fileName = self.model.store.saveImage(data)
            }
        }
        let backdrop = DemoCatalog.backdrops[self.backdropIndex]
        let symbol = self.symbol.trimmingCharacters(in: .whitespaces).isEmpty ? "💎" : String(self.symbol.trimmingCharacters(in: .whitespaces).prefix(2))
        switch self.mode {
        case .create:
            let draft = DemoNFTDraft(name: self.name, collection: self.collection, model: self.model3D.isEmpty ? "Custom" : self.model3D, backdrop: backdrop, symbol: symbol, rarity: self.rarity, estimatedValue: value, imageFileName: fileName)
            var created: DemoNFT?
            self.failure = self.model.attempt { created = try self.model.store.addNFT(draft) }
            if self.failure == nil, let created {
                self.presentationMode.wrappedValue.dismiss()
                self.model.showSuccess(symbol: created.symbol, title: "Test NFT created", subtitle: "\(created.title) was added to your local demo collection.", accent: Color(demoHex: backdrop.centerColor), localOnly: false)
            }
        case let .edit(nft):
            let removeImage = self.imageChanged && self.image == nil
            self.failure = self.model.attempt {
                try self.model.store.updateNFT(id: nft.id) { item in
                    item.name = self.name
                    item.collection = self.collection.isEmpty ? item.collection : self.collection
                    item.model = self.model3D.isEmpty ? item.model : self.model3D
                    item.symbol = symbol
                    item.rarity = self.rarity
                    item.backdrop = backdrop
                    item.estimatedValue = value
                    if let fileName {
                        item.imageFileName = fileName
                    } else if removeImage {
                        item.imageFileName = nil
                    }
                }
            }
            if self.failure == nil {
                DemoHaptics.success()
                self.presentationMode.wrappedValue.dismiss()
            }
        }
    }
}

/// The system photo picker; the picked picture never leaves the device.
struct DemoPhotoPicker: UIViewControllerRepresentable {
    let completion: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {
    }

    func makeCoordinator() -> Coordinator {
        return Coordinator(completion: self.completion)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let completion: (UIImage?) -> Void

        init(completion: @escaping (UIImage?) -> Void) {
            self.completion = completion
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else {
                self.completion(nil)
                return
            }
            let completion = self.completion
            provider.loadObject(ofClass: UIImage.self) { object, _ in
                let image = object as? UIImage
                DispatchQueue.main.async {
                    completion(image)
                }
            }
        }
    }

    static func downscaled(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let side = max(image.size.width, image.size.height)
        guard side > maxSide else {
            return image
        }
        let scale = maxSide / side
        let size = CGSize(width: floor(image.size.width * scale), height: floor(image.size.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
