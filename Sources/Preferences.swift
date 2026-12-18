// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

enum SetupPage: String, CaseIterable {
    case voice = "Voices", playback = "Playback", privacy = "Screen access"
    var symbol: String {
        switch self {
        case .voice: return "waveform"
        case .playback: return "speaker.wave.2"
        case .privacy: return "hand.raised"
        }
    }
}

enum SpeechEngine: Equatable {
    case bundled(URL), external(URL), missing, damaged
    var canChoose:Bool { switch self { case .external,.missing: return true; default: return false } }
    var path: String? {
        switch self {
        case .bundled(let url), .external(let url): return url.path
        default: return nil
        }
    }
    static func resolve(bundle: URL, external: String, expectsBundle: Bool) -> Self {
        let fm = FileManager.default
        func executable(_ url: URL) -> Bool {
            fm.isExecutableFile(atPath:url.path) &&
                (try? url.resourceValues(forKeys:[.isRegularFileKey]).isRegularFile) == true
        }
        if expectsBundle {
            // A runtime build must opt in, and must never fall through to a saved interpreter.
            let base = bundle.resolvingSymlinksInPath().appendingPathComponent("Contents/Resources/PiperRuntime")
            let python = base.appendingPathComponent("bin/python3").resolvingSymlinksInPath()
            guard python.path.hasPrefix(base.path + "/"), executable(python) else { return .damaged }
            return .bundled(python)
        }
        guard external.hasPrefix("/") else { return .missing }
        let url = URL(fileURLWithPath:external)
        // Preserve venv symlinks so Python still reads pyvenv.cfg.
        return executable(url.resolvingSymlinksInPath()) ? .external(url) : .missing
    }
}

struct PlaybackPreferences {
    let store: UserDefaults?
    var speed: Double {
        let s = store?.double(forKey:"speed") ?? 1
        return (0.5...2).contains(s) ? s : 1
    }
    static func identity(_ path: String) -> String {
        VoiceEntry.digest(Data(URL(fileURLWithPath:path).standardizedFileURL.path.utf8))
    }
    func restore(_ voices: [Runtime]) -> Int {
        guard let id = store?.string(forKey:"selectedVoice") else { return 0 }
        return voices.firstIndex { Self.identity($0.model) == id } ?? -1
    }
}

extension Runtime {
    var label: String {
        guard let entry = VoiceEntry.matching(model) else { return modelURL.deletingPathExtension().lastPathComponent }
        return entry.name + " · " + entry.region
    }
}

enum TransferPhase: Equatable {
    case connecting, metadata, model, checking, saving, cancelling
    var label: String {
        switch self {
        case .connecting: return "Connecting to Hugging Face…"
        case .metadata: return "Checking the configuration…"
        case .model: return "Downloading Ryan High · 121 MB"
        case .checking: return "Verifying the model checksum…"
        case .saving: return "Saving the verified pair…"
        case .cancelling: return "Cancelling…"
        }
    }
}

extension PanelState {
    func select(_ index: Int) {
        guard !busy, voices.indices.contains(index) else { return }
        selected = index
        preferences.store?.set(PlaybackPreferences.identity(voices[index].model), forKey:"selectedVoice")
        if let item = VoiceEntry.matching(voices[index].model) { browsing = item.id }
        if !mock { display(.stopped,"Ready to preview. Monitoring is off.") }
    }

    func setSpeed(_ value: Double) {
        guard value.isFinite else { return }
        speed = min(2,max(0.5,(value * 20).rounded() / 20))
        preferences.store?.set(speed,forKey:"speed")
    }

    func nextPage() {
        if page == .voice { page = .playback }
        else if page == .playback { page = .privacy }
    }

    func cancelTransfer() {
        transferPhase = .cancelling
        installation?.cancel()
    }

    func report(_ message:String, error:Bool = false) {
        noticeError = error
        notice = message
    }
}
