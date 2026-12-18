![SkyVoice — Local speech for Skydive on macOS](Assets/SkyVoice.svg)

**Hear new Skydive text while you work.** SkyVoice is an independent Mac menu bar app that turns visible words into speech with a local Piper voice. Once monitoring starts, you don’t need to click or run a command for each reply.

[Get started](#get-started) · [Choose a voice](#2-choose-a-voice) · [Privacy](#what-skyvoice-can-see) · [Testing](#what-has-been-tested) · [License](#license)

> [!IMPORTANT]
> **Developer preview · 0.5**  
> This is a source project. There is no public installer here. The local Apple Silicon review build includes Python and Piper and uses ad hoc signing. It has not been notarized or tested on a clean Mac. No voice is bundled.

## How it works

| Read | Speak | Stay in control |
| --- | --- | --- |
| Apple's Vision recognizes text in images of qualifying Skydive windows. Two matching observations confirm a change. | A local Piper worker turns new text into audio. Set playback speed from 0.5× to 2× for the next clip. | Pause stops playback and clears pending text. Resume starts with a fresh view. Stop ends monitoring. |

SkyVoice uses OCR because there is no verified Skydive reply hook. It can read other visible text, including your own prompts. This project is independent of OpenAI.

## Get started

### 1. Open SkyVoice

Open your trusted local build and look for the waveform or pause icon in the menu bar. First launch opens Settings. **No engine folder is needed.** Review the voice terms, choose Download Ryan High or add a local voice, then preview it. Only enable screen access if you agree to the scope below. Never override a macOS security warning.

<details>
<summary>Building the Apple Silicon prototype from source</summary>


Use Apple Silicon with macOS 14 or later with a recent Xcode or Command Line Tools installation and a graphical session. The native scripts use the installed Swift compiler, macOS SDK, AppKit, Vision, `plutil`, `iconutil` and `codesign`. Live use separately requires [Skydive access and its supported macOS version](https://help.openai.com/en/articles/20001745-using-skydive-on-your-mac).

Developers need Python 3.9+ and the eight pinned inputs in a sibling Inputs directory. See [runtime assembly, sources and licensing gaps](RUNTIME.md). Skydive itself requires macOS 26 or newer per the linked guide. With the inputs present run these commands offline.

```sh
sh test.sh
sh build.sh build-review
```

**Just looking?** Try the mock panel without a voice, Python environment or screen permission.

```sh
./build-review/SkyVoice.app/Contents/MacOS/SkyVoice --ui-preview
```

Look for **SV Preview**. This mode has no watcher, audio, downloads or permission checks. Quit Preview when you finish. Other running watchers are independent.

</details>

### 2. Choose a voice

Open your trusted local build in Finder. **Settings** opens automatically when there is no usable voice. Review the voice’s model card and terms before deciding whether your use is authorized.

| Voice | English locale | Personal fluency at first use | Source notes |
| --- | --- | --- | --- |
| [Ryan High](https://huggingface.co/rhasspy/piper-voices/blob/890beba2eedb4aa016bdea94cd4f8b0b47dfd359/en/en_US/ryan/high/MODEL_CARD) | US | Unrated | Conflicting terms. Read the disclosure below. |
| [Norman Medium](https://huggingface.co/rhasspy/piper-voices/blob/890beba2eedb4aa016bdea94cd4f8b0b47dfd359/en/en_US/norman/medium/MODEL_CARD) | US | Unrated | Check the trainer’s statement and local rights. |
| [LJ Speech Medium](https://huggingface.co/rhasspy/piper-voices/blob/890beba2eedb4aa016bdea94cd4f8b0b47dfd359/en/en_US/ljspeech/medium/MODEL_CARD) | US | Unrated | US public-domain dataset statement. |
| [Alba Medium](https://huggingface.co/rhasspy/piper-voices/blob/890beba2eedb4aa016bdea94cd4f8b0b47dfd359/en/en_GB/alba/medium/MODEL_CARD) | UK | Unrated | Check dataset attribution and base-model terms. |
| [Lessac Medium](https://huggingface.co/rhasspy/piper-voices/blob/890beba2eedb4aa016bdea94cd4f8b0b47dfd359/en/en_US/lessac/medium/MODEL_CARD) | US | Unrated | Research and transfer restrictions on source material. |

The catalog has two ways to add files.

- **Ryan High** has an explicit download button. It requests roughly 121 MB from Hugging Face, checks both file sizes and SHA-256 digests, and moves the verified pair into place together. Nothing downloads on launch.
- **Manual setup** works for all five entries. Open the model and matching JSON links from the same entry. Keep both original filenames together in a trusted folder and choose **Add local voice**. A model called `voice.onnx` needs `voice.onnx.json` next to it. Use an English, single-speaker eSpeak model. Only exact catalog filenames get the pinned identity checks.

> [!WARNING]
> **Ryan’s usage rights are unresolved.** RyanSpeech is credited to Rohola Zandie, Mohammad H. Mahoor, Julia Madsen and Eshrat S. Emamian. The High card reports CC BY-NC-SA for the dataset. The [corpus request terms](https://www.mohammadmahoor.com/pages/databases/ryanspeech/forms/ryanspeech/) refer to CC BY-NC-ND and additional restrictions. The [Ryan-TTS repository](https://github.com/roholazandie/ryan-tts) displays a BY-NC badge. These sources do not establish permission for the Piper weights or generated audio, even for noncommercial use. Review [the full evidence for each voice](THIRD_PARTY_NOTICES.md).

### 3. Listen and adjust

In **Playback**, preview the selected voice at your preferred speed. Built-in Piper runs locally without a separate Python installation or API key. If the engine is missing or damaged, replace the app with a trusted build. There is no fallback to an external interpreter in this version.

In **Voices**, try **Audition at 1×** before choosing **Use this voice**. Listen for uneven pauses and unclear words. After a completed audition you can save a personal score from 1 (very choppy) to 5 (very smooth). Choose **Unrated** to clear it. Scores stay in local preferences.

No verified per-voice fluency ratings were found. Medium and High are model tiers. A [third-party benchmark](https://huggingface.co/datasets/Loudness-ai/piper-voices-ranked) measures predicted naturalness and transcription accuracy, which answer different questions.

### 4. Decide whether to allow screen access

You can audition a local voice without enabling capture. Review the [service terms discussion](THIRD_PARTY_NOTICES.md#automated-ocr-and-service-scope) first. Whether automated OCR for speech is permitted remains unresolved. For live use, quit other speech watchers first. If you agree to the scope below, open **Screen access** in SkyVoice Settings (⌘3).

1. Click **Open System Settings**. Look under **Privacy & Security → Screen & System Audio Recording**.
2. Drag the floating **SkyVoice.app** card onto the app list. If already listed, use the switch. Approve the change yourself if you agree. If macOS rejects the drop, **Show in Finder** selects this exact app for you.
3. Reopen SkyVoice if prompted. Select **Check access** to check without starting capture. Press **Start** only when ready.

 The app checks access and loads the voice before polling.

## Controls and preferences

Use ⌘1 for Voices, ⌘2 for Playback and ⌘3 for Screen access in Settings. ⌘, opens Settings from the panel. ⌘Return activates Start or Pause when shown. ⌘. stops playback or cancels a transfer when available. ⌘Q quits. Use macOS Keyboard Navigation to tab through controls. Shortcuts apply inside SkyVoice.

Speed and the selected voice persist locally. Selection follows the model path across list changes. If the selected path disappears, choose a replacement in Playback. Playback preview uses your speed. The catalog audition uses 1×. This review uses separate preferences. To reuse an existing download choose **Add local voice…** and point to the original .onnx file with its adjacent configuration.

## What SkyVoice can see

**Pause before displaying sensitive information.** A covered Skydive window can still be read aloud. Closing the panel does not pause monitoring.

- The macOS permission is broad. SkyVoice enumerates windows and requests individual images only for on-screen windows larger than 500 × 400 points whose owner passes the expected Skydive identifier and signature checks. This cannot identify the author of the text.
- Images, recognized lines and speech audio are handled in memory. SkyVoice has no intentional transcript, audio recorder or telemetry. No microphone or system audio stream is requested.
- Downloading contacts Hugging Face and its file hosts. External links open in the browser. Skydive has its own service policies. The Python worker is not network-sandboxed, and the model path can appear in process arguments.
- Local voice paths live in `~/Library/Application Support/SkyVoice Arm Review/runtime.json`. Ryan’s managed folder is `Ryan-High` alongside it. Keep these files private. Trust only software and model files you control.

## Limitations

Animated text may be spoken in fragments. The watcher sleeps 300 ms after processing a scan. Two stable observations and a later visibility check reduce stale speech but add delay. Jobs expire after six seconds and the queue holds up to eight. Longer replies can be split at 110 characters. OCR errors or reflow may drop or repeat words. A returning window may replay old text.

Erasing an annotation can suppress queued speech. An active clip can finish. Use **Pause** or **Stop** to interrupt it. [Read the speech timing investigation](SPEECH.md).

## What has been tested

On one Apple Silicon Mac, the source candidate passed synthetic OCR, queue and safety checks, hidden mock window checks, mocked transfers, and muted playback with the bundled engine and a separately stored Ryan pair. The app built and the local disk image verified. These checks did not exercise a real model download, live monitoring in this build, audible clarity, Intel hardware, a clean Mac or public distribution signing. [Full validation notes](VALIDATION.md)

<details>
<summary>Optional speech test, downloader and review packaging</summary>

Use a separately authorized local pair for the muted integration test. Replace the example paths.

```sh
SKYVOICE_PYTHON="$PWD/build-review/SkyVoice.app/Contents/Resources/PiperRuntime/bin/python3" \
SKYVOICE_MODEL="/absolute/path/to/voice.onnx" \
sh test.sh --speech
```

The optional script uses the trusted built app’s downloader. It prints the rights disclosure and requires typing DOWNLOAD. Press Return to cancel.

```sh
sh download-ryan.sh "$PWD/build-review/SkyVoice.app"
```

Reload configuration after a script download. The installer refuses to overwrite an existing destination. Interrupted transfers may leave an unused hidden staging folder. Inspect local files before removing anything.

`sh package.sh ../new-review-output` creates a local ad hoc review image or an app ZIP if disk images are unavailable. It includes the runtime and does not install software, sign with Developer ID, notarize or publish. The packaging script copies this README. Its relative links and artwork are intended for the repository view.

</details>

## License

SkyVoice’s own source is offered under [GPL-3.0-or-later](LICENSE), without warranty, including implied warranties of merchantability or fitness for a particular purpose. Preserve notices and provide corresponding source when required. Voice files and external dependencies have separate terms. Check the [third-party notices, project provenance and service terms](THIRD_PARTY_NOTICES.md) before distribution or use.
