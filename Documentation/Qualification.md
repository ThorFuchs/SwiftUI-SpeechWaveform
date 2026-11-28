# Qualification and contributing

The root package has no external SwiftPM dependencies. Run from a clean Git
checkout:

```sh
bash Scripts/qualify.sh "$(git rev-parse HEAD)"
```

The script verifies the checkout, records the exact commit/tree/toolchain,
runs Debug and Release, and requires the native ImageRenderer witness on
macOS. The current suite contains 27 pure-core tests and one macOS render
test covering 24 state/source/preset combinations. Linux skips the native
test by conditional compilation.

For Apple SDK and documentation checks on macOS:

```sh
SCHEME="$(bash Scripts/resolve-xcode-scheme.sh)"
xcodebuild -scheme "$SCHEME" -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild docbuild -scheme "$SCHEME" -destination 'generic/platform=macOS' CODE_SIGNING_ALLOWED=NO
bash Scripts/capture-gallery.sh
```

The gallery is separate from the public product. Review both generated PNGs
and run the interactive Motion Lab in Xcode. Check Play/Pause/Play retargeting,
all three presets, width changes, measured packet updates, light/dark, system
Reduce Motion and background/foreground transitions. Compare rendering cost
during playback and settled idle with Instruments; adaptive scheduling is not
a promise of a fixed frame rate or zero CPU work.

The public CI uses only standard GitHub-hosted runners and has a private-repository
guard to avoid hosted-minute usage before publication. No persistent runner
should be available to public pull requests.

For contributions, preserve the small public API and source provenance.
Add deterministic tests for behavior changes, keep playback ownership in the
host, and describe native checks actually performed. Use GitHub issues for
bugs or proposals and include the platform, toolchain and a minimal reproducer.

Security-sensitive reports should use GitHub private vulnerability reporting
if enabled. Do not include private data in public issues.
