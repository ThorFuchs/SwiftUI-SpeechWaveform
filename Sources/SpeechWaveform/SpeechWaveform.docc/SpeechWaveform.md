# ``SpeechWaveform``

A small, native SwiftUI waveform for speech and audio playback experiences.

## Overview

Add a decorative activity indicator to a toolbar or player without replacing
your playback engine. The host owns the voice, timing, playback lifecycle and
audio buffers. SpeechWaveform supplies a Canvas-based presentation and pure
Swift helpers for normalized amplitude history.

For immediate read-aloud use the procedural source. It is not an audio meter.
For actual audio, calculate a level from a decoded PCM window, publish a
chronological snapshot at playback time, and select the measured source.

The SwiftUI view is available on Apple platforms. The pure Swift model and
PCM helpers also build on Linux.

## Topics

### Display a waveform

- ``SpeechWaveformView``
- ``WaveformState``
- ``WaveformSource``
- ``WaveformPreset``

### Provide measured data

- ``WaveformFrame``
- ``WaveformHistory``
- ``PCMEnvelope``

### Resolve frames without a UI

- ``ActivityEnvelope``
- ``WaveformPresentation``

### Guides

- <doc:QuickStart>
- <doc:MeasuredAudio>
