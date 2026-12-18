// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI
import CoreGraphics

// An actual file URL on the drag pasteboard, never a file promise or a copy
// of the app's contents. Only the receiving app can decide to accept it.
@MainActor final class AppDragSource: NSView, NSDraggingSource {
    var appURL: URL?
    static func payload(_ url: URL?) -> NSURL? {
        guard let url, url.isFileURL, url.pathExtension == "app",
              Bundle(url:url)?.bundleIdentifier == "local.skyvoice.armreview",
              let tool=Bundle(url:url)?.executableURL,
              FileManager.default.isExecutableFile(atPath:tool.path) else { return nil }
        return url as NSURL
    }
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event:NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds,cursor:.openHand) }
    override func mouseDown(with event:NSEvent) {}
    override func mouseDragged(with event:NSEvent) {
        guard let url=Self.payload(appURL) else { return }
        let item=NSDraggingItem(pasteboardWriter:url)
        let point=convert(event.locationInWindow,from:nil)
        let icon=NSWorkspace.shared.icon(forFile:url.path!)
        item.setDraggingFrame(NSRect(x:point.x-32,y:point.y-32,width:64,height:64),contents:icon)
        beginDraggingSession(with:[item],event:event,source:self)
    }
    func draggingSession(_ session:NSDraggingSession, sourceOperationMaskFor context:NSDraggingContext) -> NSDragOperation {
        context == .outsideApplication ? .copy : []
    }
}

private struct DragSurface: NSViewRepresentable {
    let url:URL
    func makeNSView(context:Context) -> AppDragSource { AppDragSource() }
    func updateNSView(_ view:AppDragSource,context:Context) { view.appURL=url }
}

struct SkyVoiceTile:View {
    let url:URL?
    var body:some View {
        HStack(spacing:12) {
            Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:54,height:54)
            VStack(alignment:.leading,spacing:3) {
                Text("Drag SkyVoice.app").font(.headline)
                Text("Drop it in the screen recording list.").font(.callout).foregroundStyle(.secondary)
            }
            Spacer(minLength:0)
            Image(systemName:"arrow.up.right").foregroundStyle(.tint)
        }.padding(10).background(Color.accentColor.opacity(0.08),in:RoundedRectangle(cornerRadius:12))
            .overlay(RoundedRectangle(cornerRadius:12).strokeBorder(Color.accentColor.opacity(0.6),style:StrokeStyle(lineWidth:1,dash:[5,4])))
            .overlay { if let url { DragSurface(url:url).accessibilityHidden(true) } }
            .accessibilityElement(children:.combine)
            .accessibilityHint("Alternatively choose Show in Finder and use the plus button in System Settings.")
    }
}

@MainActor struct AccessGuide: View {
    @ObservedObject var state:PanelState
    var appURL:URL? { state.mock ? nil : AppDragSource.payload(Bundle.main.bundleURL) as URL? }
    var body:some View {
        VStack(alignment:.leading,spacing:9) {
            Label(state.access.map { $0 ? "Allowed at last check" : "Screen access needed" } ?? "Access hasn’t been checked",systemImage:"hand.raised").font(.headline)
            Text("macOS grants broad screen access. SkyVoice lists windows and reads matching signed Skydive windows. Even covered text may be spoken. Pause before showing private content.")
            Divider()
            Text("1. Open Privacy & Security → Screen & System Audio Recording").bold()
            Button("Open System Settings…") { state.perform(.screenSettings) }
                .buttonStyle(.borderedProminent).disabled(state.mock)
            Text("2. Drag the card below into the app list").bold()
            SkyVoiceTile(url:appURL)
            Text("Turn on SkyVoice if it’s already listed. Otherwise, confirm the addition and turn it on. If the drop fails, drag the selected app from Finder or use the + button.")
                .font(.callout)
            HStack {
                Button("Show in Finder") {
                    if let appURL { NSWorkspace.shared.activateFileViewerSelecting([appURL]) }
                }.disabled(appURL == nil)
            }
            Text("3. Return to SkyVoice").bold()
            Text("Reopen if macOS asks. Checking access won’t start monitoring. Press Start only when ready.")
            Button("Check access") { state.perform(.checkAccess) }.disabled(state.mock || state.busy)
            DisclosureGroup("Privacy and service terms") {
                Text("Images, recognized text and speech stay in memory. No microphone or system audio stream is requested. Preferences, paths and downloaded voices stay on this Mac. The worker is not network-sandboxed. Review the service terms before using automated OCR. Run one watcher at a time. Pause clears pending speech but cannot recall audio already heard.")
                    .padding(.top,6)
            }
        }.fixedSize(horizontal:false,vertical:true)
            .onDisappear { state.dismissDragPanel() }
    }
}

extension Desktop {
    func showScreenSettings() {
        guard !state.mock else { return }
        guard NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!) else {
            state.report("Open System Settings manually, then choose Privacy & Security.",error:true)
            return
        }
        guard let url=AppDragSource.payload(Bundle.main.bundleURL) else {
            state.report("Reopen SkyVoice from its app folder to drag it.",error:true)
            return
        }
        if let dragPanel { dragPanel.orderFrontRegardless(); return }
        let view=SkyVoiceTile(url:url as URL).padding(12).frame(width:334)
        let panel=NSPanel(contentViewController:NSHostingController(rootView:view))
        panel.title="SkyVoice · Screen access"
        panel.styleMask=[.titled,.closable,.nonactivatingPanel]
        panel.level = .floating
        panel.isMovableByWindowBackground=false
        panel.hidesOnDeactivate=false
        panel.isReleasedWhenClosed=false
        if let screen=preferences?.screen ?? NSScreen.main {
            let area=screen.visibleFrame
            panel.setFrameTopLeftPoint(NSPoint(x:area.minX+16,y:area.maxY-24))
        }
        dragPanel=panel
        panel.orderFrontRegardless()
    }
    func checkAccess(_ allowed:Bool) {
        guard !state.mock,!state.busy else { return }
        dragPanel?.orderOut(nil)
        state.access=allowed
        if allowed && state.phase == .permission {
            state.display(.stopped,"Monitoring is off. Press Start when ready.")
            watcher?.changed(.stopped)
        }
        state.report(allowed ? "Screen access confirmed. Monitoring is off." :
            "Access isn’t available yet. Check the SkyVoice switch and reopen the app if needed.",error:!allowed)
    }
}
