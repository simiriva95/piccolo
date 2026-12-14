# Piccolo per macOS

Esegui `./mac/build.sh` dalla radice del progetto e apri `.build/Piccolo.app`. Servono gli strumenti da riga di comando di Xcode e, per i WAV grandi, FFmpeg con libmp3lame (`brew install ffmpeg`).

Trascina sulla finestra uno o più file locali oppure premi **Scegli**. Al termine Piccolo sostituisce gli appunti con i file pronti. Incolla con ⌘V nella chat e verifica gli allegati prima di inviare. Se il client non accetta l’incolla, usa **Mostra nel Finder** e trascina la selezione nella chat. Su Discord per Mac, trascina dal Finder sopra la chat e attendi il riquadro viola prima di rilasciare. Tieni premuto ⌥ per nascondere il riquadro e passare il file direttamente a Discord. Se il riquadro non appare, usa la finestra principale.

Il pulsante rosso chiude la finestra e lascia Piccolo attivo per il trascinamento. Un clic sull’icona nel Dock riapre la finestra. Per uscire usa ⌘Q.

- Fino a 20.000.000 byte viene copiato il riferimento all’originale, inclusi gli eventuali metadati.
- Per i file più grandi l’obiettivo è 19.800.000 byte. Le foto singole diventano JPEG, oppure PNG se hanno un canale alfa. Possono perdere metadati e risoluzione.
- Per WAV PCM interi fino a 24 bit si prova prima FLAC. Se non basta o il formato non è idoneo, si passa a MP3 con perdita, fino a 320 kb/s. Sotto 96 kb/s l’audio diventa mono. Se anche a 32 kb/s il file supera il limite, l’app segnala un errore senza tagliarlo.
- Se un file fallisce, l’intero gruppo resta fuori dagli appunti. Le copie sono temporanee in `~/Library/Caches/local.piccolo.discord` e vengono eliminate all’avvio dopo sette giorni. Gli originali restano intatti.
