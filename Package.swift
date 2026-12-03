// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RANavigationBar",
    platforms: [
        .iOS(.v13)
    ],
    products: [
        .library(
            name: "RANavigationBar",
            targets: ["RANavigationBar"]
        ),
        .library(
            name: "RANavigationBarSwift",
            targets: ["RANavigationBarSwift"]
        )
    ],
    targets: [
        .target(
            name: "RANavigationBar",
            path: "Sources/RANavigationBar",
            resources: [
                .process("Resources")
            ],
            publicHeadersPath: "include",
            cSettings: [
                .headerSearchPath("include"),
                .headerSearchPath(".")
            ]
        ),
        .target(
            name: "RANavigationBarSwift",
            dependencies: ["RANavigationBar"],
            path: "Sources/RANavigationBarSwift"
        )
    ]
)
