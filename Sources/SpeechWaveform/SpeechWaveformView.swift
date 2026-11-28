#if canImport(SwiftUI)
import SwiftUI
import Foundation

/// Decorative activity or measured-envelope indicator. Playback stays with the host.
public struct SpeechWaveformView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var previous: Input?
    @State private var settling: PauseEnvelope?

    private struct Input: Equatable {
        let state: WaveformState
        let source: WaveformSource
        let preset: WaveformPreset
    }

    private let input: Input
    private let tint: Color

    public init(state: WaveformState,
                source: WaveformSource = .activity,
                preset: WaveformPreset = .medium,
                tint: Color = .accentColor) {
        self.input = Input(state: state, source: source, preset: preset)
        self.tint = tint
    }

    private var isAnimating: Bool {
        guard !reduceMotion else { return false }
        return (input.state == .playing && input.source == .activity)
            || (input.state == .paused && settling != nil)
    }

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isAnimating)) { _ in
            waveform(at: ProcessInfo.processInfo.systemUptime)
        }
        .frame(height: CGFloat(input.preset.height))
        .accessibilityHidden(true)
        .allowsHitTesting(false)
        .onAppear { previous = input }
        .onChange(of: input) { next in
            if !reduceMotion, next.state == .paused, let old = previous,
               old.state == .playing, old.preset == next.preset,
               (old.source == .activity) == (next.source == .activity) {
                let now = ProcessInfo.processInfo.systemUptime
                let frame = WaveformPresentation(preset: old.preset).frame(
                    source: old.source, state: .playing, at: now)
                settling = PauseEnvelope(frame: frame, startedAt: now)
            } else if next.state != .paused || previous?.preset != next.preset
                        || previous.map({ ($0.source == .activity) != (next.source == .activity) }) == true {
                settling = nil
            }
            previous = next
        }
        .onChange(of: reduceMotion) { enabled in
            if enabled { settling = nil }
        }
        .task(id: settling?.startedAt) {
            guard let start = settling?.startedAt else { return }
            try? await Task.sleep(nanoseconds: 260_000_000)
            guard !Task.isCancelled, settling?.startedAt == start else { return }
            settling = nil
        }
        .onDisappear { settling = nil; previous = nil }
    }

    private func waveform(at time: TimeInterval) -> some View {
        let presentation = WaveformPresentation(preset: input.preset)
        let frame: WaveformFrame
        if !reduceMotion, input.state == .paused, let settling {
            frame = settling.frame(at: time)
        } else {
            frame = presentation.frame(source: input.source, state: input.state,
                                       at: time, reduceMotion: reduceMotion)
        }
        return Canvas { context, size in
            guard size.width > 0, size.height > 0, !frame.levels.isEmpty else { return }
            let pitch = size.width / CGFloat(frame.levels.count)
            let barWidth = min(6, pitch * 0.52)
            let minimumHeight = min(size.height, max(1, barWidth))
            let maximumHeight = max(minimumHeight, size.height * 0.92)
            var bars = Path()
            for (index, level) in frame.levels.enumerated() {
                let height = minimumHeight + CGFloat(level) * (maximumHeight - minimumHeight)
                let x = CGFloat(index) * pitch + (pitch - barWidth) / 2
                let rect = CGRect(x: x, y: (size.height - height) / 2,
                                  width: barWidth, height: height)
                bars.addRoundedRect(in: rect, cornerSize: CGSize(width: barWidth / 2, height: barWidth / 2))
            }
            context.fill(bars, with: .color(tint))
        }
    }
}

#if DEBUG
private struct SpeechWaveformPreview: PreviewProvider {
    static var previews: some View { WaveformPreviewContent() }
}

private struct WaveformPreviewContent: View {
    @State private var playing = true
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button(playing ? "Pause" : "Play") { playing.toggle() }
            ForEach(WaveformPreset.allCases, id: \.rawValue) { preset in
                Text(preset.rawValue.capitalized)
                SpeechWaveformView(state: playing ? .playing : .paused, preset: preset)
            }
            Text("Measured envelope")
            SpeechWaveformView(state: playing ? .playing : .paused,
                source: .measured(WaveformFrame([0, 0.1, 0.5, 0.95, 0.3, 0.1, 0, 0.7, 1, 0.2, 0])),
                preset: .expanded)
        }
        .padding(24)
        .frame(width: 360)
    }
}
#endif
#endif
