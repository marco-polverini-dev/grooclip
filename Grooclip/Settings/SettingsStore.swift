import Combine
import Foundation

@MainActor
final class SettingsStore: ObservableObject {
    @Published private(set) var isLoginEnabled: Bool
    @Published var errorMessage: String?

    private let loginItemService: LoginItemServicing

    init(loginItemService: LoginItemServicing = LoginItemService()) {
        self.loginItemService = loginItemService
        isLoginEnabled = loginItemService.isEnabled
    }

    func refresh() {
        isLoginEnabled = loginItemService.isEnabled
    }

    func setLoginEnabled(_ enabled: Bool) {
        do {
            try loginItemService.setEnabled(enabled)
            isLoginEnabled = loginItemService.isEnabled
            if enabled && !isLoginEnabled {
                errorMessage = String(localized: "Consenti l’avvio di Grooclip nelle Impostazioni di Sistema.")
            }
        } catch {
            isLoginEnabled = loginItemService.isEnabled
            errorMessage = String(localized: "Non è stato possibile modificare l’avvio al login.")
        }
    }
}
