import AppKit
import Foundation
import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static let togglePanel = Self(
        "togglePanel",
        default: KeyboardShortcuts.Shortcut(.v, modifiers: [.option])
    )
}

@MainActor
final class HotkeyController {
    var onToggle: (() -> Void)?

    init() {
        KeyboardShortcuts.onKeyUp(for: .togglePanel) { [weak self] in
            self?.onToggle?()
        }
    }
}
