import SwiftUI

struct TextClipboardRow: View {
    let clip: TextClip
    let isSelected: Bool
    let wasCopied: Bool
    let onCopy: () -> Void
    let onDelete: () -> Void

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 8) {
            Button(action: onCopy) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(clip.text)
                        .font(.system(size: 13))
                        .foregroundStyle(.primary)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text(PresentationFormatters.relativeDate(clip.createdAt))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .pointingHandCursor()
            .accessibilityLabel(String(localized: "Copia testo"))
            .accessibilityValue(clip.text)

            if wasCopied {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .accessibilityLabel(String(localized: "Copiato"))
            } else if isHovering || isSelected {
                Button(action: onCopy) {
                    Image(systemName: "doc.on.doc")
                }
                .buttonStyle(GrooclipHoverButtonStyle())
                .help(String(localized: "Copia"))

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                }
                .buttonStyle(GrooclipHoverButtonStyle())
                .help(String(localized: "Elimina"))
                .accessibilityLabel(String(localized: "Elimina testo"))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.grooclipAccent.opacity(0.18) : Color.primary.opacity(isHovering ? 0.07 : 0.035))
        )
        .overlay {
            if isSelected {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.grooclipAccent, lineWidth: 1.5)
            }
        }
        .onHover { isHovering = $0 }
    }
}
