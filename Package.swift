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
            url: "https://github.com/tladesignz/IPtProxy/releases/download/5.10.0/IPtProxy.xcframework.zip",
            checksum: "b7a09fa7244f279b137fa4cdb654d01b9a7c11c5d52dba9a11ce2015aa3b1c92"
        ),
    ],
    swiftLanguageModes: [.v6]
)