load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library", "swift_test")

# Local-only demo assets (NFTs, gifts, Gram/TON, Stars, market). Foundation only: no Telegram account state,
# no network. Every value it holds is shown with a DEMO mark (see DemoBranding).
swift_library(
    name = "DemoAssetsCore",
    module_name = "DemoAssetsCore",
    srcs = glob([
        "Sources/**/*.swift",
    ]),
    copts = [
        "-warnings-as-errors",
    ],
    visibility = [
        "//visibility:public",
    ],
)

# Host (macOS) test. Run with
# `./build-input/bazel-9.2.0-darwin-arm64 test //submodules/TelegramUI/Components/DemoAssets/DemoAssetsCore:DemoAssetsCoreTests`
# or `swift test` in this folder.
swift_test(
    name = "DemoAssetsCoreTests",
    srcs = glob([
        "Tests/**/*.swift",
    ]),
    copts = [
        "-warnings-as-errors",
    ],
    deps = [
        ":DemoAssetsCore",
    ],
)
