// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import AVFoundation
import CoreGraphics
import ScreenCaptureKit
import Vision

func recognize(_ image: CGImage, level: VNRequestTextRecognitionLevel = .fast, correction: Bool = true) throws -> [String] {
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = level
    request.usesLanguageCorrection = correction
    // Vision otherwise normalizes the product name to "Skyvoice" on some systems.
    request.customWords = ["SkyVoice"]
    try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
    // Group fragments on one row without using a non-transitive sort comparator.
    let observations = (request.results ?? []).sorted { $0.boundingBox.midY > $1.boundingBox.midY }
    var rows: [[VNRecognizedTextObservation]] = []
    for observation in observations {
        let box = observation.boundingBox
        if let first = rows.last?.first?.boundingBox,
           first.midY - box.midY < min(first.height, box.height) * 0.5 {
            rows[rows.count - 1].append(observation)
        } else {
            rows.append([observation])
        }
    }
    return rows.flatMap { row in
        row.sorted { $0.boundingBox.minX < $1.boundingBox.minX }.compactMap {
            $0.topCandidates(1).first?.string
        }
    }
}

struct Scan {
    let windows: [CGWindowID:[String]]
    let started: Double
    let captureMS: Double
    let ocrMS: Double
}

func overlayLines() async throws -> Scan {
    let started = now()
    var ocrMS = 0.0
    try Task.checkCancellation()
    let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
    var results: [CGWindowID:[String]] = [:]
    for window in content.windows {
        try Task.checkCancellation()
        guard let app = window.owningApplication,
              WindowIdentity(bundle: app.bundleIdentifier, pid: app.processID, frame: window.frame,
                             onScreen: window.isOnScreen).allowed() else { continue }
        let filter = SCContentFilter(desktopIndependentWindow: window)
        let config = SCStreamConfiguration()
        config.width = Int(window.frame.width * 2)
        config.height = Int(window.frame.height * 2)
        config.showsCursor = false
        let background = CGColor(gray: 0, alpha: 1)
        config.backgroundColor = background
        defer { withExtendedLifetime(background) {} }
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        try Task.checkCancellation()
        let ocrStart = now()
        results[window.windowID] = replyLines(try recognize(image))
        ocrMS += now() - ocrStart
    }
    return Scan(windows: results, started: started, captureMS: now() - started - ocrMS, ocrMS: ocrMS)
}

// Keep a small history of lines across brief disappearances and OCR dropouts.
struct Replies {
    private var candidate: [String]?
    private var committed = false
    private var previous: [String]?
    private var recent: [String] = []
    private var blanks = 0
    private(set) var sources: [String] = []

    mutating func interrupted() { candidate = nil; blanks = 0 }

    mutating func observe(_ input: [String]) -> String? {
        var unique = Set<String>()
        let lines = input.map { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
            .filter { !$0.isEmpty && unique.insert($0).inserted }
        blanks = lines.isEmpty ? blanks + 1 : 0
        if blanks == 4 { recent.removeAll() }
        if lines != candidate {
            candidate = lines
            committed = false
            return nil
        }
        guard !committed else { return nil }
        committed = true
        let known = Set(recent)
        let joined = lines.joined(separator: " ")
        defer {
            previous = lines
            recent = Array((recent.filter { !unique.contains($0) } + lines).suffix(256))
        }
        guard let old = previous, !lines.isEmpty else { return nil }
        let before = old.joined(separator: " ")
        guard joined != before else { return nil }
        sources = lines.filter { !known.contains($0) }
        var fresh = sources.joined(separator: " ")
        guard !fresh.isEmpty else { return nil }
        // A streamed reply may pause, then continue with different line wrapping.
        if !before.isEmpty && joined.hasPrefix(before + " ") {
            fresh = String(joined.dropFirst(before.count + 1))
            sources = lines
        }
        return fresh.rangeOfCharacter(from: .alphanumerics) == nil ? nil : fresh
    }
}

func chunks(_ phrase: String, limit: Int = 450) -> [String] {
    var rest = phrase[...]
    var result: [String] = []
    while !rest.isEmpty {
        let head = rest.prefix(limit)
        let end = head.endIndex == rest.endIndex ? head.endIndex : head.lastIndex(of: " ") ?? head.endIndex
        if end != rest.startIndex { result.append(String(rest[..<end])) }
        rest = rest[end...].drop(while: \.isWhitespace)
    }
    return result
}

let pollMS = 300
@MainActor
final class Watcher: NSObject, AVAudioPlayerDelegate {
    private var loop: Task<Void, Never>?
    private var generation = 0
    private var replies: [CGWindowID:Replies] = [:]
    private var pending = SpeechQueue()
    private var worker = PiperWorker()
    private var speaking = false
    private var activeJob: Job?
    private var player: AVAudioPlayer?

    let state: PanelState
    var changed: (Phase) -> Void = { _ in }
    init(_ state: PanelState) {
        precondition(!state.mock)
        self.state = state
        super.init()
    }

    private func show(_ phase: Phase, _ detail: String) {
        if state.phase != phase || state.detail != detail {
            state.display(phase, detail)
        }
        changed(phase)
    }

    func refresh() {
        guard loop == nil, !state.sampling else { return }
        state.readSetup()
        state.voices = state.configuredPaths.compactMap {
            try? Runtime(python:state.engine.path ?? "",model:$0).validated()
        }
        state.selected = state.preferences.restore(state.voices)
        if let current = state.voice {
            if state.preferences.store?.string(forKey:"selectedVoice") == nil { state.select(state.selected) }
            if let item=VoiceEntry.matching(current.model) { state.browsing=item.id }
        }
        if state.voice == nil {
            if state.engine == .damaged {
                show(.failed,"Built-in Piper is unavailable. Replace the app with a trusted build.")
            } else if state.engine.path == nil && !state.configuredPaths.isEmpty {
                show(.failed, "Engine unavailable. Check this copy of SkyVoice.")
            } else if !state.voices.isEmpty {
                show(.missing, "Saved voice unavailable. Choose another in Playback.")
            } else { show(.missing, "Add an English voice to get started.") }
        } else {
            show(.stopped, "Start to watch for new text.")
        }
    }

    func handle(_ action: Action) {
        guard !(state.transferring || state.checkingPair) || action == .stop else { return }
        switch action {
        case .toggle:
            guard !state.sampling else { return }
            if loop != nil {
                clearWork()
                show(.paused,"Monitoring and playback paused. Resume starts fresh.")
            } else { start() }
        case .stop:
            clearWork()
            show(.stopped,"Monitoring and playback stopped.")
        case .refresh: refresh()
        case .sample: sample()
        case .audition: sample(catalog:true)
        default: break
        }
    }

    private func configure(_ chosen: Runtime? = nil) -> Bool {
        guard let voice = chosen ?? state.voice, (try? voice.validated()) != nil else {
            refresh()
            return false
        }
        worker = PiperWorker(voice)
        return true
    }

    private func start() {
        guard configure() else { return }
        state.access = CGPreflightScreenCaptureAccess()
        guard state.access == true else {
            show(.permission,"Monitoring is off. Follow the Screen access steps to continue.")
            return
        }
        show(.preparing,"Verifying the voice and starting Piper…")
        let engine = worker
        let ticket = generation
        loop = Task {
            do {
                _ = try await Task.detached { try engine.render("") }.value
                guard !Task.isCancelled, ticket == generation else { return }
                show(.waiting,"Checking for a matching window…")
                await watch()
            } catch {
                guard ticket == generation else { return }
                clearWork()
                show(.failed, error is InstallFailure ? "Pinned file mismatch. Check the model and JSON." : "Cannot start Piper. Check the voice files and try a fresh trusted app copy.")
            }
        }
    }

    func play(_ sound: AVAudioPlayer) throws {
        sound.enableRate = true
        sound.rate = state.auditionID == nil ? Float(state.speed) : 1.0
        sound.delegate = self
        player = sound
        guard sound.play() else { throw CocoaError(.fileReadUnknown) }
    }

    private func sample(catalog:Bool = false) {
        guard loop == nil else { return }
        if state.sampling { state.auditionID=nil; finishSample(true); return }
        if catalog {
            guard let i=state.indexForEntry, configure(state.voices[i]) else { return }
            state.auditionID=state.entry.id
        } else if !configure() { return }
        state.sampling = true
        state.detail = "Preparing voice preview…"
        let ticket = generation
        let engine = worker
        Task {
            do {
                let data = try await Task.detached {
                    try engine.render("This is SkyVoice. Here is how I sound at this speed.").data
                }.value
                guard ticket == generation else { return }
                try play(AVAudioPlayer(data:data))
                state.detail = "Playing voice preview • Monitoring off"
            } catch {
                if ticket == generation { finishSample(false) }
            }
        }
    }

    private func finishSample(_ success: Bool) {
        if success, let id=state.auditionID { state.heard.insert(id) }
        clearWork()
        if success { show(state.phase == .paused ? .paused : .stopped, "Voice preview ended.") }
        else { show(.failed,"Preview failed. Check the voice pair and sound output. If this persists, replace the app with a trusted build.") }
    }

    private func clearWork() {
        generation += 1
        state.sampling = false
        state.auditionID=nil
        state.timing = ""
        loop?.cancel()
        loop = nil
        primed = false
        replies.removeAll()
        pending = SpeechQueue()
        let old = worker
        worker = PiperWorker()
        old.cancel()
        activeJob = nil
        player?.stop()
        player = nil
        speaking = false
    }

    #if TESTING
    static func checkReplay() throws {
        let watcher = Watcher(PanelState(mock:false))
        func scan(_ windows: [CGWindowID:[String]]) {
            watcher.pending.updateWindows(windows, at: now())
            watcher.observeWindows(windows)
        }
        let original: [CGWindowID:[String]] = [1:["Earlier prompt"]]
        scan(original); scan(original)
        guard watcher.pending.jobs.isEmpty else { throw TestFailure("baseline") }
        scan([:]); scan(original); scan(original)
        guard watcher.pending.pop()?.phrase == "Earlier prompt" else { throw TestFailure("return") }
        watcher.handle(.stop)
        scan(original); scan(original)
        guard watcher.pending.jobs.isEmpty else { throw TestFailure("reset baseline") }
    }

    static func checkStop(_ audio: AVAudioPlayer) throws {
        let watcher = Watcher(PanelState(mock:false))
        let ticket = watcher.generation
        watcher.pending.update(["Test"], at: now())
        watcher.pending.append("Test")
        watcher.replies[0] = Replies()
        watcher.speaking = true
        watcher.state.speed = 1.25
        audio.volume = 0
        try watcher.play(audio)
        guard audio.rate == 1.25, audio.isPlaying else { throw TestFailure("muted play") }
        watcher.handle(.stop)
        guard !audio.isPlaying, watcher.player == nil, watcher.pending.jobs.isEmpty,
              watcher.replies.isEmpty, watcher.generation != ticket, !watcher.speaking
        else { throw TestFailure("stop") }
    }

    #endif

    private var primed = false
    private func observeWindows(_ windows: [CGWindowID:[String]]) {
        // Prime new windows from blank after the initial silent baseline.
        for id in Array(replies.keys) where windows[id] == nil { replies[id] = nil }
        for id in windows.keys.sorted() {
            var tracker = replies[id] ?? Replies()
            if primed && replies[id] == nil {
                _ = tracker.observe([])
                _ = tracker.observe([])
            }
            if let phrase = tracker.observe(windows[id]!) {
                pending.append(phrase, window: id, sources: tracker.sources)
            }
            replies[id] = tracker
        }
        primed = true
    }

    private func watch() async {
        var recovering = false
        while !Task.isCancelled {
            guard CGPreflightScreenCaptureAccess() else {
                clearWork()
                state.access = false
                show(.permission, "Paused • Screen Recording access required")
                return
            }
            do {
                let scan = try await overlayLines()
                let windows = scan.windows
                try Task.checkCancellation()
                pending.updateWindows(windows, at: scan.started)
                state.timing = String(format: "Last scan • capture %.0f ms • OCR %.0f ms", scan.captureMS, scan.ocrMS)
                observeWindows(windows)
                if !speaking && !pending.jobs.isEmpty { speakNext() }
                recovering = false
                if player != nil { show(.speaking,"Reading Skydive text aloud.") }
                else if speaking { show(.preparing,"Checking text before playback…") }
                else if windows.isEmpty { show(.waiting,"No qualifying window found.") }
                else { show(.watching, windows.values.allSatisfy { $0.isEmpty } ? "No text detected." : "Waiting for new text.") }
            } catch {
                guard !Task.isCancelled else { return }
                recovering = true
                pending.update([], at: now())
                for id in Array(replies.keys) { replies[id]?.interrupted() }
                show(.retry, player == nil ? "Capture or OCR failed • Retrying" : "Speaking • Scan retry pending")
            }
            try? await Task.sleep(for: .milliseconds(recovering ? 1500 : pollMS))
        }
    }

    private func speakNext() {
        guard loop != nil, let job = pending.pop() else { speaking = false; return }
        let engine = worker
        let ticket = generation
        speaking = true
        Task {
            do {
                guard ticket == generation else { return }
                guard pending.current(job, at: now()) else { speakNext(); return }
                let data = try await Task.detached(priority: .userInitiated) {
                    try engine.render(job.phrase).data
                }.value
                // Require a successful observation after synthesis before starting playback.
                let ready = now()
                while ticket == generation && pending.scanned <= ready && now() - ready < 1000 {
                    try await Task.sleep(for: .milliseconds(15))
                }
                guard ticket == generation else { return }
                guard pending.playable(job, ready: ready, at: now()) else {
                    speakNext()
                    return
                }
                let sound = try AVAudioPlayer(data: data)
                try play(sound)
                activeJob = job
                show(.speaking,"Reading Skydive text aloud.")
            } catch {
                guard ticket == generation else { return }
                clearWork()
                show(.failed,"Monitoring stopped. Check Piper, voice and audio output.")
            }
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ finished: AVAudioPlayer, successfully flag: Bool) {
        playbackEnded(ObjectIdentifier(finished), success: flag)
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        playbackEnded(ObjectIdentifier(player), success: false)
    }

    private nonisolated func playbackEnded(_ id: ObjectIdentifier, success: Bool) {
        Task { @MainActor in
            guard let active = self.player, ObjectIdentifier(active) == id else { return }
            if self.state.sampling { self.finishSample(success); return }
            if success, let job = self.activeJob { self.pending.finished(job, at: now()) }
            self.activeJob = nil
            self.player = nil
            if !success { self.clearWork(); self.show(.failed, "Playback failed. Monitoring stopped."); return }
            self.speakNext()
        }
    }
}

