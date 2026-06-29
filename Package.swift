// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RetainCycleChallenge",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
    ],
    products: [
        .executable(name: "RetainCycleGrader", targets: ["RetainCycleGrader"]),
    ],
    targets: [
        .target(
            name: "RetainCycle",
            path: ".",
            exclude: [
                "Sources",
                "Tests",
                "README.md",
                "retain_cycle_monitor.swift",
                ".github",
            ],
            sources: ["ChatScreen.swift"]
        ),
        .executableTarget(
            name: "RetainCycleGrader",
            dependencies: ["RetainCycle"],
            path: "Sources/RetainCycleGrader"
        ),
    ]
)
