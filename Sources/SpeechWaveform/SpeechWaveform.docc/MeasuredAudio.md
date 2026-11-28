# Display measured audio

Visualize a normalized amplitude history rather than procedural activity.

## Analyze a PCM window

```swift
import SpeechWaveform

var history = WaveformHistory(capacity: 61)
let samples: [Float] = [0.1, -0.4, 0.2]
let level = PCMEnvelope.displayLevel(amplitude: PCMEnvelope.rms(samples))
history.append(level)
let snapshot = history.frame
```

Supply the resulting snapshot to
`SpeechWaveformView(state: .playing, source: .measured(snapshot))` in your
SwiftUI host. Use uniformly spaced windows synchronized with audible playback,
for example 40 ms windows with 61 retained levels. Generated audio delivered
ahead of playback is not a live playback measurement.

Keep mutable history on one producer isolation domain. Publish immutable
snapshots to the UI. Do not allocate or publish UI state on a real-time audio
callback; move analysis and snapshot creation to an appropriate consumer.
The PCM helpers assume normalized Float samples and are not a calibrated
loudness meter.

The visual transition between measured packets is bounded interpolation, not
a reconstruction of original PCM or a new amplitude measurement.
