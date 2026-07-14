import Foundation
import Testing
@testable import Grooclip

@Suite("ClipboardMonitor")
@MainActor
struct ClipboardMonitorTests {
    @Test("Reads only when changeCount changes")
    func readsChanges() {
        let pasteboard = FakePasteboardClient()
        let monitor = ClipboardMonitor(client: pasteboard)
        var captured: [PasteboardContent] = []
        monitor.onContent = { captured.append($0) }

        monitor.pollNow()
        pasteboard.simulate(.text(value: "uno", contentType: "public.utf8-plain-text"))
        monitor.pollNow()
        monitor.pollNow()

        #expect(captured == [.text(value: "uno", contentType: "public.utf8-plain-text")])
    }

    @Test("An internal write is not acquired again")
    func suppressesInternalWrites() {
        let pasteboard = FakePasteboardClient()
        let monitor = ClipboardMonitor(client: pasteboard)
        var captured: [PasteboardContent] = []
        monitor.onContent = { captured.append($0) }

        let count = pasteboard.writeText("interno")
        monitor.recordInternalWrite(changeCount: count)
        monitor.pollNow()

        #expect(captured.isEmpty)
    }

    @Test("Pause ignores changes and resume starts from the current count")
    func pauseAndResume() {
        let pasteboard = FakePasteboardClient()
        let monitor = ClipboardMonitor(client: pasteboard)
        defer { monitor.stop() }
        var captured: [PasteboardContent] = []
        monitor.onContent = { captured.append($0) }

        monitor.setPaused(true)
        pasteboard.simulate(.text(value: "durante pausa", contentType: "public.utf8-plain-text"))
        monitor.pollNow()
        monitor.setPaused(false)
        monitor.pollNow()
        pasteboard.simulate(.text(value: "dopo", contentType: "public.utf8-plain-text"))
        monitor.pollNow()

        #expect(captured == [.text(value: "dopo", contentType: "public.utf8-plain-text")])
    }
}
