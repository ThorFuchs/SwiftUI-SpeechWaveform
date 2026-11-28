import Foundation

/// Curves are time based, bounded, and independent of presentation cadence.
enum MotionCurve: Sendable {
    case linear, smooth

    func value(at progress: Double) -> Double {
        guard progress.isFinite else { return 1 }
        let t = min(1, max(0, progress))
        switch self {
        case .linear: return t
        case .smooth:
            // Quintic smootherstep: zero first and second derivative at both ends.
            return WaveformFrame.normalized(t * t * t * (t * (6 * t - 15) + 10))
        }
    }
}

struct FrameTransition: Sendable {
    let from: WaveformFrame
    let startedAt: TimeInterval
    let duration: TimeInterval
    let curve: MotionCurve

    var deadline: TimeInterval { startedAt + duration }

    func frame(towards target: WaveformFrame, at time: TimeInterval) -> WaveformFrame {
        guard time.isFinite, time < deadline else { return target }
        guard time > startedAt else { return from }
        let fraction = curve.value(at: (time - startedAt) / duration)
        return WaveformFrame(zip(from.levels, target.levels).map { a, b in a + (b - a) * fraction })
    }

    func resampled(to count: Int) -> Self {
        Self(from: from.resampled(to: count), startedAt: startedAt, duration: duration, curve: curve)
    }
}

/// Presentation-only motion. No audio clock, I/O, tasks, or SwiftUI dependency.
/// The host supplies a monotonic time; source switches do not mix provenance.
struct WaveformMotion: Sendable {
    struct Input: Equatable, Sendable {
        let state: WaveformState
        let source: WaveformSource
        let preset: WaveformPreset
        let reduceMotion: Bool
    }

    static let attackDuration: TimeInterval = 0.18
    static let measuredDuration: TimeInterval = 0.045
    private(set) var input: Input
    private var transition: FrameTransition?

    init(input: Input) { self.input = input }

    var deadline: TimeInterval? { transition?.deadline }

    func needsFrames(at time: TimeInterval) -> Bool {
        guard !input.reduceMotion else { return false }
        if input.state == .playing, input.source == .activity { return true }
        return time.isFinite && deadline.map { time < $0 } == true
    }

    func frame(at time: TimeInterval) -> WaveformFrame {
        let target = WaveformPresentation(preset: input.preset).frame(
            source: input.source, state: input.state, at: time, reduceMotion: input.reduceMotion)
        return transition?.frame(towards: target, at: time) ?? target
    }

    mutating func update(_ next: Input, at time: TimeInterval) {
        guard next != input else { return }
        let old = input
        let visible = frame(at: time)
        let prior = transition
        input = next
        transition = nil
        guard time.isFinite, !next.reduceMotion,
              next.state != .idle, next.state != .buffering else { return }

        let sameSourceKind = (old.source == .activity) == (next.source == .activity)
        let count = next.preset.barCount
        let rest = WaveformFrame(Array(repeating: 0, count: count))
        let start = sameSourceKind ? visible.resampled(to: count) : rest

        if next.state == .paused {
            guard sameSourceKind, !old.reduceMotion else { return }
            if old.state == .paused {
                // Late measured packets and preset changes must not extend a pause tail.
                if let prior, time < prior.deadline { transition = prior.resampled(to: count) }
            } else if old.state == .playing, start != rest {
                transition = PauseEnvelope(frame: start, startedAt: time).transition
            }
            return
        }

        // An absent measured packet is explicitly unavailable; do not hold or fabricate it.
        if case .measured(let measured) = next.source, measured.levels.isEmpty { return }
        let target = WaveformPresentation(preset: next.preset).frame(
            source: next.source, state: next.state, at: time)
        let isMeasuredUpdate = sameSourceKind && old.state == .playing && !old.reduceMotion
            && next.source != .activity && old.preset == next.preset
        if next.source != .activity, start == target { return }
        transition = FrameTransition(from: start, startedAt: time,
            duration: isMeasuredUpdate ? Self.measuredDuration : Self.attackDuration,
            curve: isMeasuredUpdate ? .linear : .smooth)
    }

    mutating func finish(at time: TimeInterval) {
        if let deadline, time >= deadline { transition = nil }
    }
}
