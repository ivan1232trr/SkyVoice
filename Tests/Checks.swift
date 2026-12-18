// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import AVFoundation

private func require(_ ok: Bool, _ label: String) throws {
    if !ok { print("FAIL", label); throw TestFailure(label) }
}

private func safeguards() throws {
    let id = "com.openai.sky.dive"
    func window(_ owner: String = "com.openai.sky.dive", _ pid: pid_t = 1, _ width: Int = 900, _ shown: Bool = true) -> WindowIdentity {
        WindowIdentity(bundle: owner, pid: pid, frame: CGRect(x: 0, y: 0, width: width, height: 700), onScreen: shown)
    }
    try require(window().allowed { _ in true }, "synthetic valid")
    try require(!window().allowed { _ in false }, "unsigned")
    try require(!window("other").allowed { _ in true } && !window(id,0).allowed { _ in true } &&
                !window(id,1,400).allowed { _ in true } && !window(id,1,900,false).allowed { _ in true }, "filter")
    try require(!signedSkydive(getpid()), "self must be rejected")
    try require(replyLines(["Skydive","Quit","  Stop  ","Mute Microphone","Open System Settings","Allow","Hello there"]) == ["Hello there"], "UI")
    let label = "Allow?"
    for mode in 0...7 {
        var queue = SpeechQueue()
        queue.update([label], at: 100)
        queue.append(label)
        let job = queue.pop()!
        if mode == 1 { queue.update([], at: 200) }
        let time = mode == 4 ? 7000.0 : 300
        queue.updateWindows([mode == 5 ? 1 : 0: [mode == 0 ? "Do not Allow?" : mode == 2 ? "Changed" : label]], at: time)
        let accepted = queue.playable(job, ready: mode == 3 ? 310 : 250, at: time + (mode == 6 ? 1600 : 20))
        try require(accepted == (mode == 7), "visibility \(mode)")
    }
    var q = SpeechQueue()
    let many = (0...9).map { "Test \($0)" }
    q.update(many, at: 0)
    for value in many { q.append(value) }
    try require(q.jobs.count == 8 && q.jobs.first?.phrase == many[2], "bounded")
    q.update([], at: 300)
    try require(q.jobs.isEmpty, "clear all")
    q.update(["first", "second"], at: 600)
    q.append("first second", sources: ["first","second"])
    q.update(["first"], at: 900)
    try require(q.jobs.isEmpty, "partial erasure")
    print("PASS identity, UI, eight freshness cases, queue limit and erasure")
}

@MainActor private func speechTest(_ text: String) throws {
    let worker = PiperWorker()
    defer { worker.close() }
    let first = try worker.render("")
    let result = try worker.render(text)
    try require(first.loadMS > 0 && result.loadMS == 0 && result.data.count > 44, "worker reuse")
    let player = try AVAudioPlayer(data: result.data)
    try require(player.duration > 0.5 && player.numberOfChannels == 1 &&
                result.data.dropFirst(44).contains { $0 != 0 }, "nonempty mono audio")
    try Watcher.checkStop(player)
    worker.close()
    let loaded = try worker.render("")
    try require(loaded.loadMS > 0, "worker restart")
    worker.cancel()
    do { _ = try worker.render("Test"); throw TestFailure("cancel") } catch is CancellationError {}
    print("PASS local synthesis, audio decode, muted stop and cleanup, reuse, restart and cancellation")
}

@main
struct Tests {
    @MainActor static func main() async {
        signal(SIGPIPE, SIG_IGN)
        do {
            try safeguards()
            try controllerChecks()
            try preferenceChecks()
            try onboardingChecks()
            try revealChecks()
            try catalogChecks()
            try await transferChecks()
            let recognized = try selfTest()
            for invalid in ["{}", #"{"python":"relative","model":"/voice.onnx"}"#,
                            #"{"python":"/bin/python","model":"relative"}"#] {
                do {
                    _ = try Runtime.parse(Data(invalid.utf8))
                    throw TestFailure("invalid configuration accepted")
                } catch is TestFailure { throw TestFailure("configuration") } catch {}
            }
            try Runtime.checkVoice(Data(#"{"espeak":{"voice":"en-us"}}"#.utf8))
            for invalid in [#"{"espeak":{"voice":"fr"}}"#,
                            #"{"espeak":{"voice":"en-us"},"phoneme_type":"pinyin"}"#] {
                do {
                    try Runtime.checkVoice(Data(invalid.utf8))
                    throw TestFailure("unsupported phonemizer")
                } catch is CocoaError {}
            }
            print("PASS configuration path and voice checks")
            if CommandLine.arguments.contains("--speech") { try speechTest(recognized); try timingChecks() }
        } catch let failure as TestFailure {
            print("FAIL", failure.description)
            exit(1)
        } catch {
            print("FAIL check local runtime configuration, voice and framework availability")
            exit(1)
        }
    }
}
