// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

@MainActor func controllerChecks() throws {
    _ = NSApplication.shared
    let preview = Desktop(mock:true)
    guard preview.watcher == nil else { throw TestFailure("preview backend") }
    let model = preview.state
    preview.handle(.screenSettings)
    preview.handle(.checkAccess)
    guard preview.dragPanel == nil, model.access == nil else { throw TestFailure("mock access side effects") }
    let desktop=Desktop(mock:false)
    desktop.state.display(.permission,"Permission required")
    desktop.checkAccess(false)
    guard desktop.state.access==false, !desktop.state.phase.monitoring, desktop.state.noticeError else {throw TestFailure("denied access")}
    desktop.checkAccess(true)
    guard desktop.state.access==true, desktop.state.phase == .stopped, !desktop.state.noticeError else {throw TestFailure("permission starts monitoring")}
    guard AppDragSource.payload(nil)==nil, AppDragSource.payload(URL(fileURLWithPath:"/bin/sh"))==nil else {throw TestFailure("non-bundle drag")}
    if let path=ProcessInfo.processInfo.environment["SKYVOICE_DRAG_APP"] {
        let url=URL(fileURLWithPath:path)
        let board=NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        guard let file=AppDragSource.payload(url), board.writeObjects([file]),
              let item=board.pasteboardItems?.first,
              let value=item.string(forType:.fileURL), let decoded=URL(string:value),
              decoded.isFileURL, decoded.path==url.path, board.pasteboardItems?.count==1
        else { throw TestFailure("drag file URL") }
        print("PASS isolated drag pasteboard, exact SkyVoice app file URL")
    }
    print("PASS mock settings isolation, simulated allowed and denied checks keep monitoring off")
    for settings in [false,true] {
        let window = preview.window(settings)
        guard !window.isVisible, window.title.contains("UI Preview"),
              let size = window.contentView?.fittingSize, size.width > 300, size.height > 300
        else { throw TestFailure("mock window layout") }
        print("PASS offscreen",window.title,size)
    }
    for phase in Phase.allCases {
        model.scenario(phase)
        preview.handle(.sample)
        preview.handle(.refresh)
        guard model.phase == phase, !model.sampling, model.voices.isEmpty else { throw TestFailure("mock isolation") }
    }
    model.scenario(.speaking)
    preview.handle(.toggle)
    guard model.primary == "Resume" else { throw TestFailure("pause") }
    preview.handle(.toggle)
    guard model.phase == .waiting else { throw TestFailure("resume") }
    preview.handle(.stop)
    guard model.primary == "Start" else { throw TestFailure("stop") }
    try Watcher.checkReplay()
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:false)
    defer { try? FileManager.default.removeItem(at:folder) }
    let path = folder.appendingPathComponent("fixture.onnx")
    try Data([1]).write(to:path)
    let config = Runtime(python:"/bin/sh",model:path.path,additionalModels:[path.path,"/absent.onnx"])
    guard config.voices().isEmpty else { throw TestFailure("missing metadata") }
    try Data(#"{"espeak":{"voice":"en"}}"#.utf8).write(to:path.appendingPathExtension("json"))
    guard config.voices().count == 1 else { throw TestFailure("voice filter") }
    print("PASS mock isolation, transitions, returning window replay, baseline reset and voice filtering")
}
