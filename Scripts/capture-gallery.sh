#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
test "$(uname -s)" = Darwin || { echo "macOS is required" >&2; exit 1; }
scratch=$(mktemp -d "${TMPDIR:-/tmp}/waveform-gallery.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
swift run --package-path Examples/Gallery --scratch-path "$scratch/build" \
    WaveformGallery "$PWD/Documentation/Gallery"
for image in Documentation/Gallery/native-{light,dark}.png; do
    test -s "$image"
    sips -g pixelWidth -g pixelHeight "$image"
done
