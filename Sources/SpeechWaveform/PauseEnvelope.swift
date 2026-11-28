import Foundation

/// Finite visual settling of the last displayed envelope, not audio data.
struct PauseEnvelope: Equatable, Sendable {
    static let duration: TimeInterval = 0.24
    let frame: WaveformFrame
    let startedAt: TimeInterval

    var transition: FrameTransition {
        FrameTransition(from: frame, startedAt: startedAt, duration: Self.duration, curve: .smooth)
    }

    func frame(at time: TimeInterval) -> WaveformFrame {
        transition.frame(towards: WaveformFrame(Array(repeating: 0, count: frame.levels.count)), at: time)
    }
}
