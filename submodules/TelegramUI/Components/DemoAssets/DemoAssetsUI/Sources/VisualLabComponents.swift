import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// Scales a little while pressed, like Telegram's own buttons.
struct VisualLabPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// A full-width filled button.
struct VisualLabPrimaryButton: View {
    let title: String
    var symbol: String?
    var color: Color = .accentColor
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: {
            DemoHaptics.tap()
            self.action()
        }) {
            HStack(spacing: 8) {
                if let symbol = self.symbol {
                    Image(systemName: symbol)
                }
                Text(self.title)
            }
            .font(.system(size: 17, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(self.isEnabled ? self.color : Color.gray.opacity(0.5)))
        }
        .buttonStyle(VisualLabPressStyle())
        .disabled(!self.isEnabled)
    }
}

/// A smaller tinted button for secondary actions.
struct VisualLabSecondaryButton: View {
    let title: String
    var symbol: String?
    var color: Color = .accentColor
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: {
            DemoHaptics.tap()
            self.action()
        }) {
            HStack(spacing: 6) {
                if let symbol = self.symbol {
                    Image(systemName: symbol)
                }
                Text(self.title)
            }
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(self.isEnabled ? self.color : .gray)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill((self.isEnabled ? self.color : Color.gray).opacity(0.14)))
        }
        .buttonStyle(VisualLabPressStyle())
        .disabled(!self.isEnabled)
    }
}

/// A selectable capsule (quick amounts, filters).
struct VisualLabChip: View {
    let title: String
    var isSelected: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: {
            DemoHaptics.selection()
            self.action()
        }) {
            Text(self.title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(self.isSelected ? .white : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(self.isSelected ? Color.accentColor : Color(UIColor.tertiarySystemFill)))
        }
        .buttonStyle(VisualLabPressStyle())
    }
}

/// A label / value row in a detail card.
struct VisualLabInfoRow: View {
    let title: String
    let value: String
    var detail: String?

    var body: some View {
        HStack {
            Text(self.title)
                .foregroundColor(.secondary)
            Spacer()
            Text(self.value)
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
            if let detail = self.detail, !detail.isEmpty {
                Text(detail)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.accentColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.accentColor.opacity(0.14)))
            }
        }
        .font(.system(size: 16))
        .padding(.vertical, 10)
    }
}

/// A gift tile: catalog artwork with the DEMO ribbon, title and a caption.
struct VisualLabGiftTile: View {
    let environment: VisualLabEnvironment
    let entry: DemoNativeGift
    let title: String
    let caption: String

    var body: some View {
        VStack(spacing: 6) {
            VisualLabArtwork(environment: self.environment, entry: self.entry)
                .aspectRatio(1.0, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            Text(self.title)
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(1)
            Text(self.caption)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
    }
}

/// The toast at the bottom of Visual Lab.
struct VisualLabToastView: View {
    let toast: VisualLabToast

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: self.toast.symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(.accentColor)
            Text(self.toast.text)
                .font(.system(size: 15, weight: .medium))
                .lineLimit(2)
            Spacer(minLength: 0)
            DemoBadge(size: .small)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .demoGlass(cornerRadius: 18)
        .shadow(color: Color.black.opacity(0.12), radius: 16, x: 0, y: 6)
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }
}

/// Header of a section in a Visual Lab screen.
struct VisualLabSectionTitle: View {
    let title: String

    var body: some View {
        Text(self.title.uppercased())
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
            .padding(.top, 8)
    }
}

/// The line under every Visual Lab screen title.
struct VisualLabLocalLine: View {
    var text: String = "Local visual simulation on this device"

    var body: some View {
        HStack(spacing: 6) {
            DemoBadge(size: .small)
            Text(self.text)
                .font(.system(size: 13))
                .foregroundColor(.secondary)
        }
    }
}

extension View {
    /// Telegram-like grouped background.
    func visualLabBackground() -> some View {
        self.background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
    }
}

enum VisualLabFormat {
    static func stars(_ value: Int64) -> String {
        return "⭐️ " + DemoAmount.format(value, currency: .stars)
    }
}
