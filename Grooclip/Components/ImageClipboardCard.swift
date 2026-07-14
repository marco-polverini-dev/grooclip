import AppKit
import SwiftUI

struct ImageClipboardCard: View {
    let clip: ImageClip
    let thumbnail: NSImage?
    let isSelected: Bool
    let wasCopied: Bool
    let onCopy: () -> Void
    let onDelete: () -> Void

    @State private var isHovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            ZStack(alignment: .bottomTrailing) {
                Button(action: onCopy) {
                    thumbnailContent
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "Copia immagine"))

                if isHovering || isSelected {
                    imageActions
                        .padding(5)
                        .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .bottomTrailing)))
                }
            }
            .frame(width: 112, height: 78)

            Text("\(clip.pixelWidth)×\(clip.pixelHeight)")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)

            HStack(spacing: 4) {
                Text(PresentationFormatters.byteCount(clip.byteCount))
                Text("·")
                Text(PresentationFormatters.relativeDate(clip.createdAt))
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .padding(7)
        .frame(width: 128, height: 146, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(isSelected ? Color.grooclipAccent.opacity(0.18) : Color.primary.opacity(isHovering ? 0.07 : 0.035))
        )
        .overlay {
            if isSelected {
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.grooclipAccent, lineWidth: 1.5)
            }
        }
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovering)
        .pointingHandCursor()
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "Immagine \(clip.pixelWidth) per \(clip.pixelHeight) pixel"))
    }

    private var thumbnailContent: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7)
                .fill(Color.primary.opacity(0.06))

            if let thumbnail {
                Image(nsImage: thumbnail)
                    .resizable()
                    .scaledToFit()
                    .padding(4)
            } else {
                Image(systemName: "photo")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }

            if wasCopied {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.white, .green)
                    .shadow(radius: 2)
            }
        }
        .frame(width: 112, height: 78)
        .contentShape(Rectangle())
    }

    private var imageActions: some View {
        HStack(spacing: 2) {
            Button(action: onCopy) {
                Label("Copia", systemImage: "doc.on.doc")
                    .labelStyle(.iconOnly)
            }
            .buttonStyle(GrooclipHoverButtonStyle(horizontalPadding: 5, verticalPadding: 3))
            .help(String(localized: "Copia"))

            Button(role: .destructive, action: onDelete) {
                Label("Elimina", systemImage: "trash")
                    .labelStyle(.iconOnly)
            }
            .buttonStyle(GrooclipHoverButtonStyle(horizontalPadding: 5, verticalPadding: 3))
            .help(String(localized: "Elimina"))
            .accessibilityLabel(String(localized: "Elimina immagine"))
        }
        .padding(3)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 7))
        .overlay {
            RoundedRectangle(cornerRadius: 7)
                .stroke(Color.primary.opacity(0.12), lineWidth: 0.5)
        }
    }
}
