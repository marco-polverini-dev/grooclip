import SwiftUI

struct EmptyHistoryView: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "clipboard")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(Color.grooclipAccent)
                .accessibilityHidden(true)
            Text("Nessun elemento copiato")
                .font(.headline)
            Text("Testi e immagini compariranno qui.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 280)
    }
}
