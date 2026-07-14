import KeyboardShortcuts
import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: SettingsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            GroupBox {
                VStack(alignment: .leading, spacing: 12) {
                KeyboardShortcuts.Recorder(
                    "Scorciatoia per aprire Grooclip",
                    name: .togglePanel
                )

                HStack {
                    Text("Le combinazioni riservate o già usate dal sistema vengono segnalate durante la registrazione.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Ripristina") {
                        KeyboardShortcuts.reset(.togglePanel)
                    }
                    .buttonStyle(GrooclipHoverButtonStyle())
                }
                }
                .padding(4)
            } label: {
                Label("Scorciatoia", systemImage: "keyboard")
            }

            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                Toggle(
                    "Avvia Grooclip al login",
                    isOn: Binding(
                        get: { store.isLoginEnabled },
                        set: { store.setLoginEnabled($0) }
                    )
                )
                Text("Grooclip deve essere in esecuzione perché la scorciatoia globale funzioni.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .padding(4)
            } label: {
                Label("Avvio", systemImage: "power")
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(width: 480, height: 285)
        .onAppear(perform: store.refresh)
        .alert("Impostazione non aggiornata", isPresented: errorIsPresented) {
            Button("OK", role: .cancel) {
                store.errorMessage = nil
            }
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )
    }
}
