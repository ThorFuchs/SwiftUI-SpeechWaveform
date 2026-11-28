# Changelog

## Unreleased

## 1.0.0

### Added

- Native SpeechWaveformView with compact, medium and expanded presets.
- Procedural and measured amplitude sources, PCM utilities and bounded history.
- Adaptive timeline, interruption-aware transitions and Reduce Motion policy.
- SwiftUI light/dark previews, native gallery renderer and DocC guides.
- Debug/Release qualification for the core and native macOS rendering;
  public hosted CI for Apple SDK and Linux checks.

Initial stable API release. The activity source is procedural, not a measurement.
The measured source accepts caller-provided normalized amplitude history.
See the public CI and qualification guide for verified platforms and checks.
