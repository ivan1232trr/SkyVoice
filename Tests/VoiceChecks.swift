// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

@MainActor func catalogChecks() throws {
    let entries = VoiceEntry.all
    guard Set(entries.map(\.id)).count == 5 else { throw TestFailure("catalog count") }
    let mock = Desktop(mock:true)
    let state = mock.state
    state.scenario(.stopped)
    for item in entries {
        let parts = item.id.split(separator:"-")
        let path = "/rhasspy/piper-voices/resolve/890beba2eedb4aa016bdea94cd4f8b0b47dfd359/en/\(parts[0])/\(parts[1])/\(parts[2])/"
        guard item.model.path == path + item.id + ".onnx",item.config.path == item.model.path + ".json",
              item.card.path == path.replacingOccurrences(of:"/resolve/",with:"/blob/") + "MODEL_CARD",
              item.sha.count == 64, item.configSHA.count == 64, item.model.query == "download=true",
              item.config.query == "download=true",item.terms.hasPrefix("https://"),
              [item.model,item.config,item.card].allSatisfy(VoiceNetwork.permits)
        else { throw TestFailure("pinned voice URLs") }
        state.browsing = item.id
        let view=NSHostingView(rootView:VoiceSetup(state:state).frame(width:640,height:430))
        guard view.fittingSize.width == 640, state.entry == item else { throw TestFailure("catalog layout") }
        state.downloadRyan()
        state.choosePair()
        state.useEntry()
        state.score(5)
        mock.handle(.audition)
        guard state.installation == nil, state.scores.values.isEmpty, state.voices.isEmpty,
              state.engine.path == nil, !state.sampling else { throw TestFailure("mock side effect") }
    }
    var scores=PersonalScores()
    guard scores.label(.ryan)=="Unrated" else { throw TestFailure("invented score") }
    scores.set(4,for:.ryan)
    scores=PersonalScores(scores.values)
    guard scores.label(.ryan)=="You • 4/5", scores.label(entries[1])=="Unrated" else { throw TestFailure("score isolation") }
    scores.set(0,for:.ryan)
    guard scores.values.isEmpty else { throw TestFailure("clear score") }
    let realState=PanelState(mock:false)
    realState.voices = entries.map { Runtime(python:"/unused",model:"/fixture/"+$0.filename) }
    realState.browsing=entries[2].id
    realState.phase = .watching
    realState.useEntry()
    guard realState.selected==0 else { throw TestFailure("locked selection") }
    realState.phase = .paused
    realState.useEntry()
    guard realState.selected==2 else { throw TestFailure("choose voice") }
    for bad in ["http://huggingface.co","https://huggingface.co.evil.example","https://user@huggingface.co","file:///fixture","https://cdn.hf.co:8443"] {
        guard !VoiceNetwork.permits(URL(string:bad)) else { throw TestFailure("redirect guard") }
    }
    print("PASS 5 catalog entries, pinned pairs, UI preview isolation, selection locks, personal scores, URL policy")
}

final class PhaseLog: @unchecked Sendable {
    private let lock=NSLock()
    private var log=[TransferPhase]()
    func record(_ phase:TransferPhase) { lock.withLock { log.append(phase) } }
    var phases:[TransferPhase] { lock.withLock { log } }
}

func transferChecks() async throws {
    let fm=FileManager.default
    let temp=fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer {try? fm.removeItem(at:temp)}
    let config=Data(#"{"espeak":{"voice":"en-us"},"num_speakers":1}"#.utf8)
    let fake=Data("fixture only".utf8)
    let v=VoiceEntry.ryan
    let test=VoiceEntry(id:v.id,name:v.name,evidence:v.evidence,terms:v.terms,sha:VoiceEntry.digest(fake),configSHA:VoiceEntry.digest(config))
    for mode in ["bad config","short","bad model","network error","cancel","race","ok","exists"] {
        var urls=[URL]()
        let log=PhaseLog()
        let install=RyanInstaller(root:temp,fixture:test,sizes:[config.count,fake.count],progress:{phase,_ in log.record(phase)}) { url, dst, _ in
            urls.append(url)
            if url == v.config {
                try (mode == "bad config" ? Data(repeating:42,count:config.count) : config).write(to:dst)
                return
            }
            guard url == v.model else { throw TestFailure("unexpected URL") }
            switch mode {
            case "network error": throw URLError(.timedOut)
            case "cancel": throw CancellationError()
            case "short": try fake.dropLast().write(to:dst)
            case "bad model": try Data(repeating:0,count:fake.count).write(to:dst)
            case "race":
                try fm.createDirectory(at:temp.appendingPathComponent("Ryan-High"),withIntermediateDirectories:true)
                try fake.write(to:dst)
            default: try fake.write(to:dst)
            }
        }
        do {
            let file=try await install.install()
            guard mode=="ok", urls == [v.config,v.model] else { throw TestFailure("unexpected install") }
            guard log.phases == [.connecting,.metadata,.model,.checking,.saving] else {throw TestFailure("install stages")}
            try test.validatePair(file)
        } catch let failure as TestFailure { throw failure }
        catch {
            switch mode {
            case "bad config","short","bad model": guard (error as? InstallFailure) == .integrity else { throw error }
            case "race","exists": guard (error as? InstallFailure) == .exists else { throw error }
            case "cancel": guard error is CancellationError else { throw error }
            case "network error": guard (error as? URLError)?.code == .timedOut else { throw error }
            default: throw error
            }
        }
        let contents=try fm.contentsOfDirectory(atPath:temp.path)
        if mode=="race" {
            let competing=temp.appendingPathComponent("Ryan-High")
            guard try fm.contentsOfDirectory(atPath:competing.path).isEmpty else { throw TestFailure("overwritten") }
            try fm.removeItem(at:competing)
        } else if mode=="ok" || mode=="exists" {
            guard contents==["Ryan-High"] else { throw TestFailure("staging leftovers") }
            try test.validatePair(temp.appendingPathComponent("Ryan-High/"+v.filename))
        } else if !contents.isEmpty { throw TestFailure("partial files") }
        if mode=="bad config" && urls.count != 1 || mode=="exists" && !urls.isEmpty { throw TestFailure("unnecessary request") }
    }
    print("PASS mock transfers: success, corrupt JSON, truncated/corrupt model, timeout, cancellation, race, existing pair")
}
