# SwiftUI-SpeechWaveform

[![CI](https://github.com/ThorFuchs/SwiftUI-SpeechWaveform/actions/workflows/qualification.yml/badge.svg?branch=main)](https://github.com/ThorFuchs/SwiftUI-SpeechWaveform/actions/workflows/qualification.yml)
[![Release](https://img.shields.io/github/v/release/ThorFuchs/SwiftUI-SpeechWaveform)](https://github.com/ThorFuchs/SwiftUI-SpeechWaveform/releases)
[![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)](#requirements)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue)](LICENSE)
[![Dependencies: 0](https://img.shields.io/badge/dependencies-0-0D9488)](Package.swift)

**Give spoken content a little life.**

A small, native SwiftUI waveform for read-aloud, narration and audio players.
Smooth, interruption-aware motion. Three sizes. Two envelope sources.
No package dependencies, no audio engine and no microphone access.

<p align="center">
  <img src="Documentation/Gallery/light.svg" width="47%" alt="Illustration of compact, medium and expanded waveforms in a light appearance" />
  <img src="Documentation/Gallery/dark.svg" width="47%" alt="Illustration of compact, medium and expanded waveforms in a dark appearance" />
</p>

*Design illustrations based on the procedural envelope, not native screenshots.
Capture native light and dark gallery images using the [gallery example](Examples/Gallery).*

## At a glance

- Native SwiftUI `Canvas` and system-scheduled `TimelineView`.
- Soft, interruption-aware 180 ms start and 240 ms pause transitions.
- Procedural speech activity or caller-provided measured amplitude history.
- Bounded 45 ms interpolation between measured packets.
- Three presets, arbitrary host width and native SwiftUI tint.
- Reduce Motion support, background scheduling suspension and no periodic
  animation requested at rest.
- Pure Swift PCM, envelope and ring-buffer helpers; no external dependencies.

## Requirements

| Component | Declared minimum |
| --- | --- |
| Swift tools | 6.0 |
| macOS | 13 |
| iOS / iPadOS | 16 |
| Linux | Core helpers only |

The deployment minima are declared in Package.swift; see [CI](https://github.com/ThorFuchs/SwiftUI-SpeechWaveform/actions/workflows/qualification.yml)
for actually tested toolchains. An SDK build is not a runtime test on the
oldest supported OS. Linux has no SwiftUI view.

## Installation

In Xcode, choose **File → Add Package Dependencies…**, enter
`https://github.com/ThorFuchs/SwiftUI-SpeechWaveform.git`, and add the
`SpeechWaveform` library product to your target.

In SwiftPM, once 1.0.0 is published:

```swift
dependencies: [
    .package(
        url: "https://github.com/ThorFuchs/SwiftUI-SpeechWaveform.git",
        from: "1.0.0"
    )
]
```

Add `.product(name: "SpeechWaveform", package: "SwiftUI-SpeechWaveform")`
to the consuming target. Until a release exists, select a reviewed Git revision
instead of a version.

## Quick start

```swift
import SwiftUI
import SpeechWaveform

struct PlaybackIndicator: View {
    var playbackState: WaveformState

    var body: some View {
        SpeechWaveformView(
            state: playbackState,
            preset: .compact,
            tint: .teal
        )
        .frame(width: 100)
    }
}
```

Map your player's lifecycle to `.idle`, `.buffering`, `.playing` and `.paused`.
Playback controls and their accessibility labels remain the host's responsibility.
The waveform itself is decorative and does not intercept input.

## Choose a preset

| Preset | Bars | Height | Example |
| --- | ---: | ---: | --- |
| `.compact` | 15 | 24 pt | Toolbar, inline control |
| `.medium` | 35 | 44 pt | Compact player |
| `.expanded` | 61 | 88 pt | Full player, listening view |

## Two sources, one view

The default `.activity` source is a decorative procedural envelope. It reflects
the playback state but does not measure speech amplitude, detect phonemes or
represent actual pauses. It is useful with engines that do not expose PCM.

For measured audio, analyze normalized Float PCM windows aligned with audible
playback, append one level per window, and pass an immutable snapshot to the view.

```swift
import SpeechWaveform

var history = WaveformHistory(capacity: 61)
let samples: [Float] = [0.1, -0.4, 0.2] // Replace with a decoded PCM window.
let level = PCMEnvelope.displayLevel(amplitude: PCMEnvelope.rms(samples))
history.append(level)
let snapshot = history.frame
```

```swift
SpeechWaveformView(
    state: .playing,
    source: .measured(snapshot),
    preset: .expanded,
    tint: .orange
)
```

Use a uniform window duration (for example 40 ms) and align packets with
playback, not synthesis. Keep mutable history on one producer isolation
domain; publish immutable snapshots to the UI. Do not allocate or publish
UI state from a real-time audio callback. Empty measured data never falls
back to procedural activity; source-kind changes do not blend provenance.
Interpolation is a display transition, not reconstructed PCM.

## Motion and accessibility

The view uses a monotonic clock and a bounded quintic transition for start
and pause. Rapid same-source retargets start at the current analytically
evaluated frame, not the preceding target. The display cadence is chosen by
SwiftUI; no fixed FPS or velocity-continuity guarantee is made.

Idle and buffering render a resting line. A settled measured source does
not request periodic frames until another packet arrives. Reduce Motion
selects a fixed procedural representation or a measured resting line.

## Documentation and examples

- [API documentation and guides (DocC source)](Sources/SpeechWaveform/SpeechWaveform.docc)
- [Native gallery generator](Examples/Gallery)
- [Qualification and contributing](Documentation/Qualification.md)

Open Package.swift in Xcode and choose **Product → Build Documentation**
to browse the native API reference. The interactive Motion Lab previews
are registered in [SpeechWaveformView.swift](Sources/SpeechWaveform/SpeechWaveformView.swift).

## Related projects

| Project | Focus |
| --- | --- |
| [Swift-MD](https://github.com/ThorFuchs/Swift-MD) | Markdown-to-HTML compilation |
| [Swift-JSON](https://github.com/ThorFuchs/Swift-JSON) | Exact, typed JSON for Swift |
| [Swift-Liquid](https://github.com/ThorFuchs/Swift-Liquid) | Liquid template rendering |
| [Swift-MCP-Server](https://github.com/ThorFuchs/Swift-MCP-Server) | Swift SDK for the Model Context Protocol |

These are independent projects, not dependencies.

## License

[Apache License 2.0](LICENSE). Maintained by [ThorFuchs](https://github.com/ThorFuchs).
