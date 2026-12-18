// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

enum Phase: String, CaseIterable {
    case stopped = "Stopped", paused = "Paused", waiting = "Waiting for Skydive"
    case watching = "Watching", speaking = "Speaking", preparing = "Preparing speech"
    case permission = "Screen access needed", missing = "Voice unavailable"
    case failed = "Speech failed", retry = "Scan failed"
    var monitoring: Bool { [.waiting,.watching,.speaking,.preparing,.retry].contains(self) }
    var color: Color {
        switch self {
        case .missing,.failed,.permission,.retry: return .orange
        case .watching,.speaking: return .green
        case .waiting,.preparing: return .blue
        default: return .secondary
        }
    }
}

enum Action { case toggle, stop, sample, audition, refresh, settings, screenSettings, checkAccess, quit }

@MainActor final class PanelState: ObservableObject {
    let mock: Bool
    let preferences: PlaybackPreferences
    @Published var page = SetupPage.voice
    @Published var engine = SpeechEngine.missing
    @Published var noticeError = false
    @Published var transferPhase = TransferPhase.connecting
    @Published var received = 0
    var transferID = UUID()
    @Published var checkingPair = false
    @Published var browsing = VoiceEntry.ryan.id
    @Published var configuredPaths: [String] = []
    @Published var notice = ""
    @Published var transferring = false
    @Published var scores = PersonalScores()
    @Published var heard = Set<String>()
    var installation: Task<Void,Never>?
    var auditionID: String?
    @Published var phase: Phase = .stopped
    @Published var detail = "Start to watch for new text."
    @Published var access: Bool?
    @Published var voices: [Runtime] = []
    @Published var selected = 0
    @Published var speed = 1.0
    @Published var sampling = false
    @Published var timing = ""
    var dismissDragPanel: () -> Void = {}
    var perform: (Action) -> Void = { _ in }
    var voice: Runtime? { voices.indices.contains(selected) ? voices[selected] : nil }
    var locked: Bool { phase.monitoring || sampling }
    var primary: String {
        if phase.monitoring { return "Pause" }
        return phase == .paused ? "Resume" : "Start"
    }
    init(mock: Bool, store: UserDefaults? = nil) {
        self.mock = mock
        #if TESTING
        preferences = PlaybackPreferences(store:mock ? nil : store)
        #else
        preferences = PlaybackPreferences(store:mock ? nil : (store ?? .standard))
        #endif
        speed = preferences.speed
    }
    func display(_ value: Phase, _ message: String) {
        phase = value
        detail = message
    }
    func scenario(_ value: Phase) {
        guard mock else { return }
        access = value == .permission ? false : nil
        display(value, "Mock state only • No monitoring or audio")
    }
}

@MainActor struct Controller: View {
    @ObservedObject var state: PanelState
    var settings = false

    var body: some View {
        if settings {
            HStack(spacing:0) {
                sidebar
                Divider()
                VStack(alignment:.leading,spacing:0) {
                    ScrollView {
                        VStack(alignment:.leading,spacing:16) {
                            Text(title).font(.title.bold()).accessibilityAddTraits(.isHeader)
                            switch state.page {
                            case .voice: VoiceSetup(state:state)
                            case .playback: playback
                            case .privacy: privacy
                            }
                        }.frame(maxWidth:.infinity,alignment:.leading).padding(24)
                    }.id(state.page)
                    Divider()
                    HStack(spacing:12) {
                        status
                        Spacer(minLength:0)
                        controls
                    }.padding(18).frame(minHeight:88)
                }
            }.frame(width:806,height:590)
        } else {
            VStack(alignment:.leading,spacing:14) {
                HStack { brand; Spacer(); controls }
                status
                if state.mock { scenarios }
                if !state.mock && state.access == nil && !state.busy {
                    Button("Screen access…") { state.page = .privacy; state.perform(.settings) }
                }
                Divider()
                if !state.voices.isEmpty { voicePicker } else { Text("Choose a voice in Settings").font(.headline) }
                speed
                Text("Start reads visible text in matching Skydive windows. Pause before showing sensitive content.")
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
                if !state.timing.isEmpty { Text(state.timing).font(.caption).foregroundStyle(.secondary) }
                HStack {
                    Button("Settings…") { state.perform(.settings) }.keyboardShortcut(",")
                    Spacer()
                    quit
                }
            }.padding(18).frame(width:380,alignment:.leading).background(Color(nsColor:.windowBackgroundColor))
        }
    }
    var title:String {
        switch state.page {
        case .voice: return "Choose a voice"
        case .playback: return "Listen and adjust"
        case .privacy: return "Allow screen access"
        }
    }
    var brand:some View {
        HStack {
            Image(systemName:"waveform").font(.title2.bold()).foregroundStyle(.white)
                .frame(width:34,height:34).background(Color.indigo.gradient,in:RoundedRectangle(cornerRadius:10))
                .accessibilityHidden(true)
            Text("SkyVoice").font(.title3.bold())
        }
    }
    var quit:some View {
        Button("Quit SkyVoice") { state.perform(.quit) }.keyboardShortcut("q")
    }
    var scenarios:some View {
        Picker("Preview",selection:Binding(get:{state.phase},set:{state.scenario($0)})) {
            ForEach(Phase.allCases,id:\.self) { Text($0.rawValue).tag($0) }
        }.labelsHidden().accessibilityLabel("Mock state")
    }
    var sidebar:some View {
        VStack(alignment:.leading,spacing:8) {
            brand.padding(.bottom,22)
            ForEach(Array(SetupPage.allCases.enumerated()),id:\.offset) { i,page in
                Button {
                    state.page=page
                } label:{
                    HStack {
                        Image(systemName:page.symbol).frame(width:19)
                        Text(page.rawValue).fontWeight(.medium)
                        Spacer()
                        Text("⌘\(i+1)").font(.caption).foregroundStyle(.secondary)
                    }.padding(9).background(state.page==page ? Color.accentColor.opacity(0.16) : .clear,
                                            in:RoundedRectangle(cornerRadius:8)).contentShape(Rectangle())
                }.buttonStyle(.plain).keyboardShortcut(KeyEquivalent(Character(String(i+1))))
                    .accessibilityAddTraits(state.page==page ? .isSelected : [])
            }
            Spacer()
            if state.mock { scenarios }
            Label(engineTitle,systemImage:state.engine.path == nil ? "exclamationmark.circle" : "cpu")
                .font(.callout.bold())
            Text(engineNote).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            Divider().padding(.vertical,8)
            quit
        }.padding(16).frame(width:202).background(.regularMaterial)
    }
    var engineTitle:String {
        switch state.engine {
        case .missing: return "Engine unavailable"
        case .damaged: return "Engine unavailable"
        case .bundled: return "Built-in Piper"
        case .external: return "External Piper"
        }
    }
    var engineNote:String {
        switch state.engine {
        case .missing: return "Replace this copy with a trusted build containing Piper."
        case .damaged: return "The included engine is missing or damaged. Replace the app with a trusted build."
        case .bundled: return "Included in this build. Voice files stay separate."
        case .external: return "Environment selected. Preview to test it."
        }
    }
    var status:some View {
        VStack(alignment:.leading,spacing:5) {
            if state.transferring || state.checkingPair {
                Text(state.checkingPair ? "Verifying local voice…" : state.transferPhase.label).bold()
                if state.transferPhase == .model && state.received>0 {
                    ProgressView(value:Double(state.received),total:120786792).accessibilityLabel("Model download")
                } else { ProgressView().controlSize(.small) }
            } else {
                let onboarding = state.phase == .missing && state.configuredPaths.isEmpty && !state.noticeError
                Label(onboarding ? "Get started" : state.sampling ? "Preview" : state.phase.rawValue,
                      systemImage: onboarding ? "waveform" : state.noticeError || state.phase.color == .orange ? "exclamationmark.triangle" : "circle.fill")
                    .font(.headline).foregroundStyle(onboarding ? Color.accentColor : state.noticeError ? Color.orange : state.phase.color)
                Text(state.notice.isEmpty ? state.detail : state.notice).fixedSize(horizontal:false,vertical:true)
            }
        }.accessibilityElement(children:.combine)
    }
    @ViewBuilder var controls:some View {
        if state.transferring {
            Button("Cancel") { state.cancelTransfer() }.keyboardShortcut(".")
                .disabled([.saving,.cancelling].contains(state.transferPhase))
        } else if state.sampling {
            Button("Stop preview") { state.perform(.stop) }.keyboardShortcut(".")
        } else if state.phase.monitoring {
            Button("Pause") { state.perform(.toggle) }.buttonStyle(.borderedProminent).keyboardShortcut(.return,modifiers:.command)
            Button("Stop") { state.perform(.stop) }.keyboardShortcut(".")
        } else if settings && state.page != .privacy {
            Button("Continue") { state.nextPage() }.disabled(state.checkingPair ||
                (state.page == .voice ? state.configuredPaths.isEmpty && state.voices.isEmpty : !state.ready))
        } else if !settings && (!state.ready || state.phase == .permission) && !state.mock {
            Button("Set up…") {
                if state.phase == .permission { state.page = .privacy }
                state.perform(.settings)
            }.buttonStyle(.borderedProminent)
        } else {
            Button(state.primary) { state.perform(.toggle) }.disabled(!state.ready && !state.mock)
                .buttonStyle(.borderedProminent).keyboardShortcut(.return,modifiers:.command)
        }
    }
    var voicePicker:some View {
        Picker("Voice",selection:Binding(get:{state.voice == nil ? -1 : state.selected},set:{state.select($0)})) {
            if state.voice == nil { Text("Choose a voice").tag(-1) }
            ForEach(state.voices.indices,id:\.self) { i in Text(state.voices[i].label).tag(i) }
        }.disabled(state.busy)
    }
    var speed:some View {
        VStack(spacing:6) {
            HStack {
                Text("Speed").bold()
                Text(String(format:"%.2f×",state.speed)).monospacedDigit()
                Spacer()
                Button("Reset") { state.setSpeed(1) }.controlSize(.small).disabled(state.speed==1)
                    .accessibilityLabel("Reset speed to normal")
            }
            Slider(value:Binding(get:{state.speed},set:{state.setSpeed($0)}),in:0.5...2,step:0.05) { Text("Speech speed") }
                .labelsHidden().accessibilityValue(String(format:"%.2f times",state.speed))
        }.disabled(state.busy)
    }
    var playback:some View {
        VStack(alignment:.leading,spacing:16) {
            Text(engineTitle).font(.headline)
            Text(engineNote)
            Divider()
            if !state.voices.isEmpty { voicePicker }
            else { Button("Add local voice…") { state.choosePair() }.disabled(state.busy || state.mock) }
            speed
            Text("Preview uses this speed without reading the screen.")
                .foregroundStyle(.secondary)
            HStack {
                Button("Preview voice") { state.perform(.sample) }.buttonStyle(.borderedProminent).disabled(!state.ready || state.mock)
                Button("Reload settings") { state.perform(.refresh) }.disabled(state.busy || state.mock)
            }
        }.fixedSize(horizontal:false,vertical:true)
    }
    var privacy:some View { AccessGuide(state:state) }
}
