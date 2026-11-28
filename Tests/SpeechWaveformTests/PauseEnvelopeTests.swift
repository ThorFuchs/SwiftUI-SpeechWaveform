import XCTest
@testable import SpeechWaveform

final class PauseEnvelopeTests: XCTestCase {
    func testStartsAtExactFrameAndSettlesAtDeadline() {
        let initial = WaveformFrame([0, 0.4, 1])
        let envelope = PauseEnvelope(frame: initial, startedAt: 10)
        XCTAssertEqual(envelope.frame(at: 9), initial)
        XCTAssertEqual(envelope.frame(at: 10), initial)
        let middle = envelope.frame(at: 10.12).levels
        XCTAssertEqual(middle[0], 0)
        XCTAssertEqual(middle[1], 0.1, accuracy: 1e-10)
        XCTAssertEqual(middle[2], 0.25, accuracy: 1e-10)
        XCTAssertEqual(envelope.frame(at: 10.24).levels, [0, 0, 0])
        XCTAssertEqual(envelope.frame(at: 11).levels, [0, 0, 0])
    }

    func testNoInvalidTimeOrUnboundedAnimation() {
        let envelope = PauseEnvelope(frame: WaveformFrame([1]), startedAt: 0)
        XCTAssertEqual(envelope.frame(at: .nan).levels, [0])
        XCTAssertEqual(envelope.frame(at: .infinity).levels, [0])
        XCTAssertEqual(envelope.frame(at: 0.24).levels, [0])
    }

    func testDecayMonotoneAndNoInventedAmplitude() {
        let initial = WaveformFrame([0, 0.2, 0.7, 1])
        let envelope = PauseEnvelope(frame: initial, startedAt: 0)
        var previous = initial.levels
        for i in 1...24 {
            let next = envelope.frame(at: Double(i) / 100).levels
            XCTAssertEqual(next[0], 0)
            XCTAssertTrue(zip(next, previous).allSatisfy { $0.0 <= $0.1 })
            previous = next
        }
    }
}
