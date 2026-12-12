# DemoAssets (fork addition)

Local-only demo assets: NFTs, gifts, Gram/TON, Stars, a market and a control panel.

- `DemoAssetsCore`: models, the store (`DemoAssetsStore`), persistence, queries. Foundation only, host-testable:
  `swift test` in `DemoAssetsCore/`, or the `DemoAssetsCoreTests` bazel target.
- `DemoAssetsUI`: SwiftUI screens, presented full screen by `DemoAssetsUI.makeController`.
- Entry points in Telegram's code: Settings row (`PeerInfoSettingsItems.swift`, section `.demoAssets`), own
  profile rows (`PeerInfoProfileItems.swift`), and `PeerInfoScreenSettingsActions.swift` which presents the controller.

Rules that must hold:
- Data lives in `Application Support/DemoAssets/account-<peerId>/`, never in Postbox, never in the shared app group,
  excluded from backup, never sent over the network, never shown on other users' profiles.
- Every balance, NFT, gift, listing, operation and success screen shows the DEMO mark (`DemoBadge`,
  `demoScreen()`). There is no setting that hides it.
- Simulated sends and purchases say they are local only (`DemoBranding.localOnlyNotice`) and must not look like
  a real payment receipt or blockchain confirmation (no hashes, fees or "confirmed" wording).
- Do not touch auth, chats, calls or messaging from here.
