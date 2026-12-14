# Piccolo per Windows 10 e 11 x64

Estrai tutto lo ZIP in una cartella permanente e avvia Piccolo.exe insieme a libmp3lame.64.dll nella stessa cartella. L'app portatile non è firmata digitalmente. Windows potrebbe mostrare un avviso. Non servono privilegi di amministratore. Avvia Discord e Piccolo con lo stesso livello di privilegi.

Per avviare Piccolo insieme a Discord fai clic destro sull’icona di Piccolo vicino all’orologio e spunta **Avvia con Discord**. Un processo in attesa parte all’accesso a Windows e attiva Piccolo quando rileva Discord. Se esci da Piccolo con la spunta attiva, tornerà alla prossima apertura o quando Discord torna in primo piano. Per disattivare la funzione o prima di spostare o aggiornare la cartella, togli la spunta e scegli Esci.

1. Da Esplora file trascina un WAV o una foto sopra l'app Discord, anche PTB o Canary. Attendi il riquadro viola e rilascia al suo interno.
2. Piccolo prova a portare Discord in primo piano e a incollare automaticamente i file nella bozza. Lascia aperta la stessa chat, rilascia i tasti e verifica l’anteprima. Premi Invio solo quando vuoi inviare.
   Se manca l’allegato, fai clic nella chat e premi Ctrl+V. Piccolo controlla finestra, processo e titolo, ma due chat con titolo uguale non sono distinguibili. La scelta manuale dei file esegue solo la copia.
3. Per saltare il riquadro tieni premuto Maiusc durante il trascinamento.

Piccolo resta vicino all'orologio, anche tra le icone nascoste. Doppio clic per scegliere i file. Con il tasto destro puoi disattivare il riquadro, ripetere la copia, mostrare l'ultimo file in Esplora file o uscire. Se Discord non accetta l'incolla, trascina il risultato da Esplora file tenendo premuto Maiusc.

Il riquadro rileva lo spostamento del mouse con il pulsante sinistro premuto da fuori Discord. Può comparire anche durante altri trascinamenti. Solo dopo il rilascio legge i file. I file fino a 20 MB restano invariati. Per i più grandi converte localmente i WAV mono/stereo in MP3 con perdita e le foto JPEG, BMP, PNG o TIFF in JPEG o PNG, eventualmente riducendo risoluzione e metadati. Il limite di destinazione è 19,8 MB. Non modifica gli originali. La copia sostituisce gli appunti. Le copie in %LOCALAPPDATA%\Piccolo\Cache vengono eliminate all'avvio dopo sette giorni.

Per compilare da sorgente con .NET 10 SDK esegui `dotnet publish windows -c Release -o package` dalla radice del repository.

Include NAudio.Core, NAudio.Lame e la libreria separata LAME per MP3. Vedi i file di licenza allegati e https://lame.sourceforge.net/ per il codice sorgente. Runtime .NET di Microsoft, https://github.com/dotnet/runtime.
