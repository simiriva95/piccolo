# Piccolo

**[Apri Piccolo nel browser](https://simiriva95.github.io/piccolo/)** · [Scarica l’estensione](https://github.com/simiriva95/piccolo/releases/latest/download/Piccolo-Chromium.zip)

Riduci WAV e foto per allegarli a Discord. Non servono account per Piccolo. La conversione avviene sul dispositivo, senza caricare i file su un server. Il sito è ospitato su GitHub Pages.

## Avvia con Discord

Apri Piccolo una volta e attiva **Avvia con Discord**. Su Mac trovi la voce nel menu Piccolo in alto a sinistra. Su Windows fai clic destro sull’icona di Piccolo vicino all’orologio. La scelta vale per il tuo utente e resta attiva dopo il riavvio.

Un processo in background attende l’apertura di Discord, Discord PTB o Canary e avvia Piccolo senza portarlo in primo piano. Piccolo resta attivo quando chiudi Discord. Se esci da Piccolo, può riaprirsi quando torni su Discord. Per disattivare l’avvio automatico togli la spunta, anche prima di spostare o disinstallare l’app. Questa opzione riguarda il client desktop. Per Discord Web usa l’estensione.

## App Discord su Windows

**[Scarica Piccolo per Windows 10 e 11 x64](https://github.com/simiriva95/piccolo/releases/latest/download/Piccolo-Windows-x64.zip)**

1. Estrai tutto lo ZIP e avvia `Piccolo.exe`. Lascia la DLL nella stessa cartella. L’app è portatile e non firmata.
2. Trascina un file da Esplora file sopra Discord. Quando compare il riquadro viola, rilascia il file al suo interno.
3. Lascia aperta la chat e rilascia i tasti. Piccolo prova a incollare i file nella bozza. Se manca l’anteprima, fai clic nella chat e premi **Ctrl+V**. Controlla la destinazione e l’allegato prima di premere Invio.

Tieni premuto **Maiusc** per saltare Piccolo. Se il riquadro non compare, fai doppio clic sull’icona vicino all’orologio per scegliere un file. Per i WAV grandi l’app Windows crea MP3 con perdita. Per provare prima FLAC usa il sito. [Formati, appunti e file temporanei](windows/README.md).

## Browser su Windows, macOS e Linux

1. Apri la pagina e trascina uno o più file. Puoi anche incollarli o premere **Scegli dal dispositivo**.
2. Premi **Scarica** per ogni risultato.
3. Trascina i file scaricati nella chat dell’app Discord o di Discord Web. Controlla gli allegati prima di inviare.

I file fino a 20.000.000 byte sono restituiti invariati, inclusi i metadati. Per i più grandi Piccolo punta a 19.800.000 byte. Conserva sempre gli originali.

- **WAV** fino a 512 MiB, mono o stereo. Il sito prova FLAC senza perdita con PCM intero 16/24 bit quando il codec è pronto. Altrimenti usa MP3 fino a 320 kb/s. Per file lunghi la qualità diminuisce e può essere necessario dividere l’audio.
- **Foto** JPEG, PNG, BMP, WebP, HEIC, HEIF e AVIF se il browser le legge. La conversione può cambiare formato, qualità, dimensioni e metadati. Usa foto statiche. Per le immagini animate viene conservato un solo fotogramma.

## Estensione per Discord Web

Facoltativa, per Chrome ed Edge su computer. [Scarica lo ZIP](https://github.com/simiriva95/piccolo/releases/latest/download/Piccolo-Chromium.zip), estrailo in una cartella permanente e apri `chrome://extensions` o `edge://extensions`. Attiva **Modalità sviluppatore**, scegli **Carica estensione non pacchettizzata** e seleziona la cartella estratta. Ricarica Discord Web.

Trascina un WAV o una foto sopra 20 MB su una chat di discord.com. L’estensione usa MP3 per i WAV e prova a reinserire il risultato nella chat aperta. Se Discord ignora il rilascio, scarica il risultato dal riquadro e trascinalo di nuovo. Tieni premuto Alt o ⌥ per saltare Piccolo. L’estensione ha accesso alle pagine di discord.com, non richiede token e non invia messaggi. Non agisce nell’app desktop.

## App macOS

**[Installa Piccolo direttamente sul Mac](https://simiriva95.github.io/piccolo/mac/)** · Copia il comando dalla guida e incollalo in Terminale. Se Apple propone gli strumenti da riga di comando, scegli Installa. La procedura verifica i sorgenti della versione 1.3.2, compila il programma e lo apre da `~/Applications`. Non occorre aprire lo ZIP.

**[Scarica Piccolo per macOS (Intel 10.15+ e Apple Silicon 11+)](https://github.com/simiriva95/piccolo/releases/latest/download/Piccolo-macOS.zip)**

Estrai lo ZIP, sposta Piccolo in Applicazioni e aprilo. Il pacchetto ha firma locale e non è notarizzato da Apple. Se macOS blocca l’avvio consulta le [istruzioni per Mac](mac/README.md#se-macos-blocca-lapertura). Per i WAV mono e stereo Piccolo usa AAC se FFmpeg non è disponibile. Trascina dal Finder un WAV o una foto sopra 20 MB sulla chat dell’app Discord. Rilascia nel riquadro viola e lascia il puntatore sulla chat fino all’anteprima. Piccolo usa il trascinamento nativo, senza simulare ⌘V o Invio. I file già entro il limite possono passare direttamente dal Finder. Con ⌥ puoi saltare Piccolo.

Se la finestra cambia o manca l’anteprima, trascina il risultato dalla zona centrale di Piccolo alla chat. Puoi anche usare **Mostra nel Finder** e trascinare i file selezionati. Verifica sempre chat e allegati prima di inviare. Piccolo riconosce la finestra, non l’identificativo della chat. La selezione manuale con **Scegli** copia anche i file negli appunti.

## Sviluppo

Con Node.js e npm esegui `npm ci` e `npm run build` (Bash e zip). Il sito statico è in `docs/`. Il pacchetto Chromium viene creato in `.build/`. Con Chrome, FFmpeg e FFprobe installati, `npm test` genera file di prova e controlla conversioni, download e trascinamento su una pagina simulata. Nessun account Discord necessario.

[Crediti e licenze dei codec](https://simiriva95.github.io/piccolo/credits.html). Progetto indipendente da Discord.
