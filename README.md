# Grooclip

Grooclip è un clipboard manager nativo per macOS che conserva gli ultimi testi e le ultime immagini copiate durante la sessione corrente. Vive nella barra dei menu, si apre con una scorciatoia globale e non invia alcun contenuto fuori dal Mac.

## Funzionalità

- app nella barra dei menu, senza icona permanente nel Dock;
- cronologie separate per gli ultimi 10 testi e le ultime 5 immagini;
- deduplicazione automatica e promozione degli elementi copiati nuovamente;
- copia, eliminazione singola e cancellazione completa della cronologia;
- pausa e ripresa del monitoraggio;
- scorciatoia globale personalizzabile, inizialmente `⌥V`;
- avvio al login opzionale;
- supporto alle modalità chiara e scura;
- navigazione da tastiera e feedback al passaggio del puntatore;
- menu contestuale sull'icona della barra dei menu;
- storage temporaneo cifrato e cancellato alla chiusura.

## Come funziona

1. `ClipboardMonitor` controlla il `changeCount` di `NSPasteboard.general` ogni 275 ms.
2. `SystemPasteboardClient` legge prima un'eventuale immagine e, in alternativa, il testo.
3. `HistoryStore` normalizza la cronologia, rimuove i duplicati e applica i limiti di conservazione.
4. Testi, metadati e immagini vengono salvati nella cache sandboxata tramite `SessionStorage`.
5. Ogni file viene cifrato separatamente con AES-GCM usando una chiave casuale disponibile solo in memoria.
6. `StatusItemController` presenta il popover SwiftUI e gestisce clic sinistro, clic destro e scorciatoia globale.

Le scritture effettuate da Grooclip sul pasteboard vengono riconosciute dal monitor e ignorate, evitando che un elemento copiato dall'app venga acquisito una seconda volta.

## Privacy

Grooclip non richiede account e non contiene backend, analytics o funzionalità di rete.

- Il contenuto della clipboard rimane sul dispositivo.
- La chiave di sessione non viene salvata su disco, nel Keychain o in `UserDefaults`.
- I file residui di una chiusura anomala sono indecifrabili e vengono eliminati all'avvio successivo.
- Contenuti, chiavi e token non vengono scritti nei log.
- In `UserDefaults` viene conservata solamente la scorciatoia configurata dall'utente.

## Requisiti

- macOS 13 o successivo;
- Xcode 26 o successivo per sviluppare con la configurazione corrente;
- Swift 6.

## Avvio in sviluppo

```bash
git clone https://github.com/marco-polverini-dev/grooclip.git
cd grooclip
open Grooclip.xcodeproj
```

In Xcode selezionare lo schema `Grooclip`, la destinazione `My Mac` e usare **Run**. La dipendenza SwiftPM viene risolta automaticamente.

In alternativa, da terminale:

```bash
xcodebuild \
  -project Grooclip.xcodeproj \
  -scheme Grooclip \
  -configuration Debug \
  -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## Test

```bash
xcodebuild \
  -project Grooclip.xcodeproj \
  -scheme Grooclip \
  -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO \
  test
```

I test coprono cifratura, storage di sessione, limiti della cronologia, deduplicazione, eliminazione dei file e comportamento del monitor clipboard.

## Build installabile localmente

Per generare una build Release firmata ad-hoc:

```bash
xcodebuild \
  -project Grooclip.xcodeproj \
  -scheme Grooclip \
  -configuration Release \
  -destination 'platform=macOS' \
  -derivedDataPath DerivedData \
  CODE_SIGN_IDENTITY=- \
  clean build

ditto \
  "DerivedData/Build/Products/Release/Grooclip.app" \
  "/Applications/Grooclip.app"
```

La firma ad-hoc è adatta all'uso locale. Per distribuire Grooclip pubblicamente sono necessari un certificato Developer ID, Hardened Runtime e notarizzazione Apple, oppure una build Mac App Store.

## Struttura del progetto

| Percorso | Responsabilità |
| --- | --- |
| `Grooclip/App` | ciclo di vita dell'app e composizione delle dipendenze |
| `Grooclip/Clipboard` | lettura e monitoraggio di `NSPasteboard` |
| `Grooclip/History` | modelli e regole della cronologia |
| `Grooclip/Storage` | cifratura, persistenza temporanea e thumbnail |
| `Grooclip/MenuBar` | status item, popover e menu contestuale |
| `Grooclip/Components` | componenti SwiftUI e feedback interattivo |
| `Grooclip/Settings` | scorciatoia globale e avvio al login |
| `Grooclip/Resources` | localizzazione, icona sorgente e licenze |
| `GrooclipTests` | test unitari e di integrazione |

## Personalizzazione

I punti principali che possono essere modificati sono:

- **Limiti della cronologia:** `maximumTextCount` e `maximumImageCount` in `Grooclip/History/HistoryStore.swift`.
- **Frequenza del monitor:** intervallo del timer in `Grooclip/Clipboard/ClipboardMonitor.swift`.
- **Scorciatoia predefinita:** `KeyboardShortcuts.Name.togglePanel` in `Grooclip/Settings/HotkeyController.swift`.
- **Dimensioni del popover:** `StatusItemController` e `GrooclipPopoverView` in `Grooclip/MenuBar`.
- **Colori:** asset `AccentColor` e stile condiviso `Grooclip/Components/InteractiveFeedback.swift`.
- **Icona:** file sorgente `Grooclip/Resources/GrooclipIcon.svg` e varianti in `AppIcon.appiconset`.
- **Politica di persistenza:** `Grooclip/Storage/SessionStorage.swift` e `SessionCipher.swift`.
- **Testi dell'interfaccia:** `Grooclip/Resources/Localizable.xcstrings`.
- **Identità e versione:** build settings del target in `Grooclip.xcodeproj`.

Quando si aumenta la quantità di elementi conservati o si cambia il formato delle immagini, è consigliabile verificare consumo di memoria, spazio su disco e tempi di apertura del popover.

## Dipendenze

Grooclip usa [`KeyboardShortcuts`](https://github.com/sindresorhus/KeyboardShortcuts) 2.4.0 per registrare e configurare la scorciatoia globale. La versione è bloccata in `Package.resolved`; la licenza MIT è inclusa nel bundle tramite `Grooclip/Resources/ThirdPartyNotices.txt`.

## Contribuire

Prima di proporre una modifica:

1. mantenere la logica di business fuori dalle view;
2. non registrare nei log contenuti della clipboard;
3. non introdurre accessi di rete senza rendere esplicito l'impatto sulla privacy;
4. aggiungere o aggiornare i test per le regole modificate;
5. eseguire build e test dello schema condiviso.

Per i commit viene usato il formato Conventional Commits, ad esempio:

```text
feat(history): add pinned clips
fix(menu-bar): handle secondary click
docs(app): document local installation
```
