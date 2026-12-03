# CAP — roadmap

Checklist prodotto derivata dal confronto con **ClipBook 2.5.1** (gap analysis) e dalle feature già in CAP.  
Obiettivo: clipboard manager completo e manutenibile, **senza** copiare UI/brand/licenza commerciale di terzi. Codice, asset, formati (es. `.cap`) e sync restano originali.

## Già fatto

### MVP 0.1.0
- App solo menu bar (`LSUIElement`)
- Monitor pasteboard (polling)
- Storico SQLite in `~/Library/Application Support/CAP/`
- Ricerca, star, incolla con riattivazione app + ⌘V (Accessibilità)
- Pannello unico: toolbar e ⌘⇧V
- Gruppi personalizzati (nome, colore, ⌘1–9)
- Preferenze: limite cronologia, shortcut “torna a Generale”, chiudi dopo incolla, avvio al login

### 0.3.0 — Fase 1 (UX e privacy)
- Elimina singolo, plain text copy/paste, app sorgente con icona
- Privacy: app ignorate, concealed/transient, euristica sensibili, maschera, screen-share
- Scorciatoie globali configurabili (default ⌘⇧V / ⌘⇧P) e ripristino; dimensioni pannello ripristinabili; riordino gruppi; RTF in lista

### 0.2.0 (+ main)
- Pannello ridimensionabile
- Gruppi preferiti (chip) accanto alla select
- Posizione apertura pannello (mouse / sotto icona)
- Pin per tenere il pannello aperto
- Toggle “Apri anche nei campi password” (`SecureInputProbe`) — in `main`, da shippare

### Vantaggio da mantenere
- **Gruppi colorati con scope dedicato** (⌘1–9 come “cartelle”) — modello diverso dai soli tag di ClipBook; i tag, se arrivano, si aggiungono *sopra* i gruppi, non li sostituiscono.

---

## Prossime fasi

### Fase 1 — UX e privacy (alta priorità) ✅

- [x] **Elimina elemento singolo** — ⌫/Delete; cestino in toolbar con selezione (conferma); menu contestuale
- [x] **Incolla / copia come solo testo** — menu contestuale; ⇧↩ incolla plain; copia plain
- [x] **Scorciatoia pannello personalizzabile** — default **⌘⇧V**; recorder in Preferenze; ripristino predefinite (+ pausa **⌘⇧P**, torna a Generale)
- [x] **UI app ignorate** — Preferenze; purge clip per app
- [x] **Provenienza copia** — icona app sorgente in lista (toggle Preferenze); `source_bundle_id` già in DB
- [x] **Rispetto tipi pasteboard** — skip concealed / transient
- [x] **Skip contenuti sensibili** — euristica + toggle Preferenze
- [x] **Maschera in lista** — maschera + mostra/maschera per elemento
- [x] **Pause / resume cattura** — toolbar + **⌘⇧P** globale
- [x] **Nascondi in screen sharing** — `sharingType = .none` su pannello e impostazioni
- [x] **Anteprima più ricca** — immagini/file (già); anteprima RTF in lista
- [x] **Deduplica intelligente** — fingerprint SHA → stesso id / un solo rigo in cronologia
- [x] **Riordino gruppi** — drag in Impostazioni

### Fase 2 — Shortcut e azioni

- [ ] **Preferenze → Cronologia** (comportamento lista e incolla)
  - [x] Riordina in cima dopo copia/incolla dall’app (“update history after action”) — opzione, default off
  - [x] Apri pannello con ultima selezione invece del primo (“remember selection”) — opzione, default off
  - [x] Preferiti sempre in cima alla lista (oltre ai gruppi scope) — opzione, default off
  - [ ] Mostra scorciatoie numeriche rapide (1–9) accanto alle righe
  - [ ] Separatori visivi tra elementi (toggle)
  - [ ] Anteprima link in lista (vedi anche Fase 4 `LPMetadataProvider`)
  - [ ] Riconosci hex colore **senza** `#` (cifre/lettere A–F) — parziale in lista; allineare a Preferenze
  - [ ] **Preferisci incolla come testo semplice** — default plain text per incolla da pannello
- [ ] **Preferenze → Azioni** (interazione lista)
  - [ ] Click singolo: Seleziona / Incolla / Copia
  - [ ] Doppio click: Seleziona / Incolla / Copia
  - [ ] Tasto numerico (quick paste): Seleziona / Incolla / Copia
  - [ ] Tasto tra incolla multipli in sequenza (es. ⇧↩)
- [ ] **Altri shortcut personalizzabili** — incolla plain, star, elimina, pause, ecc.
- [ ] **Azioni click / doppio-click** configurabili — Seleziona / Incolla / Copia *(dettaglio in Preferenze sopra)*
- [ ] **Command palette** (opzionale) — cerca azioni da tastiera

### Fase 3 — Retention e cestino

- [ ] **Retention / TTL per tipo** — testo, RTF, immagini, file (giorno / settimana / mese / ∞)
- [ ] **Auto-delete** elementi scaduti; preferiti (e tag) esclusi se configurato
- [ ] **Cestino** — soft-delete, ripristino, svuota; ricerca “Cestino”
- [ ] **Clear on quit / after reboot** (opzionale) — solo elementi non protetti

### Fase 4 — Dati e backup

- [ ] **Payload multi-tipo** per clipping (schema interno Codable/JSON)
- [ ] **Export / import `.cap`** — CAP Archive Package (cronologia + gruppi; settings esclusi o opzionali)
- [ ] **Link metadata** — `LPMetadataProvider` / anteprima link
- [ ] **Rinomina clip** e **modifica testo** in-place
- [ ] **Tag** (oltre ai gruppi) — colore, filtro, multi-assegnazione

### Fase 5 — Power user (dopo il nucleo)

- [ ] **Copy & Merge** — append al clip precedente (es. doppio ⌘C / ⌘C+C)
  - [ ] Toggle in Preferenze: abilita merge
  - [ ] **Separatore** tra frammenti uniti (nuova riga, spazio, tab, personalizzato)
  - [ ] Opzione: mette il testo mergiato subito sul pasteboard di sistema
- [ ] **Merge multi-selezione** — con separatore scelto
- [ ] **Paste multiplo** — N clip con separatore (Return / Tab / Space / …)
- [ ] **Paste in sequenza** — senza aprire il pannello (avanza nella history)
- [ ] **Split** testo multi-riga in clip separati
- [ ] **OCR / testo da immagine** e **QR** (Vision)
- [ ] **Filtri** — tipo contenuto, app sorgente, tag; **sort** (ultima copia, conteggio, size…)
- [ ] **Open with…** / copia percorso file
- [ ] **Paste & delete** (opzionale)

### Fase 6 — Transform e polish (bassa priorità)

- [ ] Suite **transform** testo (case, trim, Base64, URL/HTML encode, strip markdown, sort lines, …) — sottoinsieme utile, non necessariamente 78 opzioni
- [ ] Vista **tile** per immagini
- [ ] Suoni opzionali su copy/paste
- [ ] Tema chiaro/scuro / follow system (se non già coperto)
- [ ] i18n oltre l’italiano (se serve distribuzione ampia)

### Fase 7 — Sync (opzionale)

- [ ] CloudKit con container dedicato (`iCloud.com.francesco.CAP` o equivalente aggiornato)
- [ ] Changelog / merge remoto (design nuovo)

---

## Fuori scope (non copiare)

- Licenza / trial / store commerciale
- Onboarding marketing aggressivo
- Cloud di terze parti, tracking, analytics
- Copia fedele di layout/stringhe/UX di ClipBook o altri competitor

---

## Ordine di lavoro consigliato

1. Fase 1 (plain text, hotkey, ignore apps UI, privacy base)  
2. Fase 3 (TTL + cestino) in parallelo con anteprima  
3. Fase 4 (`.cap` + link preview)  
4. Fase 2 / 5 solo se si punta al profilo power-user  
5. Fase 7 solo se c’è domanda reale di sync  

Riferimento competitivo (solo gap): ClipBook 2.5.1 (`com.ikryanov.clipbook.v2`), analisi statica del DMG + stringhe UI — non vincola design CAP.
