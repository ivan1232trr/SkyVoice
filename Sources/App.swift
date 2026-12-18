// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

@MainActor final class Desktop: NSObject, NSApplicationDelegate {
    let state: PanelState
    let watcher: Watcher?
    var item: NSStatusItem!
    let popover = NSPopover()
    var panel: NSWindow?
    var preferences: NSWindow?
    var dragPanel:NSPanel?

    init(mock: Bool) {
        let model = PanelState(mock: mock)
        state = model
        watcher = mock ? nil : Watcher(model)
        super.init()
        state.dismissDragPanel = { [weak self] in self?.dragPanel?.orderOut(nil) }
        state.perform = { [weak self] in self?.handle($0) }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(openPanel)
        if let watcher {
            var last: Phase?
            watcher.changed = { [weak self] phase in
                guard last != phase else { return }
                last = phase
                self?.item.button?.image = NSImage(systemSymbolName:phase.monitoring ? "waveform" : "pause.circle",accessibilityDescription:"SkyVoice")
                self?.item.button?.toolTip = "SkyVoice • " + phase.rawValue
                self?.item.button?.title = phase.color == .orange ? "!" : ""
            }
            watcher.refresh()
            if state.voice == nil {
                if !state.configuredPaths.isEmpty { state.page = .playback }
                handle(.settings)
            } else if CommandLine.arguments.contains("--screen-access") {
                state.page = .privacy
                handle(.settings)
            }
            popover.behavior = .transient
            popover.contentViewController = NSHostingController(rootView:Controller(state:state))
        } else {
            item.button?.title = "SV Preview"
            state.scenario(.stopped)
            panel = window(false)
            openPanel()
        }
    }

    func window(_ settings: Bool) -> NSWindow {
        let view = NSHostingController(rootView:Controller(state:state,settings:settings))
        let window = NSWindow(contentViewController:view)
        window.styleMask = [.titled,.closable,.miniaturizable]
        window.title = (settings ? "SkyVoice Settings" : "SkyVoice") + (state.mock ? " — UI Preview" : "")
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }

    @objc func openPanel() {
        if let panel {
            NSApp.activate(ignoringOtherApps:true)
            panel.makeKeyAndOrderFront(nil)
        } else if popover.isShown { popover.performClose(nil) }
        else if let button = item.button {
            popover.show(relativeTo:button.bounds,of:button,preferredEdge:.minY)
        }
    }

    func handle(_ action: Action) {
        if action != .settings { state.report("") }
        switch action {
        case .screenSettings: showScreenSettings()
        case .checkAccess:
            guard !state.mock, !state.busy else {return}
            checkAccess(CGPreflightScreenCaptureAccess())
        case .settings:
            dragPanel?.orderOut(nil)
            popover.performClose(nil)
            if preferences == nil { preferences = window(true) }
            NSApp.activate(ignoringOtherApps:true)
            preferences?.makeKeyAndOrderFront(nil)
        case .quit: NSApp.terminate(nil)
        default:
            dragPanel?.orderOut(nil)
            if let watcher { watcher.handle(action) }
            else if action == .stop { state.scenario(.stopped) }
            else if action == .toggle { state.scenario(state.phase.monitoring ? .paused : .waiting) }
        }
    }
    func applicationWillTerminate(_ notification: Notification) { state.installation?.cancel(); watcher?.handle(.stop) }
}

#if !TESTING
@main struct Main {
    @MainActor static func main() {
        signal(SIGPIPE,SIG_IGN)
        if CommandLine.arguments.dropFirst().elementsEqual(["--download-ryan"]) { exit(RyanInstaller.cli()) }
        if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--check-engine" {
            // Offline, explicit Ryan self-check. Never create a Desktop or open an audio device.
            let engine=SpeechEngine.resolve(bundle:Bundle.main.bundleURL,external:"",
                expectsBundle:Bundle.main.object(forInfoDictionaryKey:"SkyVoiceIncludesPiper") as? Bool == true)
            let path=CommandLine.arguments[2]
            guard case .bundled(let url)=engine, VoiceEntry.matching(path) == .ryan else { exit(2) }
            let worker=PiperWorker(Runtime(python:url.path,model:path))
            do {
                let result=try worker.render("A small fox waves hello.")
                worker.close()
                guard result.data.starts(with:Data("RIFF".utf8)), result.data.dropFirst(44).contains(where:{$0 != 0}) else {exit(3)}
                print("PASS bundled Ryan synthesis",result.data.count,"bytes")
                exit(0)
            } catch { worker.close(); print("Engine or Ryan verification failed."); exit(1) }
        }
        let app = NSApplication.shared
        let delegate = Desktop(mock: CommandLine.arguments.contains("--ui-preview"))
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
        withExtendedLifetime(delegate) {}
    }
}
#endif
