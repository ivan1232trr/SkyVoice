// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

struct PersonalScores {
    private(set) var values = [String:Int]()
    init(_ saved:[String:Int] = [:]) {
        values = saved.filter { key, value in VoiceEntry.all.contains { $0.id == key } && (1...5).contains(value) }
    }
    mutating func set(_ score:Int, for voice:VoiceEntry) {
        if score == 0 { values.removeValue(forKey:voice.id) }
        else if (1...5).contains(score) { values[voice.id]=score }
    }
    func label(_ voice:VoiceEntry) -> String { values[voice.id].map { "You • \($0)/5" } ?? "Unrated" }
}

extension PanelState {
    var entry: VoiceEntry { VoiceEntry.all.first { $0.id == browsing } ?? .ryan }
    var indexForEntry: Int? { voices.firstIndex { $0.modelURL.lastPathComponent == entry.filename } }
    var busy: Bool { locked || transferring || checkingPair }
    var ready: Bool { voice != nil && !busy }
    func score(_ value:Int) {
        guard !mock, !busy, value == 0 || heard.contains(entry.id) || scores.values[entry.id] != nil else { return }
        scores.set(value,for:entry)
        preferences.store?.set(scores.values,forKey:"personalFluency")
    }
    func useEntry() {
        guard !mock, !busy, let index=indexForEntry else { return }
        select(index)
        detail="Selected " + entry.name + ". Start when ready."
    }
    func readSetup() {
        guard !mock else { return }
        scores=PersonalScores(preferences.store?.dictionary(forKey:"personalFluency") as? [String:Int] ?? [:])
        let config=try? JSONDecoder().decode(Runtime.self,from:Data(contentsOf:VoiceHome.settings))
        #if !TESTING
        engine = SpeechEngine.resolve(bundle:Bundle.main.bundleURL,external:"",expectsBundle:true)
        #endif
        configuredPaths=(config.map { [$0.model] + ($0.additionalModels ?? []) } ?? []).filter { $0.hasPrefix("/") }
        if FileManager.default.fileExists(atPath:VoiceHome.managed.path) && !configuredPaths.contains(VoiceHome.managed.path) {
            configuredPaths.insert(VoiceHome.managed.path,at:0)
        }
    }
    func saveSetup(adding path:String) {
        guard !mock, !busy else { return }
        var paths=configuredPaths
        paths.removeAll { $0 == path }
        paths.insert(path,at:0)
        do {
            let config = SetupFile(python:"", paths:paths)
            try config.write()
            perform(.refresh)
            if let i=voices.firstIndex(where:{$0.model==path}) { select(i) }
            if engine == .damaged { report("Voice saved. Replace the damaged app to use Piper.",error:true) }
            else if voice?.model != path { report("Voice unavailable. Check the .onnx file and matching JSON in Voices.",error:true) }
            else { report("Saved. Preview to check the engine and voice together.") }
        } catch { report("Could not save settings. Check available space and Application Support access.",error:true) }
    }
    func choosePair() {
        guard !mock, !busy else { return }
        let panel=NSOpenPanel()
        panel.message="Choose a trusted English .onnx with its .onnx.json beside it. Catalog filenames must match the pinned files."
        guard panel.runModal() == .OK, let file=panel.url else {return}
        guard file.pathExtension == "onnx" else { report("Choose the .onnx model, leaving its .onnx.json beside it.",error:true); return }
        checkingPair=true
        report("")
        Task {
            defer { checkingPair=false }
            do {
                let item=VoiceEntry.matching(file.path)
                try await Task.detached {
                    if let item { try item.validatePair(file) }
                    else { try Runtime.checkVoice(Data(contentsOf:file.appendingPathExtension("json"))) }
                }.value
                if let item { browsing=item.id }
                checkingPair=false
                saveSetup(adding:file.path)
            } catch { report("Cannot verify this voice. Check its English model and adjacent .onnx.json against the same revision.",error:true) }
        }
    }
    func finishInstall(_ file:URL) {
        transferring=false
        saveSetup(adding:file.path)
        if !noticeError { page = .playback }
    }
    func downloadRyan() {
        guard !mock, !busy, entry == .ryan else { return }
        transferring=true
        report("")
        received=0
        transferPhase = .connecting
        let id=UUID()
        transferID=id
        installation=Task {
            defer { transferring=false; installation=nil }
            do {
                let file=try await RyanInstaller { [weak self = self] phase,bytes in
                    Task { @MainActor in
                        guard let self, self.transferring, self.transferID==id, self.transferPhase != .cancelling else { return }
                        self.transferPhase=phase
                        self.received=bytes
                    }
                }.install()
                finishInstall(file)
            } catch {
                if Task.isCancelled { report("Download cancelled. You can try again.") }
                else { report((error as? InstallFailure ?? .transfer).rawValue,error:true) }
            }
        }
    }
}

// Preserve the settings schema without saving an interpreter path.
struct SetupFile: Codable {
    let python:String
    let paths:[String]
    func write() throws {
        try FileManager.default.createDirectory(at:VoiceHome.root,withIntermediateDirectories:true)
        let raw=Runtime(python:python,model:paths.first ?? "",additionalModels:Array(paths.dropFirst()))
        try JSONEncoder().encode(raw).write(to:VoiceHome.settings,options:.atomic)
    }
}

@MainActor struct VoiceSetup:View {
    @ObservedObject var state:PanelState
    var entry:VoiceEntry { state.entry }
    func link(_ text:String,_ url:URL) -> some View {
        Button(text) {
            if !state.mock && !NSWorkspace.shared.open(url) { state.report("Could not open the link. Check your browser.",error:true) }
        }.buttonStyle(.link).disabled(state.mock).help(url.absoluteString)
    }
    var body:some View {
        VStack(alignment:.leading,spacing:12) {
            Picker("Browse",selection:$state.browsing) {
                ForEach(VoiceEntry.all) { item in
                    Text(item.name+" · "+item.region+" · "+state.scores.label(item)).tag(item.id)
                }
            }.disabled(state.busy)
            VStack(alignment:.leading,spacing:8) {
                Text("Hugging Face  /  rhasspy/piper-voices  /  " + entry.id).font(.headline)
                Text(entry.evidence)
                if entry == .ryan {
                    Text(VoiceEntry.rights)
                    Text("High reports training from scratch. The Lessac reference concerns Medium.").font(.caption)
                } else { Text("Dataset terms alone do not clear the weights or output.") }
                HStack(spacing:14) {
                    link("Model card",entry.card)
                    link(entry == .ryan ? "BY-NC-SA" : "Source terms",URL(string:entry.terms)!)
                    if entry == .ryan {
                        link("Corpus terms",URL(string:VoiceEntry.form)!)
                        link("Ryan-TTS",URL(string:VoiceEntry.repo)!)
                    }
                }
                if entry == .ryan {
                    HStack(spacing:14) {
                        link("Corpus",URL(string:VoiceEntry.corpus)!)
                        link("BY-NC-ND",URL(string:"https://creativecommons.org/licenses/by-nc-nd/4.0/")!)
                        link("BY-NC",URL(string:"https://creativecommons.org/licenses/by-nc/4.0/")!)
                    }
                }
            }.font(.callout).frame(maxWidth:.infinity,alignment:.leading).padding(14)
                .background(Color.indigo.opacity(0.07),in:RoundedRectangle(cornerRadius:12))
            Text("Downloads contact Hugging Face. Links open your browser.").font(.callout).foregroundStyle(.secondary)
            HStack {
                if entry == .ryan && !state.configuredPaths.contains(VoiceHome.managed.path) && state.indexForEntry == nil {
                    Button("Download Ryan High · 121 MB") { state.downloadRyan() }.buttonStyle(.borderedProminent)
                }
                Button("Add local voice…") { state.choosePair() }
                if state.indexForEntry != nil {
                    Button("Audition at 1×") { state.perform(.audition) }
                    Button("Use this voice") { state.useEntry() }.buttonStyle(.borderedProminent)
                }
            }.disabled(state.busy || state.mock)
            DisclosureGroup("Manual download and setup") {
                VStack(alignment:.leading,spacing:6) {
                    HStack { link("Model (.onnx)",entry.model); link("Matching JSON",entry.config) }
                    Text("Keep these names together in one trusted folder. Choose Add local voice and select the .onnx file.")
                    Text(entry.filename + "\n" + entry.filename + ".json").font(.caption.monospaced()).textSelection(.enabled)
                    Text("Revision " + VoiceEntry.revision).font(.caption).textSelection(.enabled)
                }.frame(maxWidth:.infinity,alignment:.leading)
            }
            if state.indexForEntry != nil || state.scores.values[entry.id] != nil {
            Divider()
            Picker("My fluency",selection:Binding(get:{state.scores.values[entry.id] ?? 0},set:{state.score($0)})) {
                Text("Unrated").tag(0)
                ForEach(1...5,id:\.self) { Text("\($0) / 5").tag($0) }
            }.disabled(state.mock || state.busy || (!state.heard.contains(entry.id) && state.scores.values[entry.id] == nil))
            Text("After an audition, rate smoothness from 1 (choppy) to 5 (smooth). Only your own ratings appear here. Choose Unrated to clear.").font(.caption).foregroundStyle(.secondary)
            } else { Text("Unrated until you audition and rate a voice on this Mac.").font(.caption).foregroundStyle(.secondary) }
        }.fixedSize(horizontal:false,vertical:true)
    }
}
