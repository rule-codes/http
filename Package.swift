// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "http",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(
            name: "HTTP",
            targets: ["HTTP"]
        ),
        .library(
            name: "HTTP Exchange",
            targets: ["HTTP Exchange"]
        ),
        .library(
            name: "HTTP Place",
            targets: ["HTTP Place"]
        ),
        .library(
            name: "HTTP Test",
            targets: ["HTTP Test"]
        ),
    ],
    traits: [
        .trait(name: "Exchange", description: "HTTP Exchange: a request and the response to it, written as redactable text, over RFC 6265 and RFC 9112"),
        .trait(name: "Place", description: "HTTP Place: where the host a request names sits under a domain, over RFC 1035 and RFC 3986"),
        .trait(name: "Test", description: "HTTP Test: the snapshot strategy of an HTTP exchange, over the package snapshot"),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-1035", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6265", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9110", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9112", branch: "main", traits: ["Coder"]),
        .package(url: "https://github.com/rule-codes/snapshot", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "HTTP",
            dependencies: [
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
            ]
        ),
        .target(
            name: "HTTP Exchange",
            dependencies: [
                .target(name: "HTTP"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Exchange", "Test"])),
                .product(name: "IETF RFC 6265", package: "ietf-rfc-6265", condition: .when(traits: ["Exchange", "Test"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Exchange", "Test"])),
                .product(name: "IETF RFC 9112", package: "ietf-rfc-9112", condition: .when(traits: ["Exchange", "Test"])),
            ]
        ),
        .target(
            name: "HTTP Place",
            dependencies: [
                .target(name: "HTTP"),
                .product(name: "IETF RFC 1035", package: "ietf-rfc-1035", condition: .when(traits: ["Place"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["Place"])),
            ]
        ),
        .target(
            name: "HTTP Test",
            dependencies: [
                .target(name: "HTTP"),
                .target(name: "HTTP Exchange", condition: .when(traits: ["Test"])),
                .product(name: "Snapshot", package: "snapshot", condition: .when(traits: ["Test"])),
            ]
        ),
        .testTarget(
            name: "HTTP Place Tests",
            dependencies: [
                .target(name: "HTTP"),
                .target(name: "HTTP Place"),
                .product(name: "IETF RFC 1035", package: "ietf-rfc-1035", condition: .when(traits: ["Place"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["Place"])),
            ]
        ),
        .testTarget(
            name: "HTTP Tests",
            dependencies: [
                .target(name: "HTTP"),
                .target(name: "HTTP Exchange"),
                .target(name: "HTTP Test"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 6265", package: "ietf-rfc-6265", condition: .when(traits: ["Exchange", "Test"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Snapshot", package: "snapshot", condition: .when(traits: ["Test"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
