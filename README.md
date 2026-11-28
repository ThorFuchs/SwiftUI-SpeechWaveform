# SwiftUI-SpeechWaveform

A small, dependency-free Swift package for native speech activity and measured
audio-envelope visualizations. Candidate SW03; not yet released.

Swift tools 6.0; declared macOS 13+ and iOS/iPadOS 16+ minimums. Core also builds on Linux. SwiftUI is conditional on availability. Apple deployment minimums remain unqualified.

## Usage

Add this repository as a Swift package dependency, select the SpeechWaveform
library product and import the module. Until a tag exists, use a reviewed revision.

```swift
import SwiftUI
import SpeechWaveform

struct ReaderAudioIndicator: View {
    let playbackState: WaveformState
    var body: some View {
        SpeechWaveformView(state: playbackState, preset: .compact)
            .frame(width: 100)
    }
}
```

Map the actual playback session to idle, buffering, playing or paused.
Compact, medium and expanded use 15/35/61 bars and 24/44/88 pt height.
Width and tint are owned by the host. The view is decorative, noninteractive,
and hidden from accessibility; playback controls must communicate their state.

The default activity source is procedural, not an audio measurement. It scrolls
while playing on the system-selected SwiftUI animation cadence, rises over
180 ms and settles on pause over 240 ms. The motion uses monotonic time,
bounded quintic easing and interruption-aware retargeting. Measured packet
changes interpolate over 45 ms (display only); an empty packet is unavailable,
and source switches never blend procedural and measured data. Idle, buffering,
settled measured frames and Reduce Motion request no periodic animation.
Background scenes pause their animation schedule. Native timing, lifecycle and
performance still need visual qualification.

## Actual amplitude data

```swift
var history = WaveformHistory(capacity: 61)
let level = PCMEnvelope.displayLevel(amplitude: PCMEnvelope.rms(samples))
history.append(level)
let snapshot = history.frame

// In a SwiftUI body, after publishing snapshot on the UI's isolation domain:
SpeechWaveformView(state: .playing, source: .measured(snapshot),
                   preset: .expanded, tint: .teal)
```

Use uniformly timed, decoded, normalized Float PCM windows aligned with audible
playback (e.g. 40 ms x 61). Do not pass synthesis-time data as playback-time data.
WaveformHistory belongs to one producer isolation domain; it is not a
synchronization primitive. Avoid allocations, UI work or snapshot publication
inside a real-time audio callback. Missing measured input never falls back to
synthetic activity. The pause tail is a visual transition, not new samples.

## Qualification

Run `bash Scripts/qualify.sh` from a clean Git checkout. It records the exact
commit, tree and toolchain, runs Debug and Release and requires the native
ImageRenderer witness on macOS. See [runner setup](Documentation/Runners.md)
and [SW02 evidence](Documentation/SW02.md) and [SW03 motion acceptance](Documentation/SW03.md). No View Markdown code or speech
engine is modified here. No production integration or release is implied by
Linux tests.
