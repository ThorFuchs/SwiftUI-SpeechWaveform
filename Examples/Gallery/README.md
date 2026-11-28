# Native gallery

This separate macOS executable renders the actual public SpeechWaveformView with
SwiftUI ImageRenderer at 2× scale. It is not part of the root library product.

From the repository root, on macOS:

```sh
bash Scripts/capture-gallery.sh
```

Review both images in Documentation/Gallery: native-light.png and native-dark.png.
The activity row is a snapshot of procedural motion; the measured example uses
illustrative sample data, not a recording. No desktop capture, microphone,
network or audio engine is used.

The root README uses reviewed native PNGs. Regenerate and commit them only
after inspecting the result. The vector illustrations remain lightweight
reference assets.
