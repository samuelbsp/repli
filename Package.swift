// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "Repli",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "Repli", targets: ["Repli"])
    ],
    targets: [
        .executableTarget(name: "Repli")
    ]
)
