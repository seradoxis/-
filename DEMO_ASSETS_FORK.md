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

## Where to find it in the app

- **Settings → Demo Assets** (row next to Premium / Stars). Opens the hub.
- **My Profile** (Settings → My Profile): "DEMO ASSETS · LOCAL ONLY" section with *Demo Collection* (opens the NFT
  grid) and *Demo Balances* (opens the hub).

Turn on **Demo Mode** in the hub or the control panel first; with it off, demo data is read-only.

## In Telegram's own screens

- **Gifts tab of any user profile**: demo gifts and collectibles use artwork from Telegram's public gift catalog and
  always show a red **DEMO** ribbon. Add them from the profile's **…** menu → **DEMO Gift**. They are stored in
  `native-gifts.json` next to the demo state and are shown on this device only. Tapping one shows a DEMO sheet
  (with Remove), never Telegram's real gift screen.
- **Settings → My Stars / TON rows**: demo balances are added after the real balance as `DEMO +…`.
- No verification badges, and the DEMO marks cannot be turned off.

## What is in the hub

| Section | What it does |
| --- | --- |
| Demo portfolio | Total of demo balances and NFT values at your demo rates, animated counters |
| Demo Gram / TON / Stars | Animated balance, interactive balance chart, test faucet, add any amount, simulated send to @username, operation cards. Stars also has simulated packages paid with demo TON |
| Demo NFTs | Grid with sort (newest / rarity / collection / value), filters (collection, rarity, favourites), context menu, detail page with a 3D tilt + flip card, attributes (collection, model, backdrop, symbol, rarity), history, full-screen view with pinch zoom, edit, delete, simulated send, list on the market. Create test NFTs with your own name, attributes and optional picture |
| Demo Market | Catalog of fictional sellers' listings, search, collection filter, price/rarity/recency sort, seller cards, listing page, simulated purchase for yourself or as a simulated send to @username, success animation, your listings (change price / remove), deal history |
| Demo Gifts | Your demo gifts and a demo catalog, rarity filter, wrapped-gift opening animation, simulated send, convert to demo Stars, history |
| Control Panel | NFT, Gram, TON, Stars, Gifts and Market control (add / delete / rename / set rarity / move to collection / simulated send; credit / set exact / reset balances; add / edit / delete gifts; create test listing / change price / delete / simulate purchase or sale; regenerate market), demo rates, erase all demo data |

## Code layout

- `submodules/TelegramUI/Components/DemoAssets/DemoAssetsCore`: models, `DemoAssetsStore`, file persistence,
  catalog, queries. Foundation only. Tests: `Tests/DemoAssetsCoreTests.swift` (14 tests).
- `submodules/TelegramUI/Components/DemoAssets/DemoAssetsUI`: SwiftUI screens (iOS 15+, Liquid Glass on iOS 26+),
  `DemoAssetsUI.makeController(...)` entry point.
- Changes to Telegram's own files (all marked "Fork addition"):
  - `PeerInfo/PeerInfoScreen/BUILD`: dependency on `DemoAssetsUI`.
  - `PeerInfoScreen.swift`: two `PeerInfoSettingsSection` cases.
  - `PeerInfoSettingsItems.swift`: the Settings row.
  - `PeerInfoProfileItems.swift`: the own-profile rows.
  - `PeerInfoScreenSettingsActions.swift`: presents the demo area.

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
