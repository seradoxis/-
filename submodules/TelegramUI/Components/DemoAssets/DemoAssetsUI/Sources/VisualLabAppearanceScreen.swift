import Foundation
import UIKit
import SwiftUI
import DemoAssetsCore

/// The test badge on the user's own profile. It is a text pill that always says DEMO, not a verification mark.
struct VisualLabAppearanceScreen: View {
    @ObservedObject var model: VisualLabModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                self.preview

                VStack(spacing: 0) {
                    Toggle(isOn: Binding(get: { self.model.appearance.badgeEnabled }, set: { value in
                        var appearance = self.model.appearance
                        appearance.badgeEnabled = value
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            self.model.setAppearance(appearance)
                        }
                    })) {
                        Text("Show test badge on my profile")
                            .font(.system(size: 17))
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 50)
                }
                .demoCard(cornerRadius: 14)

                VisualLabSectionTitle(title: "Style")
                VStack(spacing: 0) {
                    ForEach(Array(DemoLabAppearance.Style.allCases.enumerated()), id: \.element) { index, style in
                        if index > 0 {
                            Divider().padding(.leading, 52)
                        }
                        Button(action: {
                            var appearance = self.model.appearance
                            appearance.style = style
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                self.model.setAppearance(appearance)
                            }
                        }) {
                            HStack(spacing: 14) {
                                Circle()
                                    .fill(Color(demoHex: style.color))
                                    .frame(width: 24, height: 24)
                                    .overlay(Text(style.symbol).font(.system(size: 12)))
                                Text(style.title)
                                    .foregroundColor(.primary)
                                Spacer()
                                if self.model.appearance.style == style {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(.accentColor)
                                }
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 48)
                            .contentShape(Rectangle())
                        }
                    }
                }
                .demoCard(cornerRadius: 14)

                Text("The badge appears next to your status on your own profile, on this device only. It is a test label that always says DEMO; it is not Telegram's verification and nobody else sees it.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 4)
            }
            .padding(16)
        }
        .visualLabBackground()
        .navigationTitle("Profile Appearance")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var preview: some View {
        VStack(spacing: 10) {
            Circle()
                .fill(LinearGradient(colors: [Color(demoHex: 0x7CC3FF), Color(demoHex: 0x3D8BF2)], startPoint: .top, endPoint: .bottom))
                .frame(width: 84, height: 84)
                .overlay(Image(systemName: "person.fill").font(.system(size: 36)).foregroundColor(.white))
            Text("Your Name")
                .font(.system(size: 22, weight: .semibold))
            HStack(spacing: 8) {
                Text("online")
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
                if self.model.appearance.badgeEnabled {
                    Text(self.model.appearance.badgeText)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color(demoHex: self.model.appearance.style.color)))
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .demoCard(cornerRadius: 18)
    }
}
