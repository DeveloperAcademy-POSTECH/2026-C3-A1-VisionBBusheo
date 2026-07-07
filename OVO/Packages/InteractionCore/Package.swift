// swift-tools-version:6.2
// 손-캐릭터 인터랙션(터치/쓰다듬기) 판정 로직 패키지.
// RealityKit에 의존하지 않는 순수 로직만 담아 macOS에서 swift test로 검증한다.

import PackageDescription

let package = Package(
    name: "InteractionCore",
    platforms: [
        .visionOS(.v26),
        .macOS(.v26),
        .iOS(.v26),
        .tvOS(.v26)
    ],
    products: [
        .library(
            name: "InteractionCore",
            targets: ["InteractionCore"]),
    ],
    targets: [
        .target(
            name: "InteractionCore",
            dependencies: [],
            swiftSettings: [
                .enableUpcomingFeature("MemberImportVisibility")
            ]),
        .testTarget(
            name: "InteractionCoreTests",
            dependencies: ["InteractionCore"]),
    ]
)
