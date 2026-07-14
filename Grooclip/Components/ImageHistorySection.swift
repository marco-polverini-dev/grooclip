import AppKit
import SwiftUI

struct ImageHistorySection: View {
    let clips: [ImageClip]
    let thumbnails: [UUID: NSImage]
    let selectedID: UUID?
    let copiedID: UUID?
    let onSelect: (UUID) -> Void
    let onCopy: (UUID) -> Void
    let onDelete: (UUID) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Immagini")
                    .font(.headline)
                Spacer()
                Text("\(clips.count)/\(HistoryStore.maximumImageCount)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if clips.isEmpty {
                Label("Nessuna immagine", systemImage: "photo")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 8))
            } else {
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 8) {
                        ForEach(clips) { clip in
                            ImageClipboardCard(
                                clip: clip,
                                thumbnail: thumbnails[clip.id],
                                isSelected: selectedID == clip.id,
                                wasCopied: copiedID == clip.id,
                                onCopy: { onCopy(clip.id) },
                                onDelete: { onDelete(clip.id) }
                            )
                            .contentShape(Rectangle())
                            .simultaneousGesture(TapGesture().onEnded { onSelect(clip.id) })
                        }
                    }
                }
                .scrollIndicators(.visible)
            }
        }
    }
}
