import AppKit
import SwiftUI

@MainActor
final class StatusItemController: NSObject {
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    private let contextMenu: NSMenu
    private let onOpenSettings: () -> Void
    private let onQuit: () -> Void

    init(
        store: HistoryStore,
        onOpenSettings: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        popover = NSPopover()
        contextMenu = NSMenu()
        self.onOpenSettings = onOpenSettings
        self.onQuit = onQuit
        super.init()

        if let button = statusItem.button {
            let configuration = NSImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
            let image = NSImage(
                systemSymbolName: "doc.on.doc.fill",
                accessibilityDescription: String(localized: "Grooclip")
            )?.withSymbolConfiguration(configuration)
            image?.isTemplate = true
            button.image = image
            button.toolTip = String(localized: "Apri Grooclip")
            button.target = self
            button.action = #selector(handleStatusItemClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        configureContextMenu()

        popover.behavior = .transient
        popover.animates = true
        popover.contentSize = NSSize(width: 380, height: 560)
        popover.contentViewController = NSHostingController(
            rootView: GrooclipPopoverView(
                store: store,
                onClose: { [weak self] in self?.closePopover() },
                onOpenSettings: { [weak self] in
                    self?.closePopover()
                    onOpenSettings()
                },
                onQuit: onQuit
            )
        )
    }

    @objc func togglePopover() {
        popover.isShown ? closePopover() : showPopover()
    }

    @objc private func handleStatusItemClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            togglePopover()
            return
        }

        let isContextClick = event.type == .rightMouseUp || event.modifierFlags.contains(.control)
        if isContextClick {
            closePopover()
            NSMenu.popUpContextMenu(contextMenu, with: event, for: sender)
        } else {
            togglePopover()
        }
    }

    private func configureContextMenu() {
        let settingsItem = contextMenu.addItem(
            withTitle: String(localized: "Impostazioni"),
            action: #selector(openSettingsFromContextMenu),
            keyEquivalent: ","
        )
        settingsItem.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: nil)
        settingsItem.target = self

        contextMenu.addItem(.separator())

        let quitItem = contextMenu.addItem(
            withTitle: String(localized: "Esci"),
            action: #selector(quitFromContextMenu),
            keyEquivalent: "q"
        )
        quitItem.image = NSImage(systemSymbolName: "power", accessibilityDescription: nil)
        quitItem.target = self
    }

    @objc private func openSettingsFromContextMenu() {
        closePopover()
        onOpenSettings()
    }

    @objc private func quitFromContextMenu() {
        closePopover()
        onQuit()
    }

    func showPopover() {
        guard let button = statusItem.button else { return }
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
    }

    func closePopover() {
        popover.performClose(nil)
    }
}
