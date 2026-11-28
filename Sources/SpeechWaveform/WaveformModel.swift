import Foundation

/// An amplitude envelope ordered from oldest (left) to newest (right).
/// Values are normalized to 0...1; non-finite values become zero.
public struct WaveformFrame: Sendable, Equatable {
    /// Normalized levels in chronological order (oldest first).
    public let levels: [Double]

    /// Creates a frame, clipping finite levels and replacing nonfinite values with zero.
    public init(_ levels: [Double]) {
        self.levels = levels.map(Self.normalized)
    }

    static func normalized(_ value: Double) -> Double {
        value.isFinite ? min(1, max(0, value)) : 0
    }

    /// Peak-preserving reduction; linear interpolation when expanding.
    /// - Parameter count: Number of output bars. Nonpositive counts produce an empty frame.
    /// - Returns: A frame containing the requested number of levels for positive counts.
    public func resampled(to count: Int) -> Self {
        guard count > 0 else { return Self([]) }
        guard !levels.isEmpty else { return Self(Array(repeating: 0, count: count)) }
        guard levels.count != count else { return self }
        if count < levels.count {
            return Self((0..<count).map { i in
                let lower = Int(Double(i) * Double(levels.count) / Double(count))
                let upper = min(levels.count, Int(Double(i + 1) * Double(levels.count) / Double(count)))
                return levels[lower..<max(lower + 1, upper)].max() ?? 0
            })
        }
        if levels.count == 1 {
            return Self(Array(repeating: levels[0], count: count))
        }
        return Self((0..<count).map { i in
            let position = Double(i) * Double(levels.count - 1) / Double(count - 1)
            let lower = min(levels.count - 1, Int(position))
            let upper = min(lower + 1, levels.count - 1)
            return levels[lower] + (levels[upper] - levels[lower]) * (position - Double(lower))
        })
    }
}

/// Fixed-size, zero-padded ring buffer. Keep it on the producer's isolation domain.
/// Append O(1); snapshot O(capacity). Not a synchronization primitive.
public struct WaveformHistory: Sendable {
    private var storage: [Double]
    private var next = 0
    /// Number of samples retained by the ring buffer.
    public var capacity: Int { storage.count }

    /// Creates a zero-filled history; capacity is clamped to at least one sample.
    public init(capacity: Int = 61) {
        storage = Array(repeating: 0, count: max(1, capacity))
    }

    /// Appends a normalized display level, replacing the oldest sample.
    public mutating func append(_ level: Double) {
        storage[next] = WaveformFrame.normalized(level)
        next = (next + 1) % capacity
    }

    /// An immutable chronological snapshot of retained levels, including initial zero padding.
    public var frame: WaveformFrame {
        WaveformFrame(Array(storage[next...]) + Array(storage[..<next]))
    }

    /// Resets all retained levels to zero without changing capacity.
    public mutating func reset() {
        storage = Array(repeating: 0, count: capacity)
        next = 0
    }
}

/// Host-owned playback lifecycle. This type does not operate an audio player.
public enum WaveformState: Sendable, Equatable {
    /// No active playback; renders the resting line.
    case idle
    /// Waiting for playback data; renders the resting line.
    case buffering
    /// Playback is active; displays the selected envelope source.
    case playing
    /// Playback is paused; the animated view settles to its resting line.
    case paused
}

/// Selects procedural activity or caller-provided amplitude history.
public enum WaveformSource: Sendable, Equatable {
    /// Decorative procedural envelope, not measured audio.
    case activity
    /// Caller supplies actual normalized amplitude history at playback time.
    case measured(WaveformFrame)
}

/// Built-in waveform densities and fixed heights, independent of the host's width.
public enum WaveformPreset: String, CaseIterable, Sendable {
    /// Fifteen bars and 24 points of height, suitable for a toolbar.
    case compact
    /// Thirty-five bars and 44 points of height, suitable for a compact player.
    case medium
    /// Sixty-one bars and 88 points of height, suitable for a full player.
    case expanded

    /// Number of rounded bars in this preset.
    public var barCount: Int {
        switch self {
        case .compact: 15
        case .medium: 35
        case .expanded: 61
        }
    }

    /// Nominal view height in points.
    public var height: Double {
        switch self {
        case .compact: 24
        case .medium: 44
        case .expanded: 88
        }
    }
}

/// Deterministic, continuously sampled procedural envelope.
/// Does not claim to represent speech samples, phonemes or actual pauses.
public enum ActivityEnvelope {
    /// Samples a decorative, deterministic activity envelope over a history window.
    /// - Parameters:
    ///   - time: Presentation time in seconds; nonfinite time uses zero.
    ///   - barCount: Number of output levels; nonpositive counts return an empty frame.
    ///   - historyDuration: Seconds of activity represented by the frame.
    /// - Returns: Normalized levels, oldest first. This is not a PCM measurement.
    public static func frame(at time: TimeInterval, barCount: Int,
                             historyDuration: TimeInterval = 2.4) -> WaveformFrame {
        guard barCount > 0 else { return WaveformFrame([]) }
        let t = time.isFinite ? time : 0
        let duration = historyDuration.isFinite ? max(0, historyDuration) : 2.4
        let divisor = Double(max(1, barCount - 1))
        return WaveformFrame((0..<barCount).map { i in
            let offset = Double(barCount - 1 - i) / divisor * duration
            return level(at: t - offset)
        })
    }

    private static func level(at t: Double) -> Double {
        guard t.isFinite else { return 0 }
        // Seconds on a bounded phase domain avoid loss of precision over long sessions.
        // Integer harmonics give a seamless 120-second wrap.
        let phase = t.truncatingRemainder(dividingBy: 120) * (2 * Double.pi / 120)
        let phrase = pow(0.5 + 0.5 * sin(phase * 41 + 0.7), 1.7)
        let syllable = pow(0.5 + 0.5 * sin(phase * 317 + 0.8 * sin(phase * 29)), 0.8)
        let texture = 0.5 + 0.5 * sin(phase * 193 + 0.4)
        return 0.025 + phrase * (0.14 + 0.58 * syllable + 0.24 * texture)
    }
}

/// Pure, testable selection of display data. No timer, audio device or global state.
public struct WaveformPresentation: Sendable {
    /// Preset used to resolve the output bar count.
    public let preset: WaveformPreset

    /// Creates a pure presentation resolver for a preset.
    public init(preset: WaveformPreset) { self.preset = preset }

    /// Resolves a target frame, without interpolation or playback side effects.
    /// - Parameters:
    ///   - source: Procedural activity or caller-provided amplitude history.
    ///   - state: Host playback state; nonplaying states return the resting frame.
    ///   - time: Presentation time in seconds.
    ///   - reduceMotion: Uses a fixed procedural frame or a resting measured frame.
    /// - Returns: The target frame at the preset's bar count.
    public func frame(source: WaveformSource, state: WaveformState,
                      at time: TimeInterval, reduceMotion: Bool = false) -> WaveformFrame {
        let count = preset.barCount
        guard state == .playing else { return restFrame }
        switch source {
        case .activity:
            return ActivityEnvelope.frame(at: reduceMotion ? 0 : time, barCount: count)
        case .measured(let frame):
            return reduceMotion ? restFrame : frame.resampled(to: count)
        }
    }

    private var restFrame: WaveformFrame {
        WaveformFrame(Array(repeating: 0, count: preset.barCount))
    }
}
