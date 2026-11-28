#if canImport(SwiftUI)
import SwiftUI
import Foundation

/// A native, decorative SwiftUI waveform for a host-owned playback session.
///
/// The default activity source is a procedural visualization, not a measurement.
/// Supply a measured source for caller-provided amplitude history aligned with
/// audible playback. The view respects Reduce Motion, pauses its timeline when
/// settled or in a background scene, and owns no playback engine or controls.
///
/// Set the width in the host layout. The preset specifies height and bar count.
/// Playback controls should expose their state to accessibility independently.
public struct SpeechWaveformView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var motion: WaveformMotion?

    private let state: WaveformState
    private let source: WaveformSource
    private let preset: WaveformPreset
    private let tint: Color

    /// Creates a waveform with a playback state, source, preset and tint.
    /// - Parameters:
    ///   - state: The current host playback state.
    ///   - source: Activity visualization or a normalized amplitude frame.
    ///   - preset: Bar count and nominal height.
    ///   - tint: Color resolved by SwiftUI in the surrounding environment.
    public init(state: WaveformState,
                source: WaveformSource = .activity,
                preset: WaveformPreset = .medium,
                tint: Color = .accentColor) {
        self.state = state
        self.source = source
        self.preset = preset
        self.tint = tint
    }

    private var input: WaveformMotion.Input {
        .init(state: state, source: source, preset: preset, reduceMotion: reduceMotion)
    }

    /// The native Canvas presentation driven by a system-scheduled timeline.
    public var body: some View {
        let now = ProcessInfo.processInfo.systemUptime
        let snapshot = resolvedMotion(at: now)
        // SwiftUI chooses the cadence; no fixed 30 Hz cap or independent display timer.
        let animating = scenePhase != .background && snapshot.needsFrames(at: now)
        TimelineView(.animation(minimumInterval: nil, paused: !animating)) { _ in
            waveform(frame: snapshot.frame(at: ProcessInfo.processInfo.systemUptime))
        }
        .frame(height: CGFloat(preset.height))
        .accessibilityHidden(true)
        .allowsHitTesting(false)
        .onAppear { motion = snapshot }
        .onChange(of: input) { next in
            // Commit the same timestamp used by the provisional render above.
            var updated = motion ?? WaveformMotion(input: next)
            updated.update(next, at: now)
            motion = updated
        }
        .task(id: snapshot.deadline) {
            await settle(deadline: snapshot.deadline)
        }
        .onDisappear { motion = nil }
    }

    private func resolvedMotion(at time: TimeInterval) -> WaveformMotion {
        var snapshot = motion ?? WaveformMotion(input: input)
        snapshot.update(input, at: time)
        return snapshot
    }

    @MainActor
    private func settle(deadline: TimeInterval?) async {
        guard let deadline else { return }
        // A single cancellable completion task, not a per-frame state mutation.
        while !Task.isCancelled {
            let remaining = deadline - ProcessInfo.processInfo.systemUptime
            if remaining <= 0 { break }
            do { try await Task.sleep(nanoseconds: UInt64(ceil(remaining * 1e9))) }
            catch { return }
        }
        guard !Task.isCancelled, var updated = motion, updated.deadline == deadline else { return }
        updated.finish(at: ProcessInfo.processInfo.systemUptime)
        motion = updated
    }

    private func waveform(frame: WaveformFrame) -> some View {
        Canvas { context, size in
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
                let radius = min(barWidth, height) / 2
                bars.addRoundedRect(in: rect, cornerSize: CGSize(width: radius, height: radius))
            }
            // One antialiased vector path, no per-bar SwiftUI view hierarchy.
            context.fill(bars, with: .color(tint))
        }
    }
}

#if DEBUG
@available(iOS 16.0, macOS 13.0, *)
#Preview("Motion Lab · Light") {
    WaveformPreviewContent()
        .preferredColorScheme(.light)
}

@available(iOS 16.0, macOS 13.0, *)
#Preview("Motion Lab · Dark") {
    WaveformPreviewContent()
        .preferredColorScheme(.dark)
}

private struct WaveformPreviewContent: View {
    @State private var state: WaveformState = .idle
    @State private var width = 300.0
    @State private var alternate = false

    private var measured: WaveformFrame {
        WaveformFrame(alternate ? [0.6, 0.2, 0, 0.7, 1, 0.2, 0, 0.4, 0.7, 0.3, 0.1]
                                : [0, 0.1, 0.5, 0.95, 0.3, 0.1, 0, 0.7, 1, 0.2, 0])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button(state == .playing ? "Pause" : "Play") {
                    state = state == .playing ? .paused : .playing
                }
                Button("Stop") { state = .idle }
                Button("Buffer") { state = .buffering }
                Spacer()
                Button("New sample") { alternate.toggle() }
            }
            HStack {
                Text("Width")
                Slider(value: $width, in: 100...340)
            }
            ForEach(WaveformPreset.allCases, id: \.rawValue) { preset in
                Text(preset.rawValue.capitalized).font(.caption).foregroundStyle(.secondary)
                SpeechWaveformView(state: state, preset: preset, tint: .teal)
                    .frame(width: min(width, preset == .compact ? 100 : width))
            }
            Text("Simulated measured packets").font(.caption).foregroundStyle(.secondary)
            SpeechWaveformView(state: state, source: .measured(measured), preset: .expanded, tint: .orange)
                .frame(width: width)
        }
        .padding(24)
        .frame(width: 400)
    }
}
#endif
#endif
