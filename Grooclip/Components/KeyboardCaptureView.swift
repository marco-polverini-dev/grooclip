import AppKit
import SwiftUI

enum CapturedKey {
    case up
    case down
    case left
    case right
    case enter
    case escape
    case delete
}

struct KeyboardCaptureView: NSViewRepresentable {
    let onKey: (CapturedKey) -> Void

    func makeNSView(context: Context) -> KeyCaptureNSView {
        let view = KeyCaptureNSView()
        view.onKey = onKey
        return view
    }

    func updateNSView(_ nsView: KeyCaptureNSView, context: Context) {
        nsView.onKey = onKey
        if let window = nsView.window, window.firstResponder == nil {
            window.makeFirstResponder(nsView)
        }
    }
}

final class KeyCaptureNSView: NSView {
    var onKey: ((CapturedKey) -> Void)?

    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }

    override func keyDown(with event: NSEvent) {
        let key: CapturedKey?
        switch event.keyCode {
        case 126: key = .up
        case 125: key = .down
        case 123: key = .left
        case 124: key = .right
        case 36, 76: key = .enter
        case 53: key = .escape
        case 51, 117: key = .delete
        default: key = nil
        }

        if let key {
            onKey?(key)
        } else {
            super.keyDown(with: event)
        }
    }
}
