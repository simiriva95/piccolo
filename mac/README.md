# Piccolo per macOS

**[Installa Piccolo direttamente sul Mac](https://simiriva95.github.io/piccolo/mac/)** · Copia il comando dalla guida e incollalo in Terminale. Se Apple propone gli strumenti da riga di comando, scegli Installa. La procedura verifica i sorgenti della versione 1.3.1, compila il programma e lo apre da `~/Applications`. Non occorre aprire lo ZIP.

[Scarica lo ZIP per Intel (macOS 10.15+) e Apple Silicon (macOS 11+)](https://github.com/simiriva95/piccolo/releases/latest/download/Piccolo-macOS.zip), estrailo e sposta Piccolo in Applicazioni. È un’app universale con firma locale, senza notarizzazione Apple. Per i WAV mono e stereo si può usare direttamente il convertitore di macOS.

## Se macOS blocca l’apertura

- Se macOS non può verificare lo sviluppatore e hai verificato la provenienza del pacchetto, dopo il primo tentativo di apertura puoi scegliere **Impostazioni di Sistema → Privacy e sicurezza → Apri comunque**. Vedi la [guida Apple](https://support.apple.com/it-it/102445).
- Se l’avviso indica che l’app è danneggiata o pericolosa, non forzarne l’apertura. Elimina la copia, scarica nuovamente lo ZIP dalla release e controlla che sia integro. Se l’avviso persiste usa [Piccolo nel browser](https://simiriva95.github.io/piccolo/).
- Per controllare l’integrità puoi confrontare il risultato di `shasum -a 256 ~/Downloads/Piccolo-macOS.zip` con il digest SHA-256 nella [release GitHub](https://github.com/simiriva95/piccolo/releases/latest). La corrispondenza conferma che lo ZIP scaricato coincide con quello pubblicato. Il pacchetto resta privo di notarizzazione Apple.

## Utilizzo

Per l’avvio automatico scegli **Piccolo → Avvia con Discord** nella barra dei menu. Il comando registra un agente per il tuo utente in `~/Library/LaunchAgents/local.piccolo.discord.start.plist`. L’agente ascolta le notifiche locali di avvio e attivazione di Discord, PTB e Canary. Parte anche al login e controlla se Discord è già aperto. Piccolo si avvia in background e resta disponibile dopo la chiusura di Discord. Per fermare e rimuovere l’agente togli la spunta, anche prima di spostare o disinstallare Piccolo.

Trascina dal Finder sulla chat Discord e rilascia nel riquadro viola. Per incollare nella bozza Piccolo richiede il permesso **Impostazioni di Sistema → Privacy e sicurezza → Accessibilità**. Al primo rilascio senza permesso incolla manualmente con **⌘V**. Lascia aperta la stessa chat e rilascia i tasti. Piccolo verifica finestra e titolo, senza distinguere chat con lo stesso titolo. Se manca l’anteprima, usa **⌘V**. Controlla sempre la bozza prima di premere Invio.

Trascina sulla finestra uno o più file locali oppure premi **Scegli**. Al termine Piccolo sostituisce gli appunti con i file pronti. Incolla con ⌘V nella chat e verifica gli allegati prima di inviare. Se il client non accetta l’incolla, usa **Mostra nel Finder** e trascina la selezione nella chat. Tieni premuto ⌥ per nascondere il riquadro e passare il file direttamente a Discord. Se il riquadro non appare, usa la finestra principale.

Il pulsante rosso chiude la finestra e lascia Piccolo attivo per il trascinamento. Un clic sull’icona nel Dock riapre la finestra. Per uscire usa ⌘Q.

- Fino a 20.000.000 byte viene copiato il riferimento all’originale, inclusi gli eventuali metadati.
- Per i file più grandi l’obiettivo è 19.800.000 byte. Le foto singole diventano JPEG, oppure PNG se hanno un canale alfa. Possono perdere metadati e risoluzione.
- Senza FFmpeg o in caso di errore del convertitore esterno, Piccolo usa il codec AAC di macOS per i WAV mono e stereo e produce un file M4A con perdita.
- Con FFmpeg installato, per WAV PCM interi fino a 24 bit si prova prima FLAC. Se non basta o il formato non è idoneo, si passa a MP3 con perdita, fino a 320 kb/s. Sotto 96 kb/s l’audio diventa mono. Se anche a 32 kb/s il file supera il limite, l’app segnala un errore senza tagliarlo.
- Se un file fallisce, l’intero gruppo resta fuori dagli appunti. Le copie sono temporanee in `~/Library/Caches/local.piccolo.discord` e vengono eliminate all’avvio dopo sette giorni. Gli originali restano intatti.


## Compilazione e prova

Con gli strumenti da riga di comando di Xcode, esegui `./mac/build.sh` dalla radice e apri `.build/Piccolo.app`. Per provare l’incolla su una finestra di test con Accessibilità abilitata per il terminale, esegui `swiftc mac/DiscordPaste.swift mac/tests/main.swift -o .build/test-paste && .build/test-paste`. Il test intercetta ⌘V nella propria finestra senza leggere il contenuto degli appunti.
