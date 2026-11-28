# Studio runner setup

The workflow has no GitHub-hosted runner or hosted fallback. The required
native gate uses the Mac Studio. Linux is optional (core only) and uses the
same pinned Swift image and custom label as Swift-MCP-Server.

Existing runners registered to other repositories are not automatically
available to this private personal-account repository. Inspect
Settings > Actions > Runners first. Reuse an already-authorized runner if
one is listed; otherwise register separate runner installations, using the
GitHub-provided current download, checksum verification and configuration
commands for macOS ARM64 and optionally Linux ARM64. Use distinct install
and work directories, a dedicated non-admin runner account where possible,
and no secret-bearing workspace. Do not reconfigure the existing MCP runner.

Repository runner page:
https://github.com/ThorFuchs/SwiftUI-SpeechWaveform/settings/actions/runners

For the Mac Studio, use the default self-hosted/macOS/ARM64 labels and add
macos-27, matching the existing MCP workflow convention. Confirm the selected
Xcode contains the intended SDK and Swift toolchain; the qualification script
records both. Start the runner using the documented service setup or run.sh
in the dedicated runner session. Verify it is online and idle.

For optional Linux, use the default self-hosted/Linux/ARM64 labels and add
swift-ci-linux, matching MCP. A working Docker setup is needed for the pinned
Swift container. Enable the repository Actions variable USE_SELF_HOSTED_LINUX
with value true only after this runner is online.

No pull_request or pull_request_target trigger is configured. Only pushes to
main and work/sw02-native-waveform, plus explicitly selected dispatches to
those refs, are eligible. Self-hosted runners must only execute reviewed code
from trusted repository writers. The mandatory macOS lane queues when no
matching runner is available; this is not a pass. Linux being skipped is
not a Linux qualification.

Before the workflow is on the default branch, qualify the candidate via its
push-triggered run, or from a clean local checkout on the Studio:

```sh
git clone --branch work/sw02-native-waveform https://github.com/ThorFuchs/SwiftUI-SpeechWaveform.git
cd SwiftUI-SpeechWaveform
bash Scripts/qualify.sh
```

If the initial run expired before runner setup, rerun it from Actions or push
a reviewed new candidate (then record its new SHA/tree). Manual dispatch is
available once the workflow exists on the default branch. A native pass
requires the public-view ImageRenderer witness in both configurations.
Manually exercise the Xcode preview as documented in SW02.md.
