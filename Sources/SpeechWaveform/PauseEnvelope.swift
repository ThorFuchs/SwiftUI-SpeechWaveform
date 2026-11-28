import Foundation

/// Finite visual settling of the last displayed envelope, not audio data.
struct PauseEnvelope: Equatable, Sendable {
    static let duration: TimeInterval = 0.24
    let frame: WaveformFrame
    let startedAt: TimeInterval

    func frame(at time: TimeInterval) -> WaveformFrame {
        let elapsed = time - startedAt
        let remaining = elapsed.isFinite ? max(0, min(1, 1 - elapsed / Self.duration)) : 0
        return WaveformFrame(frame.levels.map { $0 * remaining * remaining })
    }
}
