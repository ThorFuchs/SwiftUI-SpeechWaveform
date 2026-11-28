# Display a waveform

Connect a SwiftUI waveform to your existing playback state.

## Add the view

Import SwiftUI and SpeechWaveform in the host. Use the default activity source
when the audio engine does not expose sample data.

```swift
import SwiftUI
import SpeechWaveform

struct PlaybackIndicator: View {
    var state: WaveformState

    var body: some View {
        SpeechWaveformView(state: state, preset: .compact, tint: .teal)
            .frame(width: 100)
    }
}
```

Map playback start, pause, buffering and stop events to ``WaveformState``.
Keep the actual playback session and accessible controls in the host.

The three ``WaveformPreset`` values use 15, 35 and 61 bars and heights of 24,
44 and 88 points. Width is determined by the host. The view requests the
system animation cadence during procedural playback and finite transitions.
It respects system Reduce Motion and uses no separate display timer.
