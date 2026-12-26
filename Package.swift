// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "Habit",
    dependencies: [
        .package(name: "Jynx", path: "../Jynx"),
        .package(name: "LCommon", path: "../LCommon"),
        // Not used in code: it provides the `swift package js` plugin that Scripts/run-web.sh
        // needs (SwiftPM only offers command plugins of direct dependencies). Keep the version
        // in step with Jynx's Package.swift.
        .package(url: "https://github.com/swiftwasm/JavaScriptKit", exact: "0.65.0"),
    ],
    targets: [
        .executableTarget(
            name: "Habit",
            dependencies: [
                .product(name: "Jynx", package: "Jynx"),
                .product(name: "JynxUI2", package: "Jynx"),
                .product(name: "LCommon", package: "LCommon"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ],
            plugins: [
                .plugin(name: "JynxShaders", package: "Jynx"),
            ]
        ),
    ]
)
