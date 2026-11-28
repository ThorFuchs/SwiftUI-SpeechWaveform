// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WaveformGallery",
    platforms: [.macOS(.v13)],
    dependencies: [.package(name: "SwiftUI-SpeechWaveform", path: "../..")],
    targets: [
        .executableTarget(
            name: "WaveformGallery",
            dependencies: [.product(name: "SpeechWaveform", package: "SwiftUI-SpeechWaveform")]
        )
    ]
)
