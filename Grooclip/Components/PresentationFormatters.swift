import Foundation
import SwiftUI

enum PresentationFormatters {
    static func relativeDate(_ date: Date, relativeTo now: Date = Date()) -> String {
        let seconds = max(0, Int(now.timeIntervalSince(date)))
        if seconds < 60 { return String(localized: "ora") }
        if seconds < 3_600 {
            return String(format: String(localized: "%d min"), seconds / 60)
        }
        if seconds < 86_400 {
            return String(format: String(localized: "%d h"), seconds / 3_600)
        }
        return String(format: String(localized: "%d g"), seconds / 86_400)
    }

    static func byteCount(_ count: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(count), countStyle: .file)
    }
}

extension Color {
    static let grooclipAccent = Color("AccentColor")
}
