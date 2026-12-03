<p align="center">
  <img src=".github/assets/appicon.svg" width="96" alt="CopyDeck app icon" />
</p>

<h1 align="center">CopyDeck</h1>

<p align="center">
  <strong>La cronologia degli appunti, sempre a portata di mano.</strong><br />
  Clipboard manager open source per la menu bar di macOS — gruppi personalizzati e incolla rapido nell'app che stavi usando.
</p>

<p align="center">
  <a href="https://github.com/brokenicedev/copydeck"><img src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white" alt="macOS 14+" /></a>
  <a href="https://swift.org"><img src="https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white" alt="SwiftUI" /></a>
  <a href="https://developer.apple.com/xcode/"><img src="https://img.shields.io/badge/Xcode-15%2B-147EFB?logo=xcode&logoColor=white" alt="Xcode 15+" /></a>
  <a href="docs/ROADMAP.md"><img src="https://img.shields.io/badge/versione-0.3.0-blue" alt="Versione 0.3.0" /></a>
  <img src="https://img.shields.io/badge/PRs-welcome-brightgreen.svg" alt="PRs welcome" />
</p>

<p align="center">
  <a href="https://github.com/brokenicedev/copydeck/releases/latest"><strong>Releases</strong></a>
  ·
  <a href="https://github.com/brokenicedev/copydeck/issues"><strong>Issue e feedback</strong></a>
  ·
  <a href="https://brokenice.it"><strong>brokenice.it</strong></a>
</p>

---

## Scarica

<p align="center">
  <a href="https://github.com/brokenicedev/copydeck/releases/latest">
    <img src="https://img.shields.io/badge/Scarica-ultima%20release-2d2d35?style=for-the-badge&logo=apple&logoColor=white" alt="Scarica ultima release" />
  </a>
</p>

Serve **macOS 14+** (Apple silicon e Intel). Per compilare dal sorgente: **Xcode 15+**.

Al primo avvio concedi l'accesso in **Impostazioni di Sistema → Privacy e sicurezza → Accessibilità** (serve per simulare **⌘V** nell'app precedente).

Trovato un bug? [Apri un'issue](https://github.com/brokenicedev/copydeck/issues) — screenshot e versione di macOS aiutano molto.

---

## Cosa fa CopyDeck

Un'app nativa per la menu bar: tutto ciò che copi resta in locale, ordinabile e incollabile in un attimo.

| | |
|---|---|
| **Cronologia** | SQLite locale — nessun cloud, nessun tracking |
| **Gruppi** | Nome e colore, accesso rapido con **⌘1 … ⌘9** |
| **Incolla rapido** | Click o **Invio** — il contenuto va nell'app che stavi usando |
| **Pannello flottante** | **⌘⇧V** apre CopyDeck vicino al cursore |
| **Ricerca e preferiti** | Nella cronologia **Generale** |
| **Avvio al login** | Limite di cronologia e aggiornamenti via Sparkle |

Realizzato con **SwiftUI**. Open source. Da [**brokenice.it**](https://brokenice.it).

### Installazione

1. Scarica l'ultimo **`CopyDeck-x.y.z.dmg`** dalle [Releases](https://github.com/brokenicedev/copydeck/releases/latest)
2. Apri il DMG e trascina **CopyDeck** in **Applicazioni**
3. Avvia CopyDeck: l'icona compare nella menu bar

L'app è firmata e notarizzata da Apple. Gli **aggiornamenti** arrivano direttamente nell'app (via [Sparkle](https://sparkle-project.org)): controllo automatico in background, oppure **click destro sull'icona → Controlla aggiornamenti…**

**Da sorgente:**

```bash
git clone https://github.com/brokenicedev/copydeck.git
cd copydeck
./release.sh
```

`release.sh` compila in **Release** e installa l'app in `/Applications/CopyDeck.app`.

> **Aggiornamento da CAP o build precedenti** (`brokenice.it.cap`, `com.francesco.CAP`, `com.francesco.CopyAndPaste`) — cronologia e preferenze vengono migrate automaticamente al primo avvio. Va però riattivato il toggle in **Accessibilità** per la nuova app (ed eventualmente **Avvio al login** nelle impostazioni).

---

## Uso

| Azione | Comando |
|---|---|
| Apri la cronologia | **Click sinistro** sull'icona nella menu bar |
| Impostazioni / Esci | **Click destro** sull'icona (oppure **⌘Q**) |
| Pannello flottante vicino al cursore | **⌘⇧V** |
| Incolla un elemento | **Click** o **Invio** |
| Passa a un gruppo | **⌘1 … ⌘9** |
| Torna a **Generale** | **⌘⇧,** (⌘<) — configurabile |
| Sposta tra Generale e gruppi | Menu contestuale sull'elemento |

**Generale** contiene tutto ciò che non è in un gruppo; **Cerca** e **Svuota** sono disponibili solo qui.
Da **Impostazioni** puoi creare gruppi (nome e colore), impostare il limite della cronologia, l'avvio al login e la chiusura del pannello dopo l'incolla.

---

## Sviluppo

```bash
./dev.sh
```

Chiude eventuali istanze in esecuzione, compila in **Debug** e avvia **CopyDeck Debug** da `build/DerivedData/`.
In alternativa apri `CopyDeck.xcodeproj` in Xcode e premi **Run**.

> La build Debug si chiama **CopyDeck Debug** e ha una **barra gialla** sull'icona, così non la confondi con quella installata.

**Icona app:** sorgente di design nella suite Deck, `../icons/copydeck-icon.png` (e `.svg`). Per il README e GitHub usa `.github/assets/appicon.svg` (allineato all'icona della suite). Dopo aver aggiornato PNG/SVG, rigenera le dimensioni nel catalogo con:

```bash
swift Scripts/generate_app_icons.swift
```

Lo script compone l'icona su sfondo scuro a tutto campo (come LaraDeck nel Dock) e rigenera `AppIcon-Debug` con la barra gialla.

### Struttura del progetto

```text
copydeck/
├── CopyDeck.xcodeproj
├── CopyDeck/            # sorgenti Swift
│   ├── App/
│   ├── Models/
│   ├── Services/
│   ├── Controllers/
│   ├── Views/
│   ├── Utilities/
│   └── Assets.xcassets, Info.plist, CopyDeck.entitlements
├── Scripts/
│   ├── release-dmg.sh   # DMG firmato + notarizzato + appcast Sparkle
│   └── bump-version.sh  # versione / numero di build
├── docs/
├── appcast.xml          # feed aggiornamenti Sparkle
├── dev.sh               # build + run Debug
├── release.sh           # build Release + installazione locale in /Applications
└── build/, dist/        # output locale (gitignored)
```

| | |
|---|---|
| Bundle ID | `brokenice.it.copydeck` |
| Dati utente | `~/Library/Application Support/CopyDeck/` |
| Architettura | [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) |
| Rilasci e aggiornamenti | [docs/RELEASING.md](docs/RELEASING.md) |

## Roadmap

```
Ora          Open source, release DMG, feedback
     ↓
Prossimo     Hotkey configurabili, incolla come solo testo
     ↓
Dopo         Export/import `.cap`, sync iCloud opzionale
```

Dettagli in [docs/ROADMAP.md](docs/ROADMAP.md).

---

## Resta aggiornato

- **Star** al repository per le notifiche sulle release  
- **Watch** → Custom → Releases  
- Issue su [GitHub](https://github.com/brokenicedev/copydeck/issues)  
- Contatto: [hello@brokenice.it](mailto:hello@brokenice.it)

## Contribuire

1. Fork del repository  
2. Branch: `git checkout -b feature/nome-feature`  
3. Commit: `git commit -m "Aggiunge nome-feature"`  
4. Push: `git push origin feature/nome-feature`  
5. Apri una Pull Request  

---

<p align="center">
  <img src=".github/assets/appicon.svg" width="28" alt="" />
  <br />
  <sub>CopyDeck — fatto con cura per chi vive di copia e incolla su macOS</sub>
</p>