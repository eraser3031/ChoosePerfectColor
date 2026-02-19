// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "ChoosePerfectColor",
    platforms: [
        .iOS(.v15),
        .macOS(.v12)
    ],
    products: [
        .library(
            name: "ChoosePerfectColor",
            targets: ["ChoosePerfectColor"]
        ),
    ],
    targets: [
        .target(name: "ChoosePerfectColor"),
    ]
)
