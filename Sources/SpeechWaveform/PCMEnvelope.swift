import Foundation

/// Scalar helpers for already decoded, normalized Float PCM samples.
/// Suitable for processing small windows on the caller's audio/analysis path.
/// Invalid samples are silence; values outside -1...1 are clipped.
public enum PCMEnvelope {
    private static func magnitude(_ sample: Float) -> Double {
        sample.isFinite ? min(1, abs(Double(sample))) : 0
    }

    /// Returns the root-mean-square amplitude of a PCM window, in 0...1.
    /// An empty window returns zero. Invalid samples count as silence.
    public static func rms<S: Collection>(_ samples: S) -> Double where S.Element == Float {
        guard !samples.isEmpty else { return 0 }
        var sum = 0.0
        var count = 0
        for sample in samples {
            let value = magnitude(sample)
            sum += value * value
            count += 1
        }
        return sqrt(sum / Double(count))
    }

    /// Returns the largest absolute sample amplitude, in 0...1.
    /// An empty window returns zero.
    public static func peak<S: Collection>(_ samples: S) -> Double where S.Element == Float {
        samples.reduce(0.0) { max($0, magnitude($1)) }
    }

    /// Map a linear full-scale amplitude to a perceptual 0...1 display level.
    /// This is not an SPL meter; the floor is in dBFS.
    /// - Parameters:
    ///   - amplitude: A normalized linear amplitude, such as the RMS of a PCM window.
    ///   - floorDB: The negative decibel floor; invalid values use −55 dBFS.
    /// - Returns: A bounded visual level, not a calibrated loudness measurement.
    public static func displayLevel(amplitude: Double, floorDB: Double = -55) -> Double {
        let value = WaveformFrame.normalized(amplitude)
        guard value > 0 else { return 0 }
        let floor = floorDB.isFinite && floorDB < 0 ? floorDB : -55
        let db = 20 * log10(value)
        return WaveformFrame.normalized(1 - db / floor)
    }
}
