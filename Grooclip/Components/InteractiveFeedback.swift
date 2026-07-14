import AppKit
import SwiftUI

struct GrooclipHoverButtonStyle: ButtonStyle {
    let horizontalPadding: CGFloat
    let verticalPadding: CGFloat

    init(horizontalPadding: CGFloat = 7, verticalPadding: CGFloat = 5) {
        self.horizontalPadding = horizontalPadding
        self.verticalPadding = verticalPadding
    }

    func makeBody(configuration: Configuration) -> some View {
        GrooclipHoverButton(
            configuration: configuration,
            horizontalPadding: horizontalPadding,
            verticalPadding: verticalPadding
        )
    }
}

private struct GrooclipHoverButton: View {
    let configuration: ButtonStyleConfiguration
    let horizontalPadding: CGFloat
    let verticalPadding: CGFloat

    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovering = false

    var body: some View {
        configuration.label
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .foregroundStyle(foregroundColor)
            .background(feedbackColor.opacity(backgroundOpacity), in: RoundedRectangle(cornerRadius: 6))
            .contentShape(RoundedRectangle(cornerRadius: 6))
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.12), value: isHovering)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
            .onHover { isHovering = $0 }
            .pointingHandCursor()
    }

    private var feedbackColor: Color {
        configuration.role == .destructive ? .red : .grooclipAccent
    }

    private var foregroundColor: Color {
        guard isEnabled else { return .secondary }
        if configuration.role == .destructive || isHovering || configuration.isPressed {
            return feedbackColor
        }
        return .primary
    }

    private var backgroundOpacity: Double {
        guard isEnabled else { return 0 }
        if configuration.isPressed { return 0.22 }
        return isHovering ? 0.13 : 0
    }
}

private struct PointingHandCursorModifier: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled
    @State private var isPointerInside = false
    @State private var isCursorActive = false

    func body(content: Content) -> some View {
        content
            .onHover { isInside in
                isPointerInside = isInside
                updateCursor()
            }
            .onChange(of: isEnabled) { _ in
                updateCursor()
            }
            .onDisappear(perform: deactivateCursor)
    }

    private func updateCursor() {
        let shouldBeActive = isPointerInside && isEnabled
        guard shouldBeActive != isCursorActive else { return }

        if shouldBeActive {
            NSCursor.pointingHand.push()
        } else {
            NSCursor.pop()
        }
        isCursorActive = shouldBeActive
    }

    private func deactivateCursor() {
        guard isCursorActive else { return }
        NSCursor.pop()
        isCursorActive = false
    }
}

extension View {
    func pointingHandCursor() -> some View {
        modifier(PointingHandCursorModifier())
    }
}
