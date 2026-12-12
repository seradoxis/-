# Demo Assets fork

This fork adds a local **Demo Assets** area to Telegram for iOS: demo NFTs, a demo market, demo Gram / TON / Stars
balances, demo gifts and a control panel. Everything in it is local demonstration data:

- stored only on the device, in `Application Support/DemoAssets/account-<peerId>/` (separate from Telegram's
  database, outside the shared app group, excluded from backup);
- never sent to Telegram's servers and never shown to other users;
- always marked **DEMO** (badge on every balance, card, listing, operation and success screen, plus a watermark
  and banner on every demo screen). There is no setting that hides the mark;
- simulated sends and purchases say they are local only and are not styled as payment receipts or blockchain
  confirmations.

Auth, chats, calls and messaging are untouched.

## Visual Lab

**Settings → Visual Lab** opens the local visual simulation (it replaced the old Demo Assets hub). Its home screen
has cards for **Stars**, **Gram**, **Gifts**, **NFT**, **Marketplace** and **Profile Appearance**, plus per-section
resets and a confirmed **Reset All**.

- **Stars / Gram**: amount field, quick amounts, Add, Remove, Set Balance, Reset, local history.
- **Gifts**: Telegram's real gift catalog (artwork, price, limited / upgradable filters), quantity, Add to My Profile,
  your demo gifts with details and Remove. Regular gifts are added without an upgrade.
- **NFT**: collectibles built from Telegram's upgradable gifts with real models, symbols and backdrops (rarity shown),
  shuffle, quantity, visual value, Remove.
- **Marketplace**: local lots (gifts and collectibles) bought with demo Stars after a confirmation. A bought lot goes
  to your profile and disappears from the market on this device only; **Restore Marketplace** brings lots back.
- **Profile Appearance**: a test badge pill ("🧪 Lab · DEMO") next to the status on your own profile.

Everything carries the DEMO mark and lives in `Application Support/DemoAssets/account-<id>/` (`state.json` for
balances and history, `native-gifts.json` for gifts, collectibles, market and badge). Nothing is sent to Telegram.

### Where it shows in Telegram's own screens

- **Gifts tab of any user profile**: demo gifts and collectibles with a red **DEMO** ribbon (this device only).
  Also addable from the profile's **…** menu → **DEMO Gift**. Tapping one shows a DEMO sheet, never the real gift screen.
- **Settings → My Stars / TON rows** and the **Stars / TON screens**: the demo balance next to the real one, marked DEMO.
- **Own profile header**: the Visual Lab test badge when it is on.
- No verification marks, and the DEMO marks cannot be turned off.

## Code layout

- `DemoAssets/DemoAssetsCore`: balances and history (`DemoAssetsStore`), Visual Lab gifts, collectibles, market and
  badge (`DemoNativeGiftsStore`), file persistence. Foundation only. Tests: `Tests/DemoAssetsCoreTests.swift` (16).
- `DemoAssets/DemoAssetsUI`: Visual Lab SwiftUI screens (iOS 15+), `DemoAssetsUI.makeController(...)`, and the
  `VisualLabEnvironment` protocol for Telegram's catalog and artwork.
- `PeerInfo/PeerInfoVisualMediaPaneNode`: `VisualLabTelegramEnvironment` (catalog, attributes, GiftItemComponent
  artwork), `DemoNativeGiftsBridge.swift` and the DEMO items in `GiftsListView.swift`.
- Other changes to Telegram's own files (all marked "Fork addition"): `PeerInfoData.swift` (Gifts tab for demo-only
  profiles), `PeerInfoScreen.swift` (section cases), `PeerInfoSettingsItems.swift` (Visual Lab row, balance rows),
  `PeerInfoScreenSettingsActions.swift` (presents Visual Lab), `PeerInfoScreenPerformButtonAction.swift` and
  `PeerInfoScreenDemoGifts.swift` (… menu), `PeerInfoHeaderNode.swift` / `PeerInfoSubtitleBadgeView.swift` (badge),
  `StarsTransactionsScreen.swift` (demo balance line), BUILD dependencies.

Settings v2 / Profile v2 (both off by default behind Debug Settings flags) are not wired; the default Settings and
profile screens are.

## Build on a Mac (unsigned / self-signed)

Requirements: macOS 27 with Xcode 27.1 (see `versions.json`; add `--overrideXcodeVersion` to use another Xcode),
Python 3, ~60 GB free disk. Bazel is downloaded by the build script.

1. Get your own `api_id` / `api_hash` at https://my.telegram.org/apps.
2. Make a configuration from the template:
   ```sh
   cp build-system/template_minimal_development_configuration.json build-system/deadgram-configuration.json
   ```
   Edit it: `bundle_id` → `org.<random hex from openssl rand -hex 8>.Telegram`, your `api_id` and `api_hash`,
   `team_id` → any 10-character string for an unsigned build (your real Team ID if you will sign it).
3. **Simulator build, no certificate at all:**
   ```sh
   python3 build-system/Make/Make.py --overrideXcodeVersion \
     --cacheDir="$HOME/telegram-bazel-cache" \
     generateProject \
     --configurationPath=build-system/deadgram-configuration.json \
     --codesigningInformationPath=build-system/fake-codesigning \
     --disableProvisioningProfiles
   ```
   Open the Xcode project it generates (the script prints its path), pick an iPhone simulator, Run.
   Or build from the command line (if this route complains about provisioning profiles for your bundle id, use
   the Xcode project above, which skips them):
   ```sh
   python3 build-system/Make/Make.py --overrideXcodeVersion \
     --cacheDir="$HOME/telegram-bazel-cache" \
     build \
     --configurationPath=build-system/deadgram-configuration.json \
     --codesigningInformationPath=build-system/fake-codesigning \
     --buildNumber=1 --configuration=debug_sim_arm64
   ```
   Output: `bazel-bin/Telegram/Telegram.ipa` (simulator). Install with
   `unzip -o bazel-bin/Telegram/Telegram.ipa -d /tmp/tg && xcrun simctl install booted /tmp/tg/Payload/Telegram.app`.
4. **Device IPA without your own certificate:** the same `build` command with `--configuration=release_arm64`
   produces `bazel-bin/Telegram/Telegram.ipa` signed with the repository's self-signed fake identity. iOS will not
   install it as is; re-sign it with your Apple ID in a sideloading tool (e.g. Sideloadly / AltStore) or with your
   own development profile. App extensions (widget, share, notifications) need their own profiles when re-signed.
5. Run the demo-store tests on the Mac:
   ```sh
   cd submodules/TelegramUI/Components/DemoAssets/DemoAssetsCore && swift test
   ```

Telegram asks forks not to use the name "Telegram" or its logo for a published app; change the display name and
icon before distributing.

## Visual Lab v2

- **Buy Demo** in Telegram's own gift shop (Send Gift → pick yourself or a friend): a glass button above the real
  one adds a local DEMO gift (or collectible when "upgrade" is on) to that profile. Nothing is paid or sent.
- **NFT builder** (Visual Lab → NFT → Add NFT, and the Upgrade button of a demo gift): gift → model → backdrop →
  symbol → number. The picked names are stored on the item, so the builder preview, the Visual Lab tile and the
  profile tile show the same collectible.
- **Local sale listings**: an NFT can get a price (detail sheet or builder). It shows on the profile tile and in
  Market → My Listings, only on this device.
- Gift and NFT sheets use Telegram's own animated gift header (GiftCompositionComponent) with a DEMO mark.
- Visual Lab home: balance hero card, quick actions and Telegram Settings icons. Six more test badge styles, all
  text pills that say DEMO.

## Visual Lab v3

- Gift and NFT sheets follow Telegram's gift screen layout (header, three actions, attribute table, OK), with a
  DEMO badge and a "not on the blockchain" note. No owner address, transfer or blockchain line.
- Gram / Stars screens: the demo balance is a DEMO line inside the first card (Gram: proceeds overview; Stars: a
  small card above the balance), with a ~$ value. The real balance number is unchanged.
- Visual Lab → DEMO Card: separate local card with its own demo Gram (moved from / back to the Visual Lab balance),
  draggable stickers from the user's demo gifts/NFT, backdrops only from Plush Pepe (VisualLabModel
  .cardBackdropCollections). Not Telegram's wallet, no address.
- Marketplace lots (GiftViewScreen, someone else's resale) get a "Buy Demo instead" link: adds a DEMO copy with the
  same model/symbol/backdrop/number to the user's own Gifts tab. The real lot is untouched.
