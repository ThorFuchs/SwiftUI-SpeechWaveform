#if os(macOS) && canImport(SwiftUI)
import XCTest
import SwiftUI
import SpeechWaveform

final class NativeViewTests: XCTestCase {
    @MainActor
    func testPublicViewRendersAllPresets() throws {
        for preset in WaveformPreset.allCases {
            for state in [WaveformState.idle, .buffering, .playing, .paused] {
                for source in [WaveformSource.activity, .measured(WaveformFrame([0, 0.5, 1]))] {
                    let view = SpeechWaveformView(state: state, source: source, preset: preset, tint: .blue)
                        .frame(width: 240)
                        .environment(\.accessibilityReduceMotion, true)
                    let renderer = ImageRenderer(content: view)
                    renderer.scale = 1
                    let image = try XCTUnwrap(renderer.cgImage)
                    XCTAssertEqual(image.width, 240)
                    XCTAssertEqual(image.height, Int(preset.height))
                }
            }
        }
    }
}
#endif
