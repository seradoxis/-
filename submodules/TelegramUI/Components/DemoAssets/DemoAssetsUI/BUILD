load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")

# SwiftUI screens for local demo assets: hub, Demo NFTs (3D flip cards), Demo Market, Demo Gram/TON/Stars,
# Demo Gifts and the control panel. Every screen carries the DEMO mark; data comes only from DemoAssetsCore.
swift_library(
    name = "DemoAssetsUI",
    module_name = "DemoAssetsUI",
    srcs = glob([
        "Sources/**/*.swift",
    ]),
    deps = [
        "//submodules/TelegramUI/Components/DemoAssets/DemoAssetsCore",
    ],
    visibility = [
        "//visibility:public",
    ],
)
