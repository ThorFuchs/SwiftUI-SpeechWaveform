#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

# SwiftPM workspaces may expose the package scheme instead of the library
# product name. Discover actual schemes rather than assuming one exists.
xcodebuild -list -json | python3 -c '
import json
import sys

inventory = json.load(sys.stdin)
schemes = []
for key in ("workspace", "project"):
    schemes.extend(inventory.get(key, {}).get("schemes", []))
print("Available Xcode schemes: " + ", ".join(schemes), file=sys.stderr)
for candidate in (
    "SpeechWaveform",
    "SwiftUI-SpeechWaveform-Package",
    "SwiftUI-SpeechWaveform",
):
    if candidate in schemes:
        print(candidate)
        sys.exit(0)
sys.exit("No recognized SpeechWaveform package or product scheme; inspect inventory.")
'
