load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")

# Visual Lab: SwiftUI screens for the local visual simulation (Stars, Gram, gifts, NFT, local market, test badge).
# Every value carries the DEMO mark; data comes only from DemoAssetsCore and the injected VisualLabEnvironment.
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
