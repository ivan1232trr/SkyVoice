# Apple Silicon runtime review · 0.5

The [input lock](runtime-lock.json) lists exact metadata URLs, artifact URLs, sizes and SHA-256 values. No runtime or voice files are in the source archive. Public binary distribution still needs licensing, terms and signing review.

## Rebuild

Use an Apple Silicon Mac with Python 3.9+, Xcode command line tools and the macOS SDK. Supply the eight archives in ../Inputs. Developers who need the archives can explicitly run the first two commands. The app never runs these scripts.

    mkdir -p ../Inputs
    python3 fetch.py ../Inputs

Running lock.py prints upstream metadata for independent comparison without changing pins. GitHub release and PyPI hashes verify integrity against distribution channels. They do not establish authorship or independently verify source builds. From the source directory run offline checks and build into a fresh directory.

    sh test.sh
    sh build.sh build-review
    python3 audit.py build-review/SkyVoice.app
    codesign --verify --deep --strict build-review/SkyVoice.app

To verify an authorized Ryan High pair and render a synthetic sentence in memory without launching a watcher, audio device or settings UI, provide the original model with the pinned JSON next to it.

    build-review/SkyVoice.app/Contents/MacOS/SkyVoice --check-engine /absolute/path/en_US-ryan-high.onnx

Target is arm64 macOS 14. The actual Skydive feature has separate system and account requirements. See [setup](README.md). Use package.sh with a new output directory for a disk image. The source ZIP alone is incomplete as Corresponding Source for a bundled release.

## Inventory and terms

| Component | Evidence and distribution work |
| --- | --- |
| [Astral Python Build Standalone](https://github.com/astral-sh/python-build-standalone/releases/tag/20261215) CPython 3.12.16+20261215, stripped install-only | CPython LICENSE.txt including PSF and historical notices copied. The archive lacks a complete standalone component license directory. Obtain exact build metadata, component source versions, notices and obligations for embedded dependencies including crypto, compression, SQLite, readline implementation and libffi. The build tooling license alone cannot clear the interpreter. |
| [Piper 1.9.2](https://pypi.org/project/piper-tts/1.9.2/) and eSpeak NG | Piper metadata declares GPL-3.0-or-later. Preserve COPYING. Map espeakbridge and dictionaries to their precise upstream sources and applicable GPL and data notices. Supply corresponding source, including applicable patches, build and installation scripts and any required installation information. The wheel and an upstream link are insufficient. |
| [ONNX Runtime 1.32.0](https://pypi.org/project/onnxruntime/1.32.0/) | MIT and bundled ThirdPartyNotices.txt retained. Review all incorporated native components. Only default inference dependencies used. |
| [NumPy 2.5.5](https://pypi.org/project/numpy/2.5.5/) | BSD-3-Clause and full wheel notices retained. These discuss OpenBLAS, GCC runtime and LGPL libraries. Check actual linkage, static inclusions, source and relinking requirements before release. |
| [Protobuf 7.37.0](https://pypi.org/project/protobuf/7.37.0/) | BSD-3-Clause notice retained. Universal2 wheel includes native upb. Audit incorporated dependencies. |
| [FlatBuffers 26.12.11](https://pypi.org/project/flatbuffers/26.12.11/) | Apache-2.0. Preserve license, attribution and any required upstream NOTICE. |
| [packaging 26.4](https://pypi.org/project/packaging/26.4/) | Apache-2.0 OR BSD-2-Clause. Both license texts retained. |
| [pathvalidate 3.3.1](https://pypi.org/project/pathvalidate/3.3.1/) | MIT. Retain copyright and permission notice. |

The app keeps copies of license and notice files found by assemble.py, including some for omitted modules. No upstream source archives were fetched. Resolve outstanding obligations with the exact source providers before distribution. Review [GPL sections 4–6](LICENSE), [Piper licensing](https://github.com/OHF-Voice/piper1-gpl/blob/main/docs/LICENSING.md) and [voice and service terms](THIRD_PARTY_NOTICES.md) separately.

## Assembly and release gates

On 2026-12-18 the prototype selected files from the pinned distributions, omitted pip, Tk, training and selected optional modules, tests, sample models, auxiliary ONNX models and cached bytecode, created a relative python3 link and ad hoc signed native files. eSpeak pronunciation data is required. No Piper voice model is included. Wheel RECORD files reflect upstream archives and cannot verify this transformed tree. Use the final file inventory. The worker starts with -I -B, a minimal environment and local pipes. It is not sandboxed.

The first Frameworks layout failed codesign because python3.12 was treated as an invalid nested bundle. The local workaround uses Contents/Resources/PiperRuntime with individually signed Mach-O code. Review a proper nested helper or framework layout against [Apple bundle guidance](https://developer.apple.com/documentation/xcode/placing-content-in-a-bundle) before hardened runtime, Developer ID signing, notarization and stapling. Test a quarantined download on a clean Mac without Python, developer tools or old preferences. Verify app moves, read-only installation, permissions and revocation, real transfers, network failures, missing assets, audio, accessibility, prior-version coexistence and upgrades. No Intel package is provided.
