import AppKit
import Foundation

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var storage: SessionStorage?
    private var historyStore: HistoryStore?
    private var clipboardMonitor: ClipboardMonitor?
    private var statusItemController: StatusItemController?
    private var settingsWindowController: SettingsWindowController?
    private var hotkeyController: HotkeyController?
    private var terminationInProgress = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        let storage = SessionStorage()
        let pasteboard = SystemPasteboardClient()
        let historyStore = HistoryStore(storage: storage, pasteboard: pasteboard)
        let clipboardMonitor = ClipboardMonitor(client: pasteboard)
        let settingsStore = SettingsStore()
        let settingsWindowController = SettingsWindowController(store: settingsStore)
        let statusItemController = StatusItemController(
            store: historyStore,
            onOpenSettings: { [weak settingsWindowController] in
                settingsWindowController?.present()
            },
            onQuit: {
                NSApp.terminate(nil)
            }
        )
        let hotkeyController = HotkeyController()

        clipboardMonitor.onContent = { [weak historyStore] content in
            historyStore?.enqueue(content)
        }
        historyStore.onInternalPasteboardWrite = { [weak clipboardMonitor] changeCount in
            clipboardMonitor?.recordInternalWrite(changeCount: changeCount)
        }
        historyStore.onPauseChanged = { [weak clipboardMonitor] paused in
            clipboardMonitor?.setPaused(paused)
        }
        hotkeyController.onToggle = { [weak statusItemController] in
            statusItemController?.togglePopover()
        }

        self.storage = storage
        self.historyStore = historyStore
        self.clipboardMonitor = clipboardMonitor
        self.statusItemController = statusItemController
        self.settingsWindowController = settingsWindowController
        self.hotkeyController = hotkeyController

        Task {
            do {
                try await storage.startFreshSession()
                clipboardMonitor.start()
            } catch {
                historyStore.errorMessage = String(localized: "Impossibile inizializzare la sessione privata.")
            }
        }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard !terminationInProgress else { return .terminateLater }
        guard let storage else { return .terminateNow }

        terminationInProgress = true
        clipboardMonitor?.stop()
        Task {
            try? await storage.cleanUp()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
