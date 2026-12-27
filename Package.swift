// swift-tools-version: 6.3
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "IPtProxy",
    platforms: [.iOS(.v15), .macOS(.v12)],
    products: [
        .library(
            name: "IPtProxy",
            targets: ["IPtProxy"]
        ),
    ],
    targets: [
        .binaryTarget(
            name: "IPtProxy",
            url: "https://github.com/tladesignz/IPtProxy/releases/download/5.11.0/IPtProxy.xcframework.zip",
            checksum: "725bbbf50328c0e1617204f4c2232ba9850080bb36146a68be663057fb1934bd"
        ),
    ],
    swiftLanguageModes: [.v6]
)