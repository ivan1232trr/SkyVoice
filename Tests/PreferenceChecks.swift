// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

@MainActor func preferenceChecks() throws {
    let name="skyvoice.test."+UUID().uuidString
    let store=UserDefaults(suiteName:name)!
    defer { store.removePersistentDomain(forName:name) }
    let a=PanelState(mock:false,store:store)
    let voices=VoiceEntry.all.map { Runtime(python:"/bin/sh",model:"/fixture/"+$0.filename) }
    a.voices=voices
    a.select(1)
    a.setSpeed(1.35)
    a.heard.insert(a.entry.id)
    a.score(4)
    let b=PanelState(mock:false,store:store)
    guard b.speed==1.35, b.preferences.restore(Array(voices.reversed()))==3,
          b.preferences.restore([voices[0]]) == -1, store.dictionary(forKey:"personalFluency")?[a.entry.id] as? Int == 4
        else { throw TestFailure("preference restore") }
    let mock=PanelState(mock:true,store:store)
    mock.setSpeed(0.5)
    guard b.preferences.speed==1.35 else { throw TestFailure("mock write") }
    store.set(-2,forKey:"speed")
    guard b.preferences.speed==1 else { throw TestFailure("invalid speed") }
    let fm=FileManager.default
    let base=fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer {try? fm.removeItem(at:base)}
    let file=base.appendingPathComponent("Contents/Resources/PiperRuntime/bin/python3")
    try fm.createDirectory(at:file.deletingLastPathComponent(),withIntermediateDirectories:true)
    func engine(_ flag:Bool) -> SpeechEngine {
        SpeechEngine.resolve(bundle:base,external:"/bin/sh",expectsBundle:flag)
    }
    guard engine(true) == .damaged, engine(false).canChoose, engine(false).path=="/bin/sh" else {throw TestFailure("fallback")}
    try fm.createSymbolicLink(atPath:file.path,withDestinationPath:"/bin/sh")
    guard engine(true) == .damaged else {throw TestFailure("engine escape")}
    try fm.removeItem(at:file)
    try fm.copyItem(at:Bundle.main.executableURL!,to:file)
    guard case .bundled = engine(true), !engine(true).canChoose else {throw TestFailure("included engine")}
    b.engine=engine(true)
    b.voices=voices
    for page in SetupPage.allCases {
        b.page=page
        let v=NSHostingView(rootView:Controller(state:b,settings:true))
        guard v.fittingSize.width==806, v.fittingSize.height==590 else {throw TestFailure("setup page")}
    }
    b.transferring=true
    b.select(2)
    guard b.selected==0, !b.ready else {throw TestFailure("download lock")}
    b.cancelTransfer()
    guard b.transferPhase == .cancelling else {throw TestFailure("cancel UI")}
    print("PASS preference restore, missing voice, mock isolation, engine selection and containment, setup pages and transfer lock")
}

@MainActor func onboardingChecks() throws {
    let home=VoiceHome.root
    let name="skyvoice.setup."+UUID().uuidString
    let defaults=UserDefaults(suiteName:name)!
    let fm=FileManager.default
    defer {try? fm.removeItem(at:home); defaults.removePersistentDomain(forName:name)}
    func session() -> Watcher {
        let state=PanelState(mock:false,store:defaults)
        state.engine = .bundled(URL(fileURLWithPath:"/bin/sh"))
        let watcher=Watcher(state)
        state.perform = { [weak watcher] action in if action == .refresh { watcher?.refresh() } }
        watcher.refresh()
        return watcher
    }
    let watch=session()
    let model=watch.state
    guard model.phase == .missing, !model.ready, model.access==nil else {throw TestFailure("empty start")}
    let pair=VoiceHome.managed
    try fm.createDirectory(at:pair.deletingLastPathComponent(),withIntermediateDirectories:true)
    try Data([42]).write(to:pair)
    try Data(#"{"espeak":{"voice":"en"}}"#.utf8).write(to:pair.appendingPathExtension("json"))
    // The installer has its own pinned integrity tests. No worker runs for this UI fixture.
    model.transferring=true
    model.finishInstall(pair)
    guard model.ready, model.page == .playback, model.voice?.model==pair.path else {throw TestFailure("post-install")}
    model.setSpeed(1.15)
    model.nextPage()
    guard model.page == .privacy, model.access==nil, !model.locked else {throw TestFailure("preflight isolation")}
    let second=session()
    guard second.state.voice?.model==pair.path,second.state.speed==1.15,second.state.phase == .stopped else {throw TestFailure("relaunch")}
    try fm.removeItem(at:pair)
    second.refresh()
    guard !second.state.ready,second.state.phase == .missing else {throw TestFailure("lost voice")}
    print("PASS isolated setup, post-install, playback, privacy, relaunch, missing pair. No access preflight")
}
