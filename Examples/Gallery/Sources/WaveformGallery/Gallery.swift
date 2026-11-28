import SwiftUI
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import SpeechWaveform

/// A real, offscreen SwiftUI rendering of the public view. No screen capture
/// permission, audio device, app data or screenshot of the host desktop.
@main
struct WaveformGallery {
    @MainActor
    static func main() throws {
        guard CommandLine.arguments.count == 2 else {
            throw GalleryError.usage
        }
        let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for dark in [false, true] {
            let content = GalleryPanel(dark: dark)
                .environment(\.colorScheme, dark ? .dark : .light)
            let renderer = ImageRenderer(content: content)
            renderer.scale = 2
            guard let image = renderer.cgImage else { throw GalleryError.render }
            let url = directory.appendingPathComponent(dark ? "native-dark.png" : "native-light.png")
            guard let destination = CGImageDestinationCreateWithURL(
                url as CFURL, UTType.png.identifier as CFString, 1, nil
            ) else { throw GalleryError.render }
            CGImageDestinationAddImage(destination, image, nil)
            guard CGImageDestinationFinalize(destination) else { throw GalleryError.render }
            print("\(url.lastPathComponent): \(image.width) × \(image.height)")
        }
    }

    enum GalleryError: Error { case usage, render }
}

private struct GalleryPanel: View {
    let dark: Bool
    private var sample: WaveformFrame {
        WaveformFrame([0, 0.12, 0.55, 0.95, 0.31, 0.1, 0.04, 0.7, 1, 0.22, 0])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 5) {
                Text("SpeechWaveform").font(.system(size: 25, weight: .semibold))
                Text("Native SwiftUI · \(dark ? "Dark" : "Light")")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 13) {
                ForEach(WaveformPreset.allCases, id: \.rawValue) { preset in
                    Text("\(preset.rawValue.capitalized) · \(preset.barCount) bars")
                        .font(.caption).foregroundStyle(.secondary)
                    SpeechWaveformView(state: .playing, preset: preset, tint: .teal)
                        .frame(width: preset == .compact ? 100 : preset == .medium ? 240 : 400)
                }
                Divider()
                Text("Measured source · example samples").font(.caption).foregroundStyle(.secondary)
                SpeechWaveformView(state: .playing, source: .measured(sample),
                                   preset: .medium, tint: .orange)
                    .frame(width: 400)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(dark ? Color.white.opacity(0.06) : Color.black.opacity(0.04),
                        in: RoundedRectangle(cornerRadius: 16))
            Text("Procedural activity and supplied amplitude history")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 480, alignment: .leading)
        .background(dark ? Color(red: 0.08, green: 0.11, blue: 0.13) : Color.white)
    }
}
