// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import AVFoundation
import CoreText

struct TestFailure: Error, CustomStringConvertible {
    let description: String
    init(_ message: String) { description = message }
}

func selfTest() throws -> String {
    try queueTest()
    var checks = 0
    func check(_ ok: Bool, _ label: String) throws {
        guard ok else { throw TestFailure(label) }
        checks += 1
    }
    var replies = Replies()
    func stable(_ lines: [String], _ expected: String?, _ label: String) throws {
        try check(replies.observe(lines) == nil, label + " first sample")
        try check(replies.observe(lines) == expected, label)
    }
    try stable(["Existing label"], nil, "silent baseline")
    try check(replies.observe(["Existing label", "Partial"]) == nil, "transient text")
    try stable(["Existing label", "  New   answer", "New answer"], "New answer", "deduplication")
    try stable(["Existing label", "New answer"], nil, "unchanged")
    try stable(["Existing label", "New", "answer"], nil, "reflow")
    try stable(["Existing label", "New answer continues"], "continues", "streamed suffix")
    try stable([], nil, "empty")
    try stable(["Existing label", "New answer continues"], nil, "reappearance")
    try check(replies.observe(["Another reply"]) == nil, "before error")
    replies.interrupted()
    try stable(["Another reply"], "Another reply", "error breaks stability")
    try stable([], nil, "first two blanks")
    try stable([], nil, "sustained blanks")
    try stable(["Another reply"], "Another reply", "repeat after sustained blank")
    replies = Replies()
    try stable(["Visible on resume"], nil, "reset")
    let long = Array(repeating: "Test", count: 521).joined(separator: " ")
    try check(chunks(long).joined(separator: " ") == long, "long reply")
    try check(chunks(String(repeating: "a", count: 1000)).map(\.count) == [450,450,100], "unbroken word")
    print("PASS: \(checks) reply and chunk checks")

    let fixtures = [
        ["Hello from SkyVoice", "This is a local test"],
        ["Hello from Ryan", "This is a local test"],
        ["A small fox waves hello", "This is a local test"]
    ]
    var recognized = ""
    for (index, labels) in fixtures.enumerated() {
        guard let context = CGContext(data: nil, width: 960, height: 240, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { throw TestFailure("bitmap allocation") }
        context.setFillColor(CGColor(gray: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 960, height: 240))
        for (i, label) in labels.enumerated() {
            context.textPosition = CGPoint(x: 40, y: 150 - i * 100)
            let line = NSAttributedString(string: label, attributes: [
                .font: NSFont.systemFont(ofSize: 60), .foregroundColor: NSColor.white])
            CTLineDraw(CTLineCreateWithAttributedString(line), context)
        }
        guard let image = context.makeImage() else { throw TestFailure("synthetic image") }
        let lines = try recognize(image)
        try check(lines == labels, "synthetic OCR mismatch, fixture \(index)")
        replies = Replies()
        try stable([], nil, "blank baseline")
        let phrase = labels.joined(separator: " ")
        try stable(lines, phrase, "synthetic reply")
        if index == 0 { recognized = lines.joined(separator: " ") }
    }
    print("PASS three exact two-line Vision fixtures and stable replies")
    return recognized
}

func queueTest() throws {
    var queue = SpeechQueue()
    let question = "Is this allowed?"
    queue.update([question], at: 10)
    queue.append(question)
    queue.update([], at: 310)
    guard queue.pop() == nil else { throw TestFailure("erased queue") }
    queue.update([question], at: 610)
    queue.append(question)
    let job = queue.pop()!
    guard !queue.playable(job, ready: 800, at: 820) else { throw TestFailure("old scan") }
    queue.update(["Different reply"], at: 910)
    guard !queue.playable(job, ready: 800, at: 920) else { throw TestFailure("erased during synthesis") }
    queue.update([question], at: 1210)
    guard !queue.playable(job, ready: 1100, at: 1220) else { throw TestFailure("revived") }
    queue.append(question)
    queue.update([question], at: 7300)
    guard queue.pop() == nil else { throw TestFailure("stale queue") }
    let longLabel = Array(repeating: "word", count: 50).joined(separator: " ")
    queue.update([longLabel], at: 8000)
    queue.append(longLabel)
    let firstPart = queue.pop()!
    guard firstPart.phrase.count <= 110 && queue.jobs.isEmpty else { throw TestFailure("chunk") }
    queue.finished(firstPart, at: 8400)
    guard queue.pop() != nil else { throw TestFailure("continuation") }
    queue.update([], at: 8500)
    queue.finished(firstPart, at: 8800)
    guard queue.pop() == nil else { throw TestFailure("stale continuation") }
    print("PASS queue erasure, expiry, freshness and continuation")
}
