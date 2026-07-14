import SwiftUI

struct TextHistorySection: View {
    let clips: [TextClip]
    let selectedID: UUID?
    let copiedID: UUID?
    let onSelect: (UUID) -> Void
    let onCopy: (UUID) -> Void
    let onDelete: (UUID) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Testi")
                    .font(.headline)
                Spacer()
                Text("\(clips.count)/\(HistoryStore.maximumTextCount)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if clips.isEmpty {
                Label("Nessun testo", systemImage: "text.alignleft")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 8))
            } else {
                ScrollView(.vertical) {
                    LazyVStack(spacing: 6) {
                        ForEach(clips) { clip in
                            TextClipboardRow(
                                clip: clip,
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
            }
        }
    }
}
