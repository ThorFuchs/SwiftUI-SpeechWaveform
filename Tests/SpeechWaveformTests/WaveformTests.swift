import XCTest
@testable import SpeechWaveform

final class WaveformTests: XCTestCase {
    func testFrameSanitizesAndPreservesOrder() {
        XCTAssertEqual(WaveformFrame([-1, 0.25, 2, .nan, .infinity]).levels,
                       [0, 0.25, 1, 0, 0])
    }
    func testResamplingEmptyAndSingleValue() {
        XCTAssertEqual(WaveformFrame([]).resampled(to: 3).levels, [0, 0, 0])
        XCTAssertEqual(WaveformFrame([0.4]).resampled(to: 3).levels, [0.4, 0.4, 0.4])
        XCTAssertEqual(WaveformFrame([0.4]).resampled(to: 0).levels, [])
    }
    func testResamplingPreservesPeaksWhenDownsampling() {
        XCTAssertEqual(WaveformFrame([0, 1, 0, 0.5, 0, 0.2]).resampled(to: 3).levels,
                       [1, 0.5, 0.2])
        XCTAssertEqual(WaveformFrame([0, 1]).resampled(to: 3).levels, [0, 0.5, 1])
    }
    func testHistoryIsZeroPaddedAndChronologicalAcrossWrap() {
        var history = WaveformHistory(capacity: 3)
        XCTAssertEqual(history.frame.levels, [0, 0, 0])
        history.append(0.1)
        XCTAssertEqual(history.frame.levels, [0, 0, 0.1])
        history.append(0.2); history.append(0.3); history.append(0.4)
        XCTAssertEqual(history.frame.levels, [0.2, 0.3, 0.4])
        history.reset()
        XCTAssertEqual(history.frame.levels, [0, 0, 0])
    }
    func testHistoryClampsInvalidCapacityAndValues() {
        var history = WaveformHistory(capacity: 0)
        XCTAssertEqual(history.capacity, 1)
        history.append(.nan)
        XCTAssertEqual(history.frame.levels, [0])
        history.append(2)
        XCTAssertEqual(history.frame.levels, [1])
    }
    func testPCMEnvelope() {
        XCTAssertEqual(PCMEnvelope.rms([Float]()), 0)
        XCTAssertEqual(PCMEnvelope.rms([Float(0), 0]), 0)
        XCTAssertEqual(PCMEnvelope.rms([Float(1), -1]), 1)
        XCTAssertEqual(PCMEnvelope.rms([Float(1), 0]), sqrt(0.5), accuracy: 1e-12)
        XCTAssertEqual(PCMEnvelope.peak([Float(-0.8), 0.2]), 0.8, accuracy: 1e-6)
        XCTAssertEqual(PCMEnvelope.rms([Float.nan, .infinity]), 0)
        XCTAssertEqual(PCMEnvelope.rms([Float(2)]), 1)
    }
    func testDecibelMapping() {
        XCTAssertEqual(PCMEnvelope.displayLevel(amplitude: 0), 0)
        XCTAssertEqual(PCMEnvelope.displayLevel(amplitude: 1), 1)
        XCTAssertEqual(PCMEnvelope.displayLevel(amplitude: 0.01, floorDB: -80), 0.5, accuracy: 1e-12)
        XCTAssertEqual(PCMEnvelope.displayLevel(amplitude: 0.001, floorDB: -40), 0)
        XCTAssertEqual(PCMEnvelope.displayLevel(amplitude: .nan), 0)
        XCTAssertEqual(PCMEnvelope.displayLevel(amplitude: 0.1, floorDB: .nan),
                       PCMEnvelope.displayLevel(amplitude: 0.1))
    }
    func testSyntheticIsDeterministicBoundedAndTimeVarying() {
        let a = ActivityEnvelope.frame(at: 10, barCount: 61)
        XCTAssertEqual(a, ActivityEnvelope.frame(at: 10, barCount: 61))
        XCTAssertNotEqual(a, ActivityEnvelope.frame(at: 10.1, barCount: 61))
        XCTAssertEqual(a.levels.count, 61)
        XCTAssertTrue(a.levels.allSatisfy { (0...1).contains($0) })
        XCTAssertGreaterThan(a.levels.max()! - a.levels.min()!, 0.1)
        XCTAssertEqual(ActivityEnvelope.frame(at: .nan, barCount: 0).levels, [])
    }
    func testSyntheticHistoryMovesFromRightToLeft() {
        let a = ActivityEnvelope.frame(at: 10, barCount: 5, historyDuration: 4)
        let b = ActivityEnvelope.frame(at: 11, barCount: 5, historyDuration: 4)
        XCTAssertEqual(Array(a.levels.dropFirst()), Array(b.levels.dropLast()))
    }
    func testPresentationNeverFabricatesMeasuredLevels() {
        let p = WaveformPresentation(preset: .compact)
        let zero = WaveformFrame(Array(repeating: 0, count: p.preset.barCount))
        XCTAssertEqual(p.frame(source: .measured(WaveformFrame([])), state: .playing, at: 8), zero)
        XCTAssertEqual(p.frame(source: .measured(WaveformFrame([0])), state: .playing, at: 8), zero)
        for state in [WaveformState.idle, .paused, .buffering] {
            XCTAssertEqual(p.frame(source: .activity, state: state, at: 8), zero)
            XCTAssertEqual(p.frame(source: .measured(WaveformFrame([1])), state: state, at: 8), zero)
        }
    }
    func testReduceMotionIsStaticAndSuppressesMeasuredMotion() {
        let p = WaveformPresentation(preset: .expanded)
        let a = p.frame(source: .activity, state: .playing, at: 8, reduceMotion: true)
        let b = p.frame(source: .activity, state: .playing, at: 9, reduceMotion: true)
        XCTAssertEqual(a, b)
        XCTAssertEqual(p.frame(source: .measured(WaveformFrame([1])), state: .playing, at: 8, reduceMotion: true),
                       p.frame(source: .measured(WaveformFrame([0])), state: .playing, at: 9, reduceMotion: true))
    }
    func testPresentationRespectsPresetAndMeasuredSource() {
        for preset in WaveformPreset.allCases {
            let p = WaveformPresentation(preset: preset)
            XCTAssertEqual(p.frame(source: .measured(WaveformFrame([0.5])), state: .playing, at: 0).levels,
                           Array(repeating: 0.5, count: preset.barCount))
            XCTAssertEqual(p.frame(source: .activity, state: .playing, at: 10).levels.count, preset.barCount)
        }
    }
}
