import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// Stars or Gram: add, remove, set or reset the local demo balance, and see its history.
struct VisualLabCurrencyScreen: View {
    @ObservedObject var model: VisualLabModel
    let currency: DemoCurrency

    @State private var amountText = ""
    @State private var confirmReset = false
    @FocusState private var amountFocused: Bool

    private var quickAmounts: [Int64] {
        switch self.currency {
        case .stars:
            return [100, 500, 1_000, 5_000, 10_000, 50_000]
        case .gram, .ton:
            return [1, 10, 100, 1_000, 10_000, 100_000]
        }
    }

    private var parsedAmount: Int64? {
        guard let value = DemoAmount.parse(self.amountText, currency: self.currency), value > 0 else {
            return nil
        }
        return value
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                self.balanceCard

                VisualLabSectionTitle(title: "Amount")
                VStack(spacing: 14) {
                    HStack {
                        DemoCurrencyIcon(currency: self.currency, size: 26)
                        TextField("0", text: self.$amountText)
                            .keyboardType(self.currency == .stars ? .numberPad : .decimalPad)
                            .font(.system(size: 22, weight: .semibold, design: .rounded))
                            .focused(self.$amountFocused)
                        if !self.amountText.isEmpty {
                            Button(action: {
                                self.amountText = ""
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 52)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(UIColor.tertiarySystemFill)))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(self.quickAmounts, id: \.self) { value in
                                let minor = value * self.currency.unitsPerWhole
                                VisualLabChip(title: DemoAmount.format(minor, currency: self.currency), isSelected: self.parsedAmount == minor) {
                                    self.amountText = DemoAmount.format(minor, currency: self.currency, groupingSeparator: "")
                                }
                            }
                        }
                    }

                    VisualLabPrimaryButton(title: "Add \(self.currency.displayName)", symbol: "plus", color: DemoPalette.color(self.currency), isEnabled: self.parsedAmount != nil) {
                        if let amount = self.parsedAmount {
                            self.model.add(self.currency, amount: amount)
                            self.amountFocused = false
                        }
                    }
                    HStack(spacing: 10) {
                        VisualLabSecondaryButton(title: "Remove", symbol: "minus", isEnabled: self.parsedAmount != nil) {
                            if let amount = self.parsedAmount {
                                self.model.remove(self.currency, amount: amount)
                                self.amountFocused = false
                            }
                        }
                        VisualLabSecondaryButton(title: "Set Balance", symbol: "pencil", isEnabled: DemoAmount.parse(self.amountText, currency: self.currency) != nil) {
                            if let value = DemoAmount.parse(self.amountText, currency: self.currency) {
                                self.model.set(self.currency, to: value)
                                self.amountFocused = false
                            }
                        }
                    }
                    VisualLabSecondaryButton(title: "Reset to Zero", symbol: "arrow.counterclockwise", color: .red, isEnabled: self.model.balance(self.currency) != 0) {
                        self.confirmReset = true
                    }
                }
                .padding(14)
                .demoCard(cornerRadius: 18)

                VisualLabSectionTitle(title: "History")
                let transactions = self.model.state.transactions(for: self.currency)
                if transactions.isEmpty {
                    DemoEmptyState(symbol: "clock", title: "No changes yet", subtitle: "Local changes to your demo \(self.currency.displayName) show up here.")
                        .demoCard(cornerRadius: 18)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(transactions.prefix(100).enumerated()), id: \.element.id) { index, transaction in
                            if index > 0 {
                                Divider().padding(.leading, 14)
                            }
                            VisualLabHistoryRow(transaction: transaction)
                        }
                    }
                    .demoCard(cornerRadius: 18)
                }
            }
            .padding(16)
        }
        .visualLabBackground()
        .navigationTitle(self.currency.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Reset \(self.currency.displayName)?", isPresented: self.$confirmReset, titleVisibility: .visible) {
            Button("Reset \(self.currency.displayName)", role: .destructive) {
                self.model.reset(self.currency)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Sets the demo balance to zero. Real balances are not affected.")
        }
    }

    private var balanceCard: some View {
        VStack(spacing: 8) {
            DemoCurrencyIcon(currency: self.currency, size: 56)
            DemoCountingText(value: Double(self.model.balance(self.currency)), format: DemoFormat.animatedAmount(self.currency))
                .font(.system(size: 38, weight: .bold, design: .rounded))
                .animation(.easeOut(duration: 0.6), value: self.model.balance(self.currency))
            HStack(spacing: 6) {
                DemoBadge(size: .small)
                Text("\(self.currency.displayName) · local simulation")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .demoCard(cornerRadius: 18)
    }
}

struct VisualLabHistoryRow: View {
    let transaction: DemoTransaction

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: self.transaction.amount >= 0 ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                .font(.system(size: 24))
                .foregroundColor(self.transaction.amount >= 0 ? DemoPalette.success : DemoPalette.danger)
            VStack(alignment: .leading, spacing: 2) {
                Text(self.transaction.title)
                    .font(.system(size: 15, weight: .medium))
                    .lineLimit(1)
                Text(DemoFormat.date(self.transaction.date))
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(DemoAmount.signedDisplay(self.transaction.amount, currency: self.transaction.currency))
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(self.transaction.amount >= 0 ? DemoPalette.success : .primary)
                DemoBadge(size: .small)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}
