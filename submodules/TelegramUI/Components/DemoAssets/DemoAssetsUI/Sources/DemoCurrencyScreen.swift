import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// Gram, TON or Stars: the demo balance, its chart, actions and operations.
struct DemoCurrencyScreen: View {
    @ObservedObject var model: DemoAssetsModel
    let currency: DemoCurrency

    private enum SheetKind: Identifiable {
        case credit
        case send

        var id: Int {
            switch self {
            case .credit:
                return 0
            case .send:
                return 1
            }
        }
    }

    @State private var sheet: SheetKind?
    @State private var incoming: String?
    @State private var incomingId = UUID()
    @State private var selectedTransaction: DemoTransaction?

    private var balance: Int64 {
        return self.model.state.balance(self.currency)
    }

    private var transactions: [DemoTransaction] {
        return self.model.state.transactions(for: self.currency)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                self.header
                    .padding(.top, 34)
                DemoModeOffNotice(model: self.model)
                    .padding(.top, 12)
                self.actions
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                DemoSectionHeader(title: "Balance chart", trailing: "Demo")
                DemoBalanceChart(points: DemoQueries.balanceSeries(self.model.state.transactions, currency: self.currency), currency: self.currency)
                    .frame(height: 180)
                    .padding(14)
                    .demoCard()
                    .padding(.horizontal, 16)
                if self.currency == .stars {
                    DemoSectionHeader(title: "Simulated Stars packages", trailing: "paid with demo TON")
                    self.starsPackages
                        .padding(.horizontal, 16)
                }
                DemoSectionHeader(title: "Operations", trailing: "\(self.transactions.count)")
                if self.transactions.isEmpty {
                    DemoEmptyState(symbol: "clock.arrow.circlepath", title: "No demo operations yet", subtitle: "Add demo \(self.currency.displayName) to see them here.")
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(self.transactions) { transaction in
                            Button {
                                self.selectedTransaction = transaction
                            } label: {
                                DemoTransactionRow(transaction: transaction)
                            }
                            .buttonStyle(.plain)
                            if transaction.id != self.transactions.last?.id {
                                Divider().padding(.leading, 64)
                            }
                        }
                    }
                    .demoCard()
                    .padding(.horizontal, 16)
                }
                Spacer(minLength: 40)
            }
        }
        .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Demo \(self.currency.displayName)")
        .navigationBarTitleDisplayMode(.inline)
        .demoScreen()
        .sheet(item: self.$sheet) { kind in
            self.sheetView(kind)
        }
        .sheet(item: self.$selectedTransaction) { transaction in
            DemoTransactionDetail(transaction: transaction)
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            ZStack {
                DemoCurrencyIcon(currency: self.currency, size: 64)
                    .shadow(color: DemoPalette.color(self.currency).opacity(0.5), radius: 16, y: 6)
                if let incoming = self.incoming {
                    DemoIncomingAmountBubble(text: incoming, color: DemoPalette.color(self.currency))
                        .id(self.incomingId)
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                DemoCountingText(value: Double(self.balance), format: DemoFormat.animatedAmount(self.currency))
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                Text(self.currency.ticker)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundColor(.secondary)
            }
            .animation(.easeOut(duration: 0.9), value: self.balance)
            HStack(spacing: 6) {
                DemoBadge()
                Text(self.valueLine)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var valueLine: String {
        switch self.currency {
        case .gram:
            return "≈ " + DemoAmount.formatUsdCents(DemoAmount.multiplyDivide(self.balance, self.model.state.rates.gramUsdCents, self.currency.unitsPerWhole)) + " at demo rate"
        case .ton:
            return "≈ " + DemoAmount.formatUsdCents(DemoAmount.multiplyDivide(self.balance, self.model.state.rates.tonUsdCents, self.currency.unitsPerWhole)) + " at demo rate"
        case .stars:
            return "Demo Stars balance"
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            DemoActionButton(title: "Add demo", symbol: "plus.circle.fill", color: DemoPalette.color(self.currency)) {
                self.sheet = .credit
            }
            DemoActionButton(title: "Test faucet", symbol: "drop.fill", color: DemoPalette.color(self.currency)) {
                self.faucet()
            }
            DemoActionButton(title: "Simulate send", symbol: "paperplane.fill", color: DemoPalette.color(self.currency)) {
                self.sheet = .send
            }
        }
    }

    private var faucetAmount: Int64 {
        switch self.currency {
        case .gram:
            return 100 * self.currency.unitsPerWhole
        case .ton:
            return 10 * self.currency.unitsPerWhole
        case .stars:
            return 250
        }
    }

    private func faucet() {
        let amount = self.faucetAmount
        if self.model.perform({ try self.model.store.credit(self.currency, amount: amount, note: "Test faucet") }) {
            DemoHaptics.success()
            self.incomingId = UUID()
            self.incoming = DemoAmount.signedDisplay(amount, currency: self.currency) + " · DEMO"
        }
    }

    private var starsPackages: some View {
        let packages: [Int64] = [100, 500, 1000, 2500, 10000]
        return VStack(spacing: 0) {
            ForEach(packages, id: \.self) { stars in
                Button {
                    self.buyStars(stars)
                } label: {
                    HStack {
                        DemoCurrencyIcon(currency: .stars, size: 30)
                        Text("\(DemoFormat.amount(stars, .stars)) demo Stars")
                            .font(.body.weight(.semibold))
                        Spacer()
                        Text(DemoFormat.amountWithTicker(self.model.store.tonCost(forStars: stars), .ton))
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(DemoPalette.ton)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if stars != packages.last {
                    Divider().padding(.leading, 58)
                }
            }
        }
        .demoCard()
    }

    private func buyStars(_ stars: Int64) {
        if self.model.perform({ try self.model.store.simulateStarsPurchase(stars: stars) }) {
            self.incomingId = UUID()
            self.incoming = "+\(DemoFormat.amount(stars, .stars)) ⭐️ · DEMO"
            self.model.showSuccess(symbol: "⭐️", title: "\(DemoFormat.amount(stars, .stars)) demo Stars added", subtitle: "Simulated purchase paid with demo TON. No App Store or other payment was made.", accent: DemoPalette.stars, localOnly: false)
        }
    }

    @ViewBuilder
    private func sheetView(_ kind: SheetKind) -> some View {
        switch kind {
        case .credit:
            DemoAmountSheet(title: "Add demo \(self.currency.displayName)", currency: self.currency, actionTitle: "Add", presets: self.presets) { amount, _ in
                let failure = self.model.attempt { try self.model.store.credit(self.currency, amount: amount, note: "Added manually") }
                if failure == nil {
                    self.incomingId = UUID()
                    self.incoming = DemoAmount.signedDisplay(amount, currency: self.currency) + " · DEMO"
                    DemoHaptics.success()
                }
                return failure
            }
        case .send:
            DemoAmountSheet(title: "Simulated send", currency: self.currency, actionTitle: "Simulate", asksForRecipient: true, initialRecipient: self.model.state.lastRecipient ?? "") { amount, recipient in
                let failure = self.model.attempt { try self.model.store.simulateSend(self.currency, amount: amount, toUsername: recipient ?? "") }
                if failure == nil {
                    let name = DemoAssetsStore.normalizeUsername(recipient ?? "") ?? ""
                    self.model.showSuccess(symbol: self.currency == .stars ? "⭐️" : "💠", title: "Simulated send to @\(name)", subtitle: "\(DemoFormat.amountWithTicker(amount, self.currency)) left your local demo balance.", accent: DemoPalette.color(self.currency), localOnly: true)
                }
                return failure
            }
        }
    }

    private var presets: [Int64] {
        let unit = self.currency.unitsPerWhole
        switch self.currency {
        case .gram:
            return [100 * unit, 1_000 * unit, 10_000 * unit, 100_000 * unit]
        case .ton:
            return [10 * unit, 100 * unit, 1_000 * unit, 10_000 * unit]
        case .stars:
            return [100, 1_000, 10_000, 100_000]
        }
    }
}

struct DemoActionButton: View {
    let title: String
    let symbol: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button {
            DemoHaptics.tap()
            self.action()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: self.symbol)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(self.color)
                Text(self.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .demoGlass(cornerRadius: 16)
        }
        .buttonStyle(DemoPressStyle())
    }
}

struct DemoPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct DemoTransactionRow: View {
    let transaction: DemoTransaction

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(self.tint.opacity(0.15))
                Image(systemName: self.symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(self.tint)
            }
            .frame(width: 38, height: 38)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(self.transaction.title)
                        .font(.system(size: 15, weight: .medium))
                        .lineLimit(1)
                    DemoBadge(size: .small)
                }
                Text([self.transaction.counterpartyLabel, DemoFormat.relative(self.transaction.date)].compactMap { $0 }.joined(separator: " · "))
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            if self.transaction.amount != 0 {
                Text(DemoAmount.signedDisplay(self.transaction.amount, currency: self.transaction.currency))
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(self.transaction.amount > 0 ? DemoPalette.success : .primary)
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var symbol: String {
        switch self.transaction.kind {
        case .demoCredit:
            return "plus"
        case .balanceAdjustment:
            return "slider.horizontal.3"
        case .balanceReset:
            return "arrow.counterclockwise"
        case .simulatedStarsPurchase:
            return "star"
        case .simulatedSend:
            return "paperplane"
        case .simulatedMarketPurchase:
            return "bag"
        case .simulatedMarketSale:
            return "tag"
        case .giftConverted:
            return "gift"
        }
    }

    private var tint: Color {
        return DemoPalette.color(self.transaction.currency)
    }
}

struct DemoTransactionDetail: View {
    let transaction: DemoTransaction
    @Environment(\.presentationMode) private var presentationMode

    var body: some View {
        NavigationView {
            List {
                Section {
                    VStack(spacing: 10) {
                        DemoBadge(size: .large)
                        DemoCurrencyIcon(currency: self.transaction.currency, size: 56)
                        if self.transaction.amount != 0 {
                            Text(DemoAmount.signedDisplay(self.transaction.amount, currency: self.transaction.currency))
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                        }
                        Text(self.transaction.title)
                            .font(.headline)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                Section(header: Text("Details")) {
                    DemoDetailRow(title: "Type", value: "Demo operation")
                    DemoDetailRow(title: "Date", value: DemoFormat.date(self.transaction.date))
                    DemoDetailRow(title: "Currency", value: "Demo \(self.transaction.currency.displayName)")
                    DemoDetailRow(title: "Balance after", value: DemoFormat.amountWithTicker(self.transaction.balanceAfter, self.transaction.currency))
                    if let counterparty = self.transaction.counterpartyLabel {
                        DemoDetailRow(title: "Counterparty", value: counterparty)
                    }
                    if !self.transaction.note.isEmpty {
                        Text(self.transaction.note)
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                }
                Section {
                    DemoLocalOnlyNote()
                        .listRowInsets(EdgeInsets())
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Demo operation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        self.presentationMode.wrappedValue.dismiss()
                    }
                }
            }
            .demoScreen()
        }
        .navigationViewStyle(.stack)
    }
}

struct DemoDetailRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(self.title)
                .foregroundColor(.secondary)
            Spacer()
            Text(self.value)
                .multilineTextAlignment(.trailing)
        }
    }
}

/// A line chart of a demo balance, with a drag to read values.
struct DemoBalanceChart: View {
    let points: [(date: Date, value: Int64)]
    let currency: DemoCurrency
    @State private var selectedIndex: Int?

    var body: some View {
        GeometryReader { geometry in
            if self.points.count < 2 {
                VStack(spacing: 6) {
                    Image(systemName: "chart.xyaxis.line")
                        .font(.system(size: 30))
                        .foregroundColor(.secondary)
                    Text("The chart appears after two demo operations.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
            } else {
                let locations = self.locations(in: geometry.size)
                ZStack(alignment: .topLeading) {
                    self.fillPath(locations, height: geometry.size.height)
                        .fill(LinearGradient(colors: [DemoPalette.color(self.currency).opacity(0.35), DemoPalette.color(self.currency).opacity(0.0)], startPoint: .top, endPoint: .bottom))
                    self.linePath(locations)
                        .stroke(DemoPalette.color(self.currency), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    if let index = self.selectedIndex, index < locations.count {
                        let location = locations[index]
                        Path { path in
                            path.move(to: CGPoint(x: location.x, y: 0))
                            path.addLine(to: CGPoint(x: location.x, y: geometry.size.height))
                        }
                        .stroke(Color.secondary.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                        Circle()
                            .fill(DemoPalette.color(self.currency))
                            .frame(width: 10, height: 10)
                            .position(location)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(DemoFormat.amountWithTicker(self.points[index].value, self.currency))
                                .font(.caption.weight(.bold))
                            Text(DemoFormat.date(self.points[index].date))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding(6)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                        .offset(x: min(max(0, location.x - 60), geometry.size.width - 130), y: 0)
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let step = geometry.size.width / CGFloat(max(1, self.points.count - 1))
                            let index = Int((value.location.x / step).rounded())
                            let clamped = max(0, min(self.points.count - 1, index))
                            if clamped != self.selectedIndex {
                                DemoHaptics.selection()
                                self.selectedIndex = clamped
                            }
                        }
                        .onEnded { _ in
                            withAnimation(.easeOut(duration: 0.2)) {
                                self.selectedIndex = nil
                            }
                        }
                )
            }
        }
    }

    private func locations(in size: CGSize) -> [CGPoint] {
        let values = self.points.map { Double($0.value) }
        let minValue = min(0, values.min() ?? 0)
        let maxValue = max(values.max() ?? 1, minValue + 1)
        let step = size.width / CGFloat(max(1, values.count - 1))
        return values.enumerated().map { index, value in
            let y = size.height - CGFloat((value - minValue) / (maxValue - minValue)) * (size.height - 12) - 6
            return CGPoint(x: CGFloat(index) * step, y: y)
        }
    }

    private func linePath(_ locations: [CGPoint]) -> Path {
        var path = Path()
        guard let first = locations.first else {
            return path
        }
        path.move(to: first)
        for index in 1 ..< locations.count {
            let previous = locations[index - 1]
            let current = locations[index]
            let middle = CGPoint(x: (previous.x + current.x) / 2, y: (previous.y + current.y) / 2)
            path.addQuadCurve(to: middle, control: CGPoint(x: (previous.x + middle.x) / 2, y: previous.y))
            path.addQuadCurve(to: current, control: CGPoint(x: (middle.x + current.x) / 2, y: current.y))
        }
        return path
    }

    private func fillPath(_ locations: [CGPoint], height: CGFloat) -> Path {
        var path = self.linePath(locations)
        if let last = locations.last, let first = locations.first {
            path.addLine(to: CGPoint(x: last.x, y: height))
            path.addLine(to: CGPoint(x: first.x, y: height))
            path.closeSubpath()
        }
        return path
    }
}
