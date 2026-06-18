// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "UwUcopi",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "UwUcopi",
            path: "Sources/UwUcopi",
            linkerSettings: [
                .linkedFramework("SwiftData"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("AppKit"),
                .linkedFramework("ServiceManagement"),
                .linkedFramework("Combine"),
            ]
        ),
        .testTarget(
            name: "UwUcopiTests",
            dependencies: ["UwUcopi"],
            path: "Sources/UwUcopiTests"
        ),
    ]
)
