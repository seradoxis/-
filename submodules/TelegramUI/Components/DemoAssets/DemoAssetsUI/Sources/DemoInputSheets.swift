import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// Asks for an amount in a currency. Used for credits, exact balances, sends and prices.
struct DemoAmountSheet: View {
    let title: String
    let currency: DemoCurrency
    let actionTitle: String
    var presets: [Int64] = []
    var asksForRecipient: Bool = false
    var initialRecipient: String = ""
    /// Returns nil on success, or the message to show.
    let onSubmit: (Int64, String?) -> String?

    @Environment(\.presentationMode) private var presentationMode
    @State private var text = ""
    @State private var recipient = ""
    @State private var invalid = false
    @State private var failure: String?

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Amount"), footer: self.footer) {
                    HStack {
                        DemoCurrencyIcon(currency: self.currency, size: 26)
                        TextField("0", text: self.$text)
                            .keyboardType(self.currency == .stars ? .numberPad : .decimalPad)
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                        Text(self.currency.ticker)
                            .foregroundColor(.secondary)
                    }
                    if !self.validPresets.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(self.validPresets, id: \.self) { preset in
                                    Button(DemoFormat.amount(preset, self.currency)) {
                                        DemoHaptics.selection()
                                        self.text = DemoAmount.format(preset, currency: self.currency, groupingSeparator: "")
                                    }
                                    .buttonStyle(.bordered)
                                }
                            }
                        }
                    }
                }
                if self.asksForRecipient {
                    Section(header: Text("Recipient (local simulation)"), footer: Text("The demo only records this username on this device. Nobody is contacted and nothing is delivered.")) {
                        HStack {
                            Text("@").foregroundColor(.secondary)
                            TextField("username", text: self.$recipient)
                                .textInputAutocapitalization(.never)
                                .disableAutocorrection(true)
                        }
                    }
                }
                Section {
                    HStack {
                        DemoBadge()
                        Text("Demo \(self.currency.displayName) only exist in this app's local demo store.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle(self.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        self.presentationMode.wrappedValue.dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(self.actionTitle) {
                        self.submit()
                    }
                    .disabled(self.text.isEmpty)
                }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            self.recipient = self.initialRecipient
        }
    }

    private var validPresets: [Int64] {
        return Array(Set(self.presets.filter { $0 > 0 })).sorted()
    }

    private var footer: some View {
        Group {
            if self.invalid {
                Text(self.currency == .stars ? "Enter a whole number of Stars." : "Enter an amount with up to 9 decimals.")
                    .foregroundColor(DemoPalette.danger)
            } else if let failure = self.failure {
                Text(failure)
                    .foregroundColor(DemoPalette.danger)
            } else {
                EmptyView()
            }
        }
    }

    private func submit() {
        guard let value = DemoAmount.parse(self.text, currency: self.currency), value > 0 else {
            self.invalid = true
            DemoHaptics.error()
            return
        }
        self.invalid = false
        let recipientValue = self.asksForRecipient ? self.recipient : nil
        if let failure = self.onSubmit(value, recipientValue) {
            self.failure = failure
        } else {
            self.failure = nil
            self.presentationMode.wrappedValue.dismiss()
        }
    }
}

/// Asks for a username for a simulated send.
struct DemoRecipientSheet: View {
    let title: String
    let itemDescription: String
    var initialRecipient: String = ""
    /// Returns nil on success, or the message to show.
    let onSubmit: (String) -> String?

    @Environment(\.presentationMode) private var presentationMode
    @State private var recipient = ""
    @State private var failure: String?

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Item")) {
                    HStack {
                        DemoBadge()
                        Text(self.itemDescription)
                    }
                }
                Section(header: Text("Recipient (local simulation)"), footer: Text(self.failure ?? "").foregroundColor(DemoPalette.danger)) {
                    HStack {
                        Text("@").foregroundColor(.secondary)
                        TextField("username", text: self.$recipient)
                            .textInputAutocapitalization(.never)
                            .disableAutocorrection(true)
                    }
                }
                Section {
                    DemoLocalOnlyNote()
                        .listRowInsets(EdgeInsets())
                }
            }
            .navigationTitle(self.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        self.presentationMode.wrappedValue.dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Simulate") {
                        if let failure = self.onSubmit(self.recipient) {
                            self.failure = failure
                            DemoHaptics.error()
                        } else {
                            self.presentationMode.wrappedValue.dismiss()
                        }
                    }
                    .disabled(self.recipient.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            self.recipient = self.initialRecipient
        }
    }
}
