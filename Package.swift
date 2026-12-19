// swift-tools-version: 6.4
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

import PackageDescription

let package = Package(
    name: "swift-httpdate",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "HTTPDate", targets: ["HTTPDate"])
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-docc-plugin.git", from: "1.4.0")
    ],
    targets: [
        .target(name: "HTTPDate"),
        .testTarget(name: "HTTPDateTests", dependencies: ["HTTPDate"])
    ]
)
