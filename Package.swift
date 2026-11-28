// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SwiftUI-SpeechWaveform",
    platforms: [.macOS(.v13), .iOS(.v16)],
    products: [.library(name: "SpeechWaveform", targets: ["SpeechWaveform"])],
    targets: [
        .target(name: "SpeechWaveform"),
        .testTarget(name: "SpeechWaveformTests", dependencies: ["SpeechWaveform"])
    ]
)
