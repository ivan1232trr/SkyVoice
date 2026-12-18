# SkyVoice licensing and third-party notices

**Apple Silicon prototype 0.5 · 2026-12-18 UTC.** The source archive excludes the engine and all voices. The local app contains a pruned Python and Piper runtime. Read [RUNTIME.md](RUNTIME.md), the input lock and Contents/Resources/RuntimeNotices in the app. These notices are incomplete for distribution. The historical environment below differs from the bundle.

## What is being shared

The local candidate contains the project's Swift code (including a short Python worker program inside a Swift string), tests, scripts, plist and documentation. It uses the GNU General Public License version 3 or, at the recipient's option, any later version, **GPL-3.0-or-later**. See [LICENSE](LICENSE) for the verbatim GPLv3 text and [SPDX](https://spdx.org/licenses/GPL-3.0-or-later.html) for the version choice. The license document has its own verbatim copying permission. No copyright holder name was invented.

### Provenance and open questions

The reported session history describes Skydive creating a new Swift watcher for the user. The subsequent Codex build record starts with an existing draft and records a rewrite, Fast and Clear iterations, then extraction of a source candidate from Clear. The UI build record shows that candidate being copied and extended with SwiftUI, tests and an AppKit drawing script. This fork changes onboarding, download, voice selection, testing and packaging. It retains the GPL text. The earlier build record shows the license text came from Piper’s COPYING. The earlier worker called the external library. No Piper implementation modules or OpenAI application components were identified in this source inventory.

These records support a development history without establishing exclusive ownership. Confirm which individual or organization holds applicable rights, any outside contributions, borrowed snippets and required notices, and the scope of human authorship under applicable law. The [Service Terms, section 4](https://openai.com/policies/service-terms/) warn that generated code can carry third-party licenses. Check the agreement governing the account used to create the code. No complete version history accompanies this snapshot.

### Automated OCR and service scope

[Skydive](https://help.openai.com/en/articles/20001745-using-skydive-on-your-mac) is a ChatGPT Mac feature. The [individual terms](https://openai.com/policies/terms-of-use/) and [European terms](https://openai.com/policies/eu-terms-of-use/) restrict automatic or programmatic extraction of data or output. For ChatGPT Business, [Services Agreement section 3.3(f)](https://openai.com/policies/services-agreement/) addresses extraction outside what the service permits. Check the applicable account, region, contract and any specific permissions.

This implementation repeatedly recognizes window text for local speech. It synthesizes its own audio from text. It does not capture ChatGPT voice recordings. Whether this transient read-aloud workflow is permitted remains unresolved. No explicit exception for this workflow was identified. Screen capture permission and output ownership do not settle that question. Review before promoting or using live integration. No breach or endorsement is asserted. See [brand guidance](https://openai.com/brand/).

**Why this license.** Piper 1.9.2 declares the same terms. The worker imports Piper directly, and the Swift parent and worker have a dedicated protocol. Matching GPL terms avoids depending on whether pipes create legally independent programs. GPL permits commercial use and sales. When sharing covered source, preserve notices, warranty disclaimers and the license. Mark modifications and dates, license a distributed combined covered work consistently, and avoid additional restrictions. For binaries, meet GPL section 6, for example by providing equivalent access to the exact Corresponding Source alongside downloads, with build and installation scripts, modifications and applicable installation information. Check sections 1, 4–7, 10 and 14 of [the license](LICENSE). Private changes do not require public posting. The GPL does not automatically license a separate model or generally impose the GPL on generated speech.

**Other options considered.** MIT or Apache-2.0 could allow proprietary reuse of independently owned parts, but cannot remove obligations on Piper or a combined GPL work. Apache-2.0 also provides express patent terms. GPL-3.0-only would allow using version 3 with Piper, giving up future-version flexibility. A noncommercial term on SkyVoice would restrict downstream GPL rights. No dual license is offered. Check contributor permissions before any relicensing. See [MIT](https://opensource.org/license/mit), [Apache-2.0](https://www.apache.org/licenses/LICENSE-2.0) and [GPLv3](https://opensource.org/license/gpl-3-0).

## Historical external dependencies through 0.4

This is a reference inventory for a **source-only** release. The inherited inventory describes one observed external environment. It is neither a lockfile nor a fresh installation result. Piper 1.9.2 directly requires ONNX Runtime and pathvalidate for this use. ONNX Runtime requires NumPy and other packages listed below. No Python package was included in those source snapshots. This summary is insufficient as a binary distribution's legal notice bundle. For any packaged version, generate an inventory from the actual artifacts for each architecture, copy the complete upstream licenses, copyright, attribution and NOTICE files, resolve exceptions and source obligations, and repeat after upgrades. No optional training, server or extra-language package sets are needed for the tested English voice.

| Component observed | Terms and distribution action |
|---|---|
| macOS, Apple SDK and Swift toolchain | Build and system dependencies only. SwiftUI, AppKit, Foundation, CoreGraphics, Vision, ScreenCaptureKit, Security, AVFoundation and CoreText (tests) come from Apple. Do not copy the SDK or system frameworks into the release. Review [Apple agreements](https://developer.apple.com/support/terms/) if shipping runtime components. |
| ChatGPT / Skydive | Separately obtained proprietary service and app. No redistribution, logo or endorsement rights assumed. Check the applicable [OpenAI terms](https://openai.com/policies/terms-of-use/) and [brand guidance](https://openai.com/brand/) before launch. |
| [CPython 3.9.6](https://docs.python.org/3.9/license.html) | PSF license plus historical and incorporated notices. Retain the applicable license and copyright notices, summarize derivative changes and check bundled libraries. Do not redistribute the developer-tools interpreter. Use a supported runtime for deployment. |
| [piper-tts 1.9.2](https://pypi.org/project/piper-tts/1.9.2/) | GPL-3.0-or-later. See [Piper sources](https://github.com/OHF-Voice/piper1-gpl). Preserve COPYING, provide matching source when conveying covered object code, include build scripts and review embedded resources below. |
| [eSpeak NG](https://github.com/espeak-ng/espeak-ng) | Piper embeds its native phonemizer. GPLv3 family. Check the exact pinned revision, [COPYING](https://github.com/espeak-ng/espeak-ng/blob/master/COPYING), exceptions, dictionaries and voice data. Obtain matching sources and build recipes before shipping. Do not infer a single license for every data file. |
| [pathvalidate 3.3.1](https://pypi.org/project/pathvalidate/3.3.1/) | MIT, Tsuyoshi Hombashi. Piper dependency. |
| [ONNX Runtime 1.19.2](https://github.com/microsoft/onnxruntime/blob/v1.19.2/LICENSE) | MIT, Microsoft Corporation. Retain LICENSE and ThirdPartyNotices.txt and review native libraries, sample ONNX files and incorporated components separately. |
| [NumPy 2.0.2](https://github.com/numpy/numpy/blob/v2.0.2/LICENSE.txt) | BSD-3-Clause, NumPy Developers. Use the exact wheel's full LICENSE.txt. It also describes other components, including OpenBLAS, LAPACK, GCC runtime exceptions and LGPL libquadmath. Check actual linked files and satisfy source and relinking obligations where applicable. The list alone does not prove a particular wheel contains all of them. |
| [coloredlogs 15.0.1](https://pypi.org/project/coloredlogs/15.0.1/) and [humanfriendly 10.1](https://pypi.org/project/humanfriendly/) | MIT, Peter Odding. See installed LICENSE.txt for each. |
| [FlatBuffers 26.12.11](https://github.com/google/flatbuffers/blob/master/LICENSE) | Apache-2.0. Preserve the exact distribution's notices and license. |
| [packaging 26.3](https://pypi.org/project/packaging/26.3/) | Apache-2.0 OR BSD-2-Clause, Donald Stufft and contributors. Preserve LICENSE and both offered texts, comply with the selected alternative. |
| [protobuf 6.33.6](https://github.com/protocolbuffers/protobuf/blob/v33.6/LICENSE) | BSD-3-Clause. Preserve the upstream notice and check included native code. |
| [SymPy 1.14.0](https://pypi.org/project/sympy/1.14.0/) and [mpmath 1.3.0](https://pypi.org/project/mpmath/1.3.0/) | BSD-3-Clause. Preserve SymPy Development Team and Fredrik Johansson / mpmath contributors' notices and review bundled authorship files. |
| [pip 21.2.4](https://pypi.org/project/pip/21.2.4/) and [setuptools 58.0.4](https://pypi.org/project/setuptools/58.0.4/) | Environment tooling only. MIT at package level. Omit from app distribution or inventory vendored dependencies separately. |

MIT requires preserving copyright and permission notices in copies or substantial portions. BSD requires retaining notices, conditions and disclaimers in source and reproducing them in binary documentation or materials. Three-clause variants also prohibit implied endorsement. Apache-2.0 requires the license, marking modified files, retaining applicable notices and carrying relevant NOTICE attribution if supplied. Review patent provisions. The upstream texts control.

### Additional material in the observed Piper wheel

- Its g2pW port includes an Apache-2.0 notice for Yi-Chang Chen. Preserve the bundled g2pW notice. Rule tables include orthography2ipa (Apache-2.0), Epitran (MIT) and Unicode CLDR (Unicode License v3). Retain rules/LICENSE and SOURCE with all attributions and changes.
- Lithuanian tables credit Vilnius University's LIEPA annotations and Arunas Smaliukas's lexicon under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Preserve the credits, license link and modification record in lithuanian/LICENSE and SOURCE.
- The wheel includes Hebrew and Arabic diacritizer ONNX assets. [Nakdimon](https://github.com/elazarg/nakdimon) and [libtashkeel](https://github.com/mush42/libtashkeel) indicate MIT for their projects. Preserve the Hebrew MIT notice. Verify each actual weight's provenance and scope separately before bundling, particularly the Arabic model without a nearby license file. Exclude unused resources only with a tested build and document modifications. No part of the wheel is copied here.

## Voice models and configurations are excluded

The [Piper licensing guide](https://github.com/OHF-Voice/piper1-gpl/blob/main/docs/LICENSING.md) disclaims any project grant over voices. Its [commercial use guide](https://github.com/OHF-Voice/piper1-gpl/blob/main/docs/COMMERCIAL_USE.md) evaluates the training chain. Retrained voices may reuse filenames. Record the exact revision and verify both artifacts before relying on a particular history.

The public [voice collection](https://huggingface.co/rhasspy/piper-voices) displays MIT metadata. The cards below label **datasets**. Neither fact alone establishes that the model publisher has cleared every right for every downstream use. SHA-256 matches identify the observed weights, not a grant of rights. No training sets, model configuration files, voice weights or samples are included. A user-initiated downloader retrieves the Ryan High pair unchanged.

| Separate voice | Evidence and next action |
|---|---|
| [Ryan high](https://huggingface.co/rhasspy/piper-voices/blob/main/en/en_US/ryan/high/MODEL_CARD) | The card cites RyanSpeech under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/deed.en). For covered material, give attribution, link the terms, indicate changes, restrict uses to noncommercial purposes and share covered adaptations under permitted share-alike terms. Ask the model publisher and relevant dataset and voice rightsholders for written confirmation of the weights' license, configuration, redistribution, commercial use and output rights. Do not assume either that the dataset terms attach to every output or that the repository tag clears them. |
| [Lessac medium](https://huggingface.co/rhasspy/piper-voices/blob/main/en/en_US/lessac/medium/MODEL_CARD) | The linked [Blizzard 2013 agreement](https://www.cstr.ed.ac.uk/projects/blizzard/2013/lessac_blizzard2013/license.html), especially clauses 1, 3 and 7, limits the covered materials to research and restricts transfer, sublicensing and distribution. Its application to exported weights and generated speech remains unresolved. Request written clearance from the model publisher and the relevant Voice Factory and Lessac rightsholders or use a different voice. |

Verified against the published file pages for [Ryan](https://huggingface.co/rhasspy/piper-voices/blob/main/en/en_US/ryan/high/en_US-ryan-high.onnx) and [Lessac](https://huggingface.co/rhasspy/piper-voices/blob/main/en/en_US/lessac/medium/en_US-lessac-medium.onnx), respectively.

```
b3990d7606e183ec8dbfba70a4607074f162de1a0c412e0180d1ff60bb154eca
5efe09e69902187827af646e1a6e9d269dee769f9877d17b16b1b46eeaaf019f
```

### Norman medium remains external

[The trainer](https://brycebeattie.com/files/tts/) labels Norman public domain, lists the ONNX and JSON together and welcomes legal and ethical use and rehosting. The [published pair and model card](https://huggingface.co/api/models/rhasspy/piper-voices/tree/e70533d22ac02da609b7427dd1a8bd5349295e98/en/en_US/norman/medium) share a May 2024 revision. The trainer describes training from scratch on [LibriVox recordings](https://librivox.org/pages/public-domain/), whose US public-domain status may differ elsewhere. This is favorable evidence. Byte identity with the original downloads, worldwide coverage of paid redistribution of both files, speaker permissions and commercial output rights have not been established. Rights in the spoken text also matter. No Norman assets were obtained or tested here.

**Release decision.** Users supply a separately authorized voice. This design allows GPL software to operate on local data without relicensing that data. It does not clear anyone's model use. For a default voice, obtain an explicit weight and config license with provenance, speaker consent where applicable, rights for intended territories and uses, attribution instructions and commercial redistribution clearance. Archive evidence per version or replace the voice with one that has those grants. Seek qualified review for unresolved copyright, contract and personality rights before bundling.

## Pinned voice catalog and download evidence

**These are links, not redistributions or rights clearances.** The files are hosted in [rhasspy/piper-voices](https://huggingface.co/rhasspy/piper-voices/tree/890beba2eedb4aa016bdea94cd4f8b0b47dfd359). VoiceEntry pins the same revision for model, configuration and card. Do not silently substitute a different version.

| Voice | Card and further evidence |
|---|---|
| Ryan High | [Pinned card](https://huggingface.co/rhasspy/piper-voices/blob/890beba2eedb4aa016bdea94cd4f8b0b47dfd359/en/en_US/ryan/high/MODEL_CARD). See the conflicting sources below. |
| Norman Medium | [Pinned card](https://huggingface.co/rhasspy/piper-voices/blob/890beba2eedb4aa016bdea94cd4f8b0b47dfd359/en/en_US/norman/medium/MODEL_CARD) and [trainer](https://brycebeattie.com/files/tts/). Check jurisdiction and speaker rights. |
| LJ Speech Medium | [Pinned card](https://huggingface.co/rhasspy/piper-voices/blob/890beba2eedb4aa016bdea94cd4f8b0b47dfd359/en/en_US/ljspeech/medium/MODEL_CARD) and [US public-domain dataset statement](https://keithito.com/LJ-Speech-Dataset/). No universal weight or output assurance. |
| Alba Medium | [Pinned card](https://huggingface.co/rhasspy/piper-voices/blob/890beba2eedb4aa016bdea94cd4f8b0b47dfd359/en/en_GB/alba/medium/MODEL_CARD) cites [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) for the dataset. Check the base Hi-Fi TTS reader 92 rights too. |
| Lessac Medium | [Pinned card](https://huggingface.co/rhasspy/piper-voices/blob/890beba2eedb4aa016bdea94cd4f8b0b47dfd359/en/en_US/lessac/medium/MODEL_CARD) points to the restricted Blizzard agreement above. |

### RyanSpeech attribution and unresolved terms

Rohola Zandie, Mohammad H. Mahoor, Julia Madsen and Eshrat S. Emamian, [RyanSpeech: A Corpus for Conversational Text-to-Speech Synthesis](https://arxiv.org/abs/2106.08468), Interspeech 2021. These are corpus paper authors. No claim that they authored the specific Piper weights.

- The [corpus page](https://www.mohammadmahoor.com/pages/databases/ryanspeech/) confirms the citation. The inline HERE link pointed back to the page. The separate [Submit A Request form](https://www.mohammadmahoor.com/pages/databases/ryanspeech/forms/ryanspeech/) returned HTTP 200 during review. No form was submitted. It names DreamFace Technologies, [CC BY-NC-ND 4.0](https://creativecommons.org/licenses/by-nc-nd/4.0/), noncommercial research and education, and additional storage and sharing restrictions on database users. Scope for other access routes is unclear.
- The [Ryan-TTS repository](https://github.com/roholazandie/ryan-tts) displays a [BY-NC 4.0 badge](https://creativecommons.org/licenses/by-nc/4.0/). That badge does not establish a license for the Piper files.
- The pinned High card instead reports BY-NC-SA 4.0 for the dataset and training from scratch. An [older Medium card](https://huggingface.co/rhasspy/piper-voices/blob/refs%2Fpr%2F37/en/en_US/ryan/medium/MODEL_CARD) mentions Lessac fine-tuning. That is a different artifact. The pinned High history is a publisher statement, not an independent training audit. Kaggle terms could not be independently confirmed.
- No single source resolves the conflict. Noncommercial use alone does not establish permission. Confirm the specific intended use with the publisher and relevant rights holders before relying on weights, configuration or output. No files were modified, converted or rehosted by this downloader. The app license does not apply to them.

[High directory metadata](https://huggingface.co/api/models/rhasspy/piper-voices/tree/890beba2eedb4aa016bdea94cd4f8b0b47dfd359/en/en_US/ryan/high) reports 120786792 bytes and the LFS SHA-256 above. The 4166-byte JSON Git blob ID d50091e9aeb2e7b02517749d953ade2be28dcdb1 matched the fetched public text. Its locally calculated SHA-256 is c6d3b98f08315cb4bebf0d49d50fc4ff491b503c64b940cd3d5ca28543b48011. A hash verifies identity relative to the expected file, not safety or legal rights.
