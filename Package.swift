// swift-tools-version: 6.0
// SPDX-License-Identifier: AGPL-3.0-only
import PackageDescription

// Linux deliberately resolves only the pure package and its tests. Storage needs CryptoKit and
// Security, and the forms need Core Graphics, so those targets exist only on Apple systems, where the
// macOS CI job builds and tests them. The app itself comes from project.yml, not from here.
var products: [Product] = [
    .library(name: "AdvocatraCore", targets: ["AdvocatraCore"])
]
var targets: [Target] = [
    .target(
        name: "AdvocatraCore",
        path: "AdvocatraCore",
        swiftSettings: [.swiftLanguageMode(.v6)]
    ),
    .testTarget(
        name: "AdvocatraCoreTests",
        dependencies: ["AdvocatraCore"],
        path: "AdvocatraCoreTests",
            exclude: ["Records"],
        swiftSettings: [.swiftLanguageMode(.v6)]
    ),
]

#if canImport(Darwin)
products.append(.library(name: "AdvocatraStorage", targets: ["AdvocatraStorage"]))
targets.append(
    .target(
        name: "AdvocatraStorage",
        dependencies: ["AdvocatraCore"],
        path: "AdvocatraStorage",
        swiftSettings: [.swiftLanguageMode(.v6)]
    )
)
targets.append(
    .testTarget(
        name: "AdvocatraStorageTests",
        dependencies: ["AdvocatraStorage", "AdvocatraCore"],
        path: "AdvocatraStorageTests",
        exclude: ["Age"],
        swiftSettings: [.swiftLanguageMode(.v6)]
    )
)
products.append(.library(name: "AdvocatraForms", targets: ["AdvocatraForms"]))
targets.append(
    .target(
        name: "AdvocatraForms",
        dependencies: ["AdvocatraCore"],
        path: "AdvocatraForms",
        // Not package resources: those become a target of their own, which the release build's
        // provisioning profile cannot sign. The app carries the PDFs (project.yml).
        exclude: ["Resources"],
        swiftSettings: [.swiftLanguageMode(.v6)]
    )
)
targets.append(
    .testTarget(
        name: "AdvocatraFormsTests",
        dependencies: ["AdvocatraForms", "AdvocatraCore"],
        path: "AdvocatraFormsTests",
        swiftSettings: [.swiftLanguageMode(.v6)]
    )
)
products.append(.library(name: "AdvocatraViews", targets: ["AdvocatraViews"]))
targets.append(
    .target(
        name: "AdvocatraViews",
        dependencies: ["AdvocatraCore"],
        path: "AdvocatraViews",
        swiftSettings: [.swiftLanguageMode(.v6)]
    )
)
targets.append(
    .testTarget(
        name: "AdvocatraViewsTests",
        dependencies: ["AdvocatraViews", "AdvocatraCore"],
        path: "AdvocatraViewsTests",
        swiftSettings: [.swiftLanguageMode(.v6)]
    )
)
#endif

let package = Package(
    name: "Advocatra",
    platforms: [.iOS("27.0"), .macOS(.v15)],
    products: products,
    targets: targets
)
