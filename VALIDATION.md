# Validation and remaining release work

## 0.5 Apple Silicon review · 2026-12-18 UTC

Local macOS 27.3 arm64. This supersedes earlier status reports below. Original copies stayed separate. No permission changes, live capture, actual new voice download, published artifact, credential signing or notarization.

- GitHub and PyPI sizes and SHA-256 matched all eight [pinned inputs](runtime-lock.json). One corrupted same-size FlatBuffers fixture failed before extraction. The offline builder does not call pip. Three upstream encoding cache files flagged by the initial scan were excluded. The audit separates a dylib's own ID from imported dependencies, including the Protobuf Bazel ID.
- The first Frameworks layout failed ad hoc signing. See [runtime notes](RUNTIME.md) for the Resources workaround and remaining distribution work. hdiutil verified the final DMG. The app passed deep strict ad hoc verification. The native scan checked 89 Mach-O files for arm64, minimum OS load commands, imports, run paths and individual signatures. It also checked for personal home paths, escaping symlinks and excluded media or model extensions. It cannot certify absence of all private content, embedded software or dynamic loading risks.
- The built executable's explicit self-check generated nonzero WAV data in memory from the separately stored, pinned Ryan High model and JSON in its original and relocated app paths (72,236 and 67,628 bytes). The new path contained spaces and Unicode. Minimal environment, no watcher. The relocated interpreter imported all seven packages from within its tree. Required dependency constraints passed. Removing the interpreter in the disposable copy made self-check exit 2. Verification passed after restoration.
- The ordinary and speech suites passed. Isolated tests check three settings pages, the hidden panel, preference reorder and missing files, transfer progress stages and failures, fixture installation handoff, relaunch, speed and no preflight during setup. They use synthetic files and isolated defaults. No real download button was pressed. Confirmation of live byte progress, redirect behavior and cancellation remains outstanding.
- Exact synthetic Vision fixtures, identity and UI filtering, reply tracking, expiry, erasure, continuation, muted stop, cancellation, worker reuse, restart and [timing checks](SPEECH.md) passed. The replay fixture documents a known risk after a window returns. Offscreen layout checks do not establish keyboard focus, VoiceOver behavior or appearance in every theme.
- Still required on a clean Mac: actual signed installation, Gatekeeper and updates, real download, cold launch and persistence, consent, permission denial/revocation, live filtering with only one watcher, actual audio including pause and device changes, and accessibility review. No Intel support established. Resolve [rights and upstream terms](THIRD_PARTY_NOTICES.md) before public distribution.


## Voices review 0.3 — 2026-12-18 UTC

- Built locally with the existing Apple Silicon tools. Ad hoc signature, embedded notices and disk image checks succeeded. No public signing, notarization or clean installation. CLI download declined by empty input without network. No actual download was authorized or performed.
- Default and optional speech suites passed. Mock windows fit at 350 × 562 and 690 × 587 points. Tests covered five catalog entries and their URL pairs, isolated preview, selection locks, local score logic and HTTPS redirect rules. A fake transfer function exercised intact and damaged pairs, timeout, cancellation, destination race and refusal to overwrite. These tests bypass live URLSession. The optional test used existing local Ryan and Python, muted playback and no capture. No live monitoring, ratings persistence in the user's preferences, interactive button clicks or first-run settings were tested.
- Read-only source checks used Hugging Face directory metadata, pinned JSON and model cards. All five model endpoints returned 200 after redirects to HEAD requests. No model bodies were downloaded. The configurations indicated one English eSpeak speaker. Only the existing Ryan pair ran in speech tests. No asserted fluency ranking. See [rights](THIRD_PARTY_NOTICES.md) and [speech analysis](SPEECH.md).
- Before release test a real authorized transfer, interruption and recovery, Gatekeeper, clean user onboarding with a supported runtime, expiry, live audio quality, UI accessibility, offline use and permission changes. Resolve rights and source provenance. Review history below predates this fork.

## UI source candidate 1 — 2026-12-18 UTC

Checked on one Apple Silicon Mac with macOS 27.3 and Swift 6.4.4 in Swift 5 language mode. The checks used existing tools. No live app or capture session was started and no permissions were changed.

- Shell syntax and plist lint passed. The optimized arm64 build targeting macOS 14 succeeded in a temporary path containing spaces. It generated ten PNGs and a signed bundle whose license and notices matched the source. A second build refused to replace it. Strict ad hoc signature verification passed before and after that refusal.
- `sh test.sh` passed. It checked simulated window identity and visibility, eight freshness cases, bounded queue and erasure, expiry and continuation, 28 reply and chunk checks, three synthetic Vision fixtures, configuration checks and mock UI transitions. Hidden mock windows measured 350 × 562 and 490 × 437 points. These are fitting sizes only. The test also created temporary one-byte dummy model data and JSON to exercise filtering.
- A simulated returning window replayed an earlier prompt. Stop restored the silent baseline. This confirms a privacy limitation.
- `sh test.sh --speech` repeated the suite with the existing external Python environment and Ryan high. Synthetic text produced decodable nonzero mono audio. Muted 1.25× playback, Stop, worker reuse, restart and cancellation checks passed. This test does not establish voice rights, intelligibility or live performance.
- A temporary Git inventory showed precisely the 18 allowed paths. The ignore file excludes all other new paths by default. Recheck the actual staged files and history before publication. Archives and forced or previously tracked files can bypass ignore rules.

## Still unverified

No interactive UI review or live Skydive test was performed on this snapshot. Mock tests exercise state and hidden windows, not real menu interaction, keyboard navigation, layout under long names, focus, or appearance changes. The speech test uses environment variables and bypasses the production settings file. Real voice switching, audible output, missing dependencies and permission changes remain unverified. No clean installation, other OS version, Intel, universal binary or distribution signing was tested. The build target does not imply Skydive availability.

The following notes describe earlier development work only.

## Inherited source validation history

Test host was Apple Silicon running macOS 27.3 with Swift 6.4.4 in Swift 5 language mode. Only temporary build and test executables were run or inspected. The production app was not launched.

- Shell syntax, plist lint, optimized arm64 compilation targeting macOS 14 and strict ad hoc signature verification passed in an output path containing spaces. The build refused to replace an existing app and its signature still verified.
- `sh test.sh` passed. It checks simulated owner, size and visibility decisions, rejection of the test executable as Skydive, control filtering, eight freshness scenarios, bounded queue and erasures, expiry, continuation, 28 reply and chunk assertions, three exact two-line OCR fixtures with stable reply checks, and rejection of malformed paths and unsupported voice settings.
- `sh test.sh --speech` passed using an existing external interpreter, Piper 1.9.2 and local Ryan high without copying the model. This repeats the above suite and feeds recognized synthetic text through Piper. Tests checked worker reuse, nonzero mono WAV data, decoded duration, muted playback start and the shared stop/cleanup routine, worker restart and rejection after cancellation. This is not an audible quality test or live menu test.
- The installed CPython 3.9.6 environment is an observed reference only. [Python 3.9 is end of life](https://devguide.python.org/versions/). The dependency inventory is not a locked environment. Pin and verify hashes for a maintained Python version after clean installation testing.

## OCR investigation

The first version of the synthetic test failed because Vision returned “Hello from Skyvoice” where “Hello from SkyVoice” was drawn. The second line was correct. The same bitmap yielded the correct capital V with correction disabled, with accurate recognition, and with fast recognition plus the product name in Vision's custom vocabulary. The production recognizer keeps fast mode and correction and supplies the vocabulary hint. This preserves the original input and case-sensitive assertions without rewriting OCR output. Tests include the failing brand name, a second name and a separate ordinary sentence. The hint may bias similarly spelled text. Results can differ across macOS versions, fonts, locales and real overlays.

## Before promising a public release

1. Verify authorship and rights, product naming and upstream terms. Review the [external dependency and model decisions](THIRD_PARTY_NOTICES.md). Keep voices separate unless rights are documented.
2. Reproduce on a clean Mac with a supported interpreter. Exercise the actual settings file and dependency failures, locked-down paths, missing or corrupt models, revoked permissions and a fresh user account. Test the standalone UI on each proposed macOS version. Limit any authorized Skydive tests to supported systems and accounts. Intel, universal builds and enterprise-managed Macs are unverified.
3. With explicit permission and non-sensitive input, check live capture, signed owner matching, actual overlay layouts and UI exclusion, multiple displays, waking from sleep, rapid erasures, queued speech, Pause/Resume/Quit during capture, synthesis and playback, output devices, intelligibility, latency, memory and battery use. No live speed or accuracy claim follows from the synthetic tests.
4. For binary distribution, use a stable identifier and review runtime provenance, dependency notices and corresponding source. Follow Apple's [signing](https://developer.apple.com/documentation/xcode/creating-distribution-signed-code-for-the-mac/) and [notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) instructions. Test Developer ID signing of nested code, hardened runtime, notarization, stapling, Gatekeeper and upgrades. None is supplied by the local ad hoc build.

## 0.4 review

The user reports a successful download and audible audition in the earlier external-engine candidate. Repeat those checks on this revision. The new checks exercise isolated preferences, changed voice order, missing selections, mock isolation, three hidden setup views, the transfer lock and engine discovery including escaped symlinks. No screen permission is needed for these checks. Verify keyboard focus, VoiceOver, alerts, real transfer progress, cancellation, relaunch and the entire permission flow manually before release.

## 0.5 build 2 · Screen access

Use SKYVOICE_DRAG_APP with an absolute path to the built SkyVoice.app when running test.sh to include the private pasteboard round trip. It checks the exported file URL. Simulated allow and deny results do not grant access or invoke capture. The optional --screen-access argument opens the setup page at launch for an already configured voice. Manually verify System Settings navigation, the floating panel, macOS drop acceptance, confirmation, relaunch, VoiceOver and the status popover near display edges. Ad hoc rebuilds may need fresh macOS approval. No drop, permission change or live monitoring is part of the offline checks.
