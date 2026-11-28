import XCTest
@testable import SpeechWaveform

final class WaveformMotionTests: XCTestCase {
    private func input(_ state: WaveformState, _ source: WaveformSource = .activity,
                       preset: WaveformPreset = .compact, reduce: Bool = false) -> WaveformMotion.Input {
        .init(state: state, source: source, preset: preset, reduceMotion: reduce)
    }

    private func assertFrame(_ a: WaveformFrame, _ b: WaveformFrame,
                             file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(a.levels.count, b.levels.count, file: file, line: line)
        for (x, y) in zip(a.levels, b.levels) {
            XCTAssertEqual(x, y, accuracy: 1e-10, file: file, line: line)
        }
    }

    func testAttackStartsAtRestAndEndsAtLiveFrame() {
        var motion = WaveformMotion(input: input(.idle))
        let rest = motion.frame(at: 1)
        motion.update(input(.playing), at: 1)
        assertFrame(motion.frame(at: 1), rest)
        XCTAssertTrue(motion.needsFrames(at: 1))
        let end = try! XCTUnwrap(motion.deadline)
        assertFrame(motion.frame(at: end), ActivityEnvelope.frame(at: end, barCount: 15))
        motion.finish(at: end)
        XCTAssertNil(motion.deadline)
        XCTAssertTrue(motion.needsFrames(at: end))
    }

    func testPauseStartsAtVisibleFrameAndStopsSchedulingAtDeadline() {
        var motion = WaveformMotion(input: input(.playing))
        let old = motion.frame(at: 2)
        motion.update(input(.paused), at: 2)
        assertFrame(motion.frame(at: 2), old)
        let end = try! XCTUnwrap(motion.deadline)
        XCTAssertEqual(end - 2, 0.24, accuracy: 1e-12)
        XCTAssertTrue(motion.needsFrames(at: end - 0.01))
        XCTAssertFalse(motion.needsFrames(at: end))
        XCTAssertEqual(motion.frame(at: end).levels, Array(repeating: 0, count: 15))
        motion.finish(at: end)
        XCTAssertNil(motion.deadline)
    }

    func testRapidPauseResumeRetargetsFromVisibleFrame() {
        var motion = WaveformMotion(input: input(.idle))
        motion.update(input(.playing), at: 1)
        let attacking = motion.frame(at: 1.05)
        motion.update(input(.paused), at: 1.05)
        assertFrame(motion.frame(at: 1.05), attacking)
        let settling = motion.frame(at: 1.11)
        motion.update(input(.playing), at: 1.11)
        assertFrame(motion.frame(at: 1.11), settling)
        let end = try! XCTUnwrap(motion.deadline)
        assertFrame(motion.frame(at: end), ActivityEnvelope.frame(at: end, barCount: 15))
    }

    func testMeasuredInterpolationIsBoundedAndStopsAfterLastFrame() {
        var motion = WaveformMotion(input: input(.playing, .measured(WaveformFrame([0.2]))))
        XCTAssertFalse(motion.needsFrames(at: 1))
        motion.update(input(.playing, .measured(WaveformFrame([0.8]))), at: 1)
        let end = try! XCTUnwrap(motion.deadline)
        XCTAssertEqual(end - 1, 0.045, accuracy: 1e-12)
        assertFrame(motion.frame(at: 1), WaveformFrame(Array(repeating: 0.2, count: 15)))
        assertFrame(motion.frame(at: (1 + end) / 2), WaveformFrame(Array(repeating: 0.5, count: 15)))
        assertFrame(motion.frame(at: end), WaveformFrame(Array(repeating: 0.8, count: 15)))
        XCTAssertFalse(motion.needsFrames(at: end))
    }

    func testMeasuredRetargetFromCurrentFrameNotPreviousPacket() {
        var motion = WaveformMotion(input: input(.playing, .measured(WaveformFrame([0.2]))))
        motion.update(input(.playing, .measured(WaveformFrame([0.8]))), at: 1)
        let visible = motion.frame(at: 1.02)
        motion.update(input(.playing, .measured(WaveformFrame([0.1]))), at: 1.02)
        assertFrame(motion.frame(at: 1.02), visible)
        let end = try! XCTUnwrap(motion.deadline)
        assertFrame(motion.frame(at: end), WaveformFrame(Array(repeating: 0.1, count: 15)))
    }

    func testPausedMeasuredPacketsDoNotRestartDecay() {
        var motion = WaveformMotion(input: input(.playing, .measured(WaveformFrame([1]))))
        motion.update(input(.paused, .measured(WaveformFrame([1]))), at: 1)
        let oldDeadline = motion.deadline
        let visible = motion.frame(at: 1.1)
        motion.update(input(.paused, .measured(WaveformFrame([0.2]))), at: 1.1)
        XCTAssertEqual(motion.deadline, oldDeadline)
        assertFrame(motion.frame(at: 1.1), visible)
        XCTAssertFalse(motion.needsFrames(at: 1.3))
    }

    func testSwitchingSourceNeverLeaksSyntheticIntoMeasured() {
        var motion = WaveformMotion(input: input(.playing))
        motion.update(input(.playing, .measured(WaveformFrame([0.6]))), at: 1)
        XCTAssertEqual(motion.frame(at: 1).levels, Array(repeating: 0, count: 15))
        let end = try! XCTUnwrap(motion.deadline)
        assertFrame(motion.frame(at: end), WaveformFrame(Array(repeating: 0.6, count: 15)))
        motion.update(input(.playing, .measured(WaveformFrame([]))), at: end + 0.1)
        XCTAssertEqual(motion.frame(at: end + 0.1).levels, Array(repeating: 0, count: 15))
        XCTAssertNil(motion.deadline)
    }

    func testReduceMotionCancelsTransitionsImmediately() {
        var motion = WaveformMotion(input: input(.idle))
        motion.update(input(.playing), at: 1)
        motion.update(input(.playing, reduce: true), at: 1.05)
        XCTAssertNil(motion.deadline)
        XCTAssertFalse(motion.needsFrames(at: 1.05))
        assertFrame(motion.frame(at: 1.05), motion.frame(at: 100))
        motion.update(input(.playing, .measured(WaveformFrame([1])), reduce: true), at: 101)
        XCTAssertEqual(motion.frame(at: 101).levels, Array(repeating: 0, count: 15))
        XCTAssertFalse(motion.needsFrames(at: 101))
    }

    func testIdleAndBufferingCancelAndStayStatic() {
        for state in [WaveformState.idle, .buffering] {
            var motion = WaveformMotion(input: input(.playing))
            motion.update(input(.paused), at: 1)
            motion.update(input(state), at: 1.02)
            XCTAssertNil(motion.deadline)
            XCTAssertFalse(motion.needsFrames(at: 1.02))
            XCTAssertEqual(motion.frame(at: 1.02).levels, Array(repeating: 0, count: 15))
        }
    }

    func testPresetChangeDuringPausePreservesDeadlineAndResamples() {
        var motion = WaveformMotion(input: input(.playing))
        motion.update(input(.paused), at: 1)
        let end = motion.deadline
        let frame = motion.frame(at: 1.1).resampled(to: 61)
        motion.update(input(.paused, preset: .expanded), at: 1.1)
        XCTAssertEqual(motion.deadline, end)
        assertFrame(motion.frame(at: 1.1), frame)
        XCTAssertFalse(motion.needsFrames(at: 1.3))
    }

    func testSameInputAndEarlyFinishDoNotRestartOrRemoveTransition() {
        var motion = WaveformMotion(input: input(.idle))
        let playing = input(.playing)
        motion.update(playing, at: 1)
        let deadline = motion.deadline
        motion.update(playing, at: 1.01)
        XCTAssertEqual(motion.deadline, deadline)
        motion.finish(at: 1.02)
        XCTAssertEqual(motion.deadline, deadline)
        motion.finish(at: try! XCTUnwrap(deadline))
        XCTAssertNil(motion.deadline)
    }

    func testSmoothCurveHasFlatEndpointsAndNoOvershoot() {
        let h = 0.001
        XCTAssertEqual(MotionCurve.smooth.value(at: 0), 0)
        XCTAssertEqual(MotionCurve.smooth.value(at: 1), 1)
        XCTAssertLessThan(MotionCurve.smooth.value(at: h) / h, 0.0001)
        XCTAssertLessThan((1 - MotionCurve.smooth.value(at: 1 - h)) / h, 0.0001)
        var previous = 0.0
        for i in 0...1000 {
            let v = MotionCurve.smooth.value(at: Double(i) / 1000)
            XCTAssertTrue((0...1).contains(v))
            XCTAssertGreaterThanOrEqual(v, previous)
            previous = v
        }
    }
}
