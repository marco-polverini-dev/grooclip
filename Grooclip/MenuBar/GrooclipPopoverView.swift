import Combine
import SwiftUI

private enum HistorySelection: Hashable {
    case text(UUID)
    case image(UUID)
}

private enum DeletionRequest {
    case text(UUID)
    case image(UUID)
    case all
}

private enum PopoverAlert {
    case deletion(DeletionRequest)
    case error(String)
}

struct GrooclipPopoverView: View {
    @ObservedObject var store: HistoryStore
    let onClose: () -> Void
    let onOpenSettings: () -> Void
    let onQuit: () -> Void

    @State private var selection: HistorySelection?
    @State private var presentedAlert: PopoverAlert?

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()

            Group {
                if store.texts.isEmpty && store.images.isEmpty {
                    EmptyHistoryView()
                        .padding(.horizontal, 16)
                } else {
                    historySections
                }
            }
            .frame(maxHeight: .infinity)

            Divider()
            footer
        }
        .frame(width: 380, height: 560)
        .background(.ultraThinMaterial)
        .tint(.grooclipAccent)
        .overlay(alignment: .topLeading) {
            KeyboardCaptureView(onKey: handleKey)
                .frame(width: 1, height: 1)
                .opacity(0.001)
        }
        .onAppear(perform: selectFirstItemIfNeeded)
        .onReceive(store.$errorMessage.compactMap { $0 }) { message in
            presentedAlert = .error(message)
            store.errorMessage = nil
        }
        .alert(alertTitle, isPresented: alertIsPresented) {
            alertActions
        } message: {
            Text(alertMessage)
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Grooclip")
                    .font(.title3.weight(.semibold))
                if store.isPaused {
                    Label("Monitoraggio in pausa", systemImage: "pause.circle.fill")
                        .font(.caption)
                        .foregroundStyle(Color.grooclipAccent)
                }
            }

            Spacer()

            Button(action: store.togglePause) {
                Image(systemName: store.isPaused ? "play.fill" : "pause.fill")
            }
            .buttonStyle(GrooclipHoverButtonStyle())
            .help(store.isPaused ? String(localized: "Riprendi monitoraggio") : String(localized: "Metti in pausa"))
            .accessibilityLabel(store.isPaused ? String(localized: "Riprendi monitoraggio") : String(localized: "Metti in pausa"))

            Button {
                presentedAlert = .deletion(.all)
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(GrooclipHoverButtonStyle())
            .disabled(store.texts.isEmpty && store.images.isEmpty)
            .help(String(localized: "Cancella tutto"))
            .accessibilityLabel(String(localized: "Cancella tutta la cronologia"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var historySections: some View {
        VStack(spacing: 12) {
            TextHistorySection(
                clips: store.texts,
                selectedID: selectedTextID,
                copiedID: store.copiedItemID,
                onSelect: { selection = .text($0) },
                onCopy: copyText,
                onDelete: { presentedAlert = .deletion(.text($0)) }
            )
            .frame(maxHeight: 260)

            Divider()

            ImageHistorySection(
                clips: store.images,
                thumbnails: store.thumbnails,
                selectedID: selectedImageID,
                copiedID: store.copiedItemID,
                onSelect: { selection = .image($0) },
                onCopy: copyImage,
                onDelete: { presentedAlert = .deletion(.image($0)) }
            )
            .frame(height: store.images.isEmpty ? 92 : 182)
        }
        .padding(14)
    }

    private var footer: some View {
        VStack(spacing: 7) {
            HStack {
                Button("Impostazioni", systemImage: "gearshape", action: onOpenSettings)
                    .buttonStyle(GrooclipHoverButtonStyle())
                Spacer()
                Button("Esci", systemImage: "power", action: onQuit)
                    .buttonStyle(GrooclipHoverButtonStyle())
            }
            Text("Cronologia privata · cancellata alla chiusura")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var selectedTextID: UUID? {
        guard case let .text(id) = selection else { return nil }
        return id
    }

    private var selectedImageID: UUID? {
        guard case let .image(id) = selection else { return nil }
        return id
    }

    private var alertIsPresented: Binding<Bool> {
        Binding(
            get: { presentedAlert != nil },
            set: { if !$0 { presentedAlert = nil } }
        )
    }

    private var alertTitle: String {
        switch presentedAlert {
        case .deletion(.text): return String(localized: "Eliminare questo testo?")
        case .deletion(.image): return String(localized: "Eliminare questa immagine?")
        case .deletion(.all): return String(localized: "Cancellare tutta la cronologia?")
        case .error: return String(localized: "Operazione non riuscita")
        case nil: return ""
        }
    }

    private var alertMessage: String {
        switch presentedAlert {
        case .deletion(.all):
            return String(
                format: String(localized: "Verranno eliminati %d testi e %d immagini."),
                store.texts.count,
                store.images.count
            )
        case .deletion:
            return String(localized: "Questa azione non può essere annullata.")
        case let .error(message):
            return message
        case nil:
            return ""
        }
    }

    @ViewBuilder
    private var alertActions: some View {
        switch presentedAlert {
        case .deletion:
            Button("Annulla", role: .cancel) {
                presentedAlert = nil
            }
            Button("Elimina", role: .destructive) {
                confirmDeletion()
            }
        case .error:
            Button("OK", role: .cancel) {
                presentedAlert = nil
            }
        case nil:
            EmptyView()
        }
    }

    private func copyText(_ id: UUID) {
        selection = .text(id)
        guard store.copyText(id: id) else { return }
        closeAfterFeedback()
    }

    private func copyImage(_ id: UUID) {
        selection = .image(id)
        Task {
            guard await store.copyImage(id: id) else { return }
            closeAfterFeedback()
        }
    }

    private func closeAfterFeedback() {
        Task {
            try? await Task.sleep(for: .milliseconds(180))
            onClose()
        }
    }

    private func confirmDeletion() {
        guard case let .deletion(request) = presentedAlert else { return }
        presentedAlert = nil
        Task {
            switch request {
            case let .text(id):
                await store.deleteText(id: id)
            case let .image(id):
                await store.deleteImage(id: id)
            case .all:
                await store.clearAll()
            }
            selection = nil
            selectFirstItemIfNeeded()
        }
    }

    private func handleKey(_ key: CapturedKey) {
        switch key {
        case .up: moveSelection(by: -1)
        case .down: moveSelection(by: 1)
        case .left: moveImageSelection(by: -1)
        case .right: moveImageSelection(by: 1)
        case .enter: copySelection()
        case .escape: onClose()
        case .delete: requestDeletionForSelection()
        }
    }

    private func selectFirstItemIfNeeded() {
        guard selection == nil else { return }
        selection = allSelections.first
    }

    private var allSelections: [HistorySelection] {
        store.texts.map { .text($0.id) } + store.images.map { .image($0.id) }
    }

    private func moveSelection(by offset: Int) {
        let values = allSelections
        guard !values.isEmpty else { return }
        guard let selection, let index = values.firstIndex(of: selection) else {
            self.selection = values.first
            return
        }
        self.selection = values[min(max(0, index + offset), values.count - 1)]
    }

    private func moveImageSelection(by offset: Int) {
        let values = store.images.map { HistorySelection.image($0.id) }
        guard !values.isEmpty else { return }
        guard let selection, let index = values.firstIndex(of: selection) else {
            self.selection = values.first
            return
        }
        self.selection = values[min(max(0, index + offset), values.count - 1)]
    }

    private func copySelection() {
        switch selection {
        case let .text(id): copyText(id)
        case let .image(id): copyImage(id)
        case nil: break
        }
    }

    private func requestDeletionForSelection() {
        switch selection {
        case let .text(id): presentedAlert = .deletion(.text(id))
        case let .image(id): presentedAlert = .deletion(.image(id))
        case nil: break
        }
    }
}
