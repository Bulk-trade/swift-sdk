// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BulkSDK",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "BulkSDK", targets: ["BulkSDK"]),
    ],
    targets: [
        .target(name: "BulkSDK"),
    ]
)
