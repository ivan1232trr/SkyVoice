// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import Security

struct WindowIdentity {
    let bundle: String
    let pid: pid_t
    let frame: CGRect
    let onScreen: Bool

    func allowed(verify: (pid_t) -> Bool = signedSkydive) -> Bool {
        bundle == "com.openai.sky.dive" && pid > 0 && onScreen &&
        frame.width > 500 && frame.height > 400 && verify(pid)
    }
}

func signedSkydive(_ pid: pid_t) -> Bool {
    var code: SecCode?
    var requirement: SecRequirement?
    let rule = "anchor apple generic and identifier \"com.openai.sky.dive\" and certificate leaf[subject.OU] = \"2DC432GLL2\""
    let attributes = [kSecGuestAttributePid as String: NSNumber(value: pid)] as CFDictionary
    let flags = SecCSFlags(rawValue: 0)
    guard SecCodeCopyGuestWithAttributes(nil, attributes, flags, &code) == errSecSuccess,
          let code, SecRequirementCreateWithString(rule as CFString, flags, &requirement) == errSecSuccess,
          let requirement else { return false }
    return SecCodeCheckValidity(code, flags, requirement) == errSecSuccess
}

func replyLines(_ lines: [String]) -> [String] {
    let controls: Set<String> = ["skydive","quit skydive","stop skydive","mute microphone",
        "unmute microphone","screen & system audio recording","system settings","open system settings",
        "pause","resume","cancel","stop","allow","don’t allow","don't allow","quit","typing","voice"]
    return lines.map { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
        .filter { !$0.isEmpty && !controls.contains($0.lowercased()) }
}

struct Job {
    let phrase: String
    let source: [UUID]
    let queued: Double
    let remaining: ArraySlice<String>
}

struct SpeechQueue {
    private(set) var jobs: [Job] = []
    private var appearances: [CGWindowID: [String: UUID]] = [:]
    private var live = Set<UUID>()
    private(set) var scanned = 0.0

    mutating func update(_ lines: [String], at time: Double) {
        updateWindows([0:lines], at: time)
    }

    mutating func updateWindows(_ windows: [CGWindowID:[String]], at time: Double) {
        scanned = time
        var next: [CGWindowID:[String:UUID]] = [:]
        live.removeAll()
        for (id, lines) in windows {
            for text in lines {
                let token = appearances[id]?[text] ?? next[id]?[text] ?? UUID()
                next[id, default: [:]][text] = token
                live.insert(token)
            }
        }
        appearances = next
        let valid = live
        jobs.removeAll { time - $0.queued > 6000 || !$0.source.allSatisfy(valid.contains) }
    }

    mutating func append(_ phrase: String, window: CGWindowID = 0, sources: [String]? = nil) {
        let lines = sources ?? [phrase]
        let ids = lines.compactMap { appearances[window]?[$0] }
        guard !ids.isEmpty, ids.count == lines.count else { return }
        let parts = chunks(phrase, limit: 110)
        guard let first = parts.first else { return }
        if jobs.count >= 8 { jobs.removeFirst() }
        jobs.append(Job(phrase: first, source: ids, queued: scanned, remaining: parts.dropFirst()))
    }

    mutating func finished(_ job: Job, at time: Double) {
        guard jobs.isEmpty, job.source.allSatisfy(live.contains), time - scanned < 1500,
              let part = job.remaining.first else { return }
        jobs.append(Job(phrase: part, source: job.source, queued: time, remaining: job.remaining.dropFirst()))
    }

    mutating func pop() -> Job? { jobs.isEmpty ? nil : jobs.removeFirst() }
    func current(_ job: Job, at time: Double) -> Bool {
        job.source.allSatisfy(live.contains) && time - job.queued <= 6000 && time - scanned < 1500
    }
    func playable(_ job: Job, ready: Double, at time: Double) -> Bool {
        scanned > ready && current(job, at: time)
    }
}
