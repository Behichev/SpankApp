// swift-tools-version: 5.10

import Foundation
import PackageDescription

let packageRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
let helperInfoPlistPath = packageRoot
    .appendingPathComponent("Support/MotionAccessHelper-Info.plist")
    .path

let package = Package(
    name: "MotionAccessHelper",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "MotionAccessHelper",
            targets: ["MotionAccessHelper"]
        )
    ],
    targets: [
        .executableTarget(
            name: "MotionAccessHelper",
            path: "Sources/MotionAccessHelper",
            linkerSettings: [
                .unsafeFlags([
                    "-Xlinker", "-sectcreate",
                    "-Xlinker", "__TEXT",
                    "-Xlinker", "__info_plist",
                    "-Xlinker", helperInfoPlistPath
                ])
            ]
        )
    ]
)
