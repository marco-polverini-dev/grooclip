import AppKit
import Foundation

@MainActor
final class ClipboardMonitor: NSObject {
    private let client: PasteboardClient
    private let pollingInterval: TimeInterval
    private var timer: Timer?
    private(set) var lastChangeCount: Int
    private var suppressedChangeCount: Int?

    var onContent: ((PasteboardContent) -> Void)?
    private(set) var isPaused = false

    init(client: PasteboardClient, pollingInterval: TimeInterval = 0.275) {
        self.client = client
        self.pollingInterval = pollingInterval
        lastChangeCount = client.changeCount
    }

    func start() {
        guard timer == nil, !isPaused else { return }
        lastChangeCount = client.changeCount
        let timer = Timer(
            timeInterval: pollingInterval,
            target: self,
            selector: #selector(timerDidFire),
            userInfo: nil,
            repeats: true
        )
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func setPaused(_ paused: Bool) {
        guard paused != isPaused else { return }
        isPaused = paused
        if paused {
            stop()
        } else {
            lastChangeCount = client.changeCount
            suppressedChangeCount = nil
            start()
        }
    }

    func recordInternalWrite(changeCount: Int) {
        suppressedChangeCount = changeCount
        lastChangeCount = changeCount
    }

    func pollNow() {
        guard !isPaused else { return }
        let currentChangeCount = client.changeCount
        guard currentChangeCount != lastChangeCount else { return }
        lastChangeCount = currentChangeCount

        if currentChangeCount == suppressedChangeCount {
            suppressedChangeCount = nil
            return
        }
        suppressedChangeCount = nil

        guard let content = client.readContent() else { return }
        onContent?(content)
    }

    @objc private func timerDidFire() {
        pollNow()
    }
}
