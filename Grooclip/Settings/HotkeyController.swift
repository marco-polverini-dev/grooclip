import AppKit
import Carbon.HIToolbox
import Foundation
import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static let togglePanel = Self(
        "togglePanel",
        default: KeyboardShortcuts.Shortcut(.v, modifiers: [.option])
    )
}

private let grooclipHotKeySignature: OSType = 0x4752434C // "GRCL"
private let grooclipHotKeyIdentifier: UInt32 = 1
private let grooclipHotKeyTriggered = Notification.Name("GrooclipHotKeyTriggered")
private let keyboardShortcutDidChange = Notification.Name("KeyboardShortcuts_shortcutByNameDidChange")

private func handleGrooclipHotKey(
    nextHandler: EventHandlerCallRef?,
    event: EventRef?,
    userData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let event else { return OSStatus(eventNotHandledErr) }

    var identifier = EventHotKeyID()
    let status = GetEventParameter(
        event,
        UInt32(kEventParamDirectObject),
        UInt32(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &identifier
    )

    guard
        status == noErr,
        identifier.signature == grooclipHotKeySignature,
        identifier.id == grooclipHotKeyIdentifier
    else {
        return OSStatus(eventNotHandledErr)
    }

    DispatchQueue.main.async {
        NotificationCenter.default.post(name: grooclipHotKeyTriggered, object: nil)
    }

    return noErr
}

@MainActor
final class HotkeyController {
    var onToggle: (() -> Void)?

    private let notificationCenter: NotificationCenter
    private var observers: [NSObjectProtocol] = []
    private var eventHandler: EventHandlerRef?
    private var hotKey: EventHotKeyRef?

    init(notificationCenter: NotificationCenter = .default) {
        self.notificationCenter = notificationCenter

        installEventHandler()
        observeShortcutLifecycle()
        refreshRegistration()
    }

    private func installEventHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyReleased)
        )

        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            handleGrooclipHotKey,
            1,
            &eventType,
            nil,
            &eventHandler
        )

        if status != noErr {
            NSLog("Grooclip could not install its hotkey event handler: %d", status)
        }
    }

    private func observeShortcutLifecycle() {
        observers = [
            notificationCenter.addObserver(
                forName: grooclipHotKeyTriggered,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.onToggle?()
                }
            },
            notificationCenter.addObserver(
                forName: keyboardShortcutDidChange,
                object: nil,
                queue: .main
            ) { [weak self] notification in
                guard notification.userInfo?["name"] as? KeyboardShortcuts.Name == .togglePanel else {
                    return
                }

                Task { @MainActor [weak self] in
                    self?.refreshRegistration()
                }
            },
            notificationCenter.addObserver(
                forName: NSApplication.didBecomeActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.refreshRegistration()
                }
            }
        ]
    }

    private func refreshRegistration() {
        if let hotKey {
            UnregisterEventHotKey(hotKey)
            self.hotKey = nil
        }

        // KeyboardShortcuts owns the recorder and persistence. Grooclip owns the
        // Carbon registration so it cannot be silently dropped by menu tracking.
        KeyboardShortcuts.disable(.togglePanel)

        guard
            eventHandler != nil,
            let shortcut = KeyboardShortcuts.getShortcut(for: .togglePanel)
        else {
            return
        }

        var registeredHotKey: EventHotKeyRef?
        let status = RegisterEventHotKey(
            UInt32(shortcut.carbonKeyCode),
            UInt32(shortcut.carbonModifiers),
            EventHotKeyID(signature: grooclipHotKeySignature, id: grooclipHotKeyIdentifier),
            GetApplicationEventTarget(),
            0,
            &registeredHotKey
        )

        guard status == noErr, let registeredHotKey else {
            NSLog("Grooclip could not register its global hotkey: %d", status)
            return
        }

        hotKey = registeredHotKey
    }
}
