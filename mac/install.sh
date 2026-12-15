#!/bin/bash
# Piccolo 1.3.2 — installazione locale per macOS, senza privilegi di amministratore.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
revision=cc9be6b5aca1f9c47e4cdd139f8747e52df964f8
work=$(mktemp -d "${TMPDIR:-/tmp}/piccolo.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
fail() { printf '\nPiccolo: %s\n' "$1" >&2; exit 1; }
tools_ready() {
    xcode-select -p >/dev/null 2>&1 && xcrun --find swiftc >/dev/null 2>&1 && swiftc --version >/dev/null 2>&1
}
echo 'Piccolo · Preparazione del Mac'
if ! tools_ready; then
    echo 'Nella finestra Apple scegli Installa. Lascia aperto il Terminale fino alla fine.'
    xcode-select --install >/dev/null 2>&1 || true
    for ((i=0; i<540; i++)); do
        sleep 5
        if tools_ready; then break; fi
    done
    tools_ready || fail 'Gli strumenti Apple non sono pronti. Completa l’installazione e ripeti il comando.'
fi
echo 'Scarico e verifico il codice di Piccolo…'
cd "$work"
curl --proto '=https' --proto-redir '=https' -fsSL --retry 2 --max-time 180 \
    "https://codeload.github.com/simiriva95/piccolo/zip/$revision" -o source.zip ||
    fail 'Download non riuscito. Controlla la connessione e riprova.'
mkdir mac
for file in Compress.swift DiscordDrop.swift DiscordTransfer.swift Startup.swift main.swift Watcher.swift build.sh; do
    unzip -p source.zip "piccolo-$revision/mac/$file" > "mac/$file" || fail 'Archivio incompleto.'
done
shasum -a 256 -c - > /dev/null <<'HASHES' || fail 'Il codice scaricato non corrisponde alla versione prevista. Installazione interrotta.'
1d792e35d9b083f25da2ce73c30f915b2dc72e2a09e2a13b2d7b35bc2f3bda16  mac/Compress.swift
25118ce57ff0479c1b1777ad6d47cf6904a30cfd7c77ce869bd545fe84bd0fe1  mac/DiscordDrop.swift
a84dd41e3304e1a3497f08284e50302794d33d771097fa04ad408909c970143d  mac/DiscordTransfer.swift
6294d7e8c708f04504845d60281507406494e04e4e8b78f36ed8bf53e8fbaefe  mac/Startup.swift
4981209b6f82a5966b316e01db5f507325c5daa5bc533f9b068d0b3d3c08c100  mac/main.swift
4a7265aa36c16e78b30578904b134eaefd05505f6eec6cd07be6f13d21bee70d  mac/Watcher.swift
c65920cb56d9ab5a3ae75f21289e0bbb84881c1d075cd5535c9ef256c9f39d51  mac/build.sh
HASHES
echo 'Creo Piccolo sul tuo Mac. Potrebbero servire alcuni minuti…'
if ! /bin/sh mac/build.sh > build.log 2>&1; then
    tail -15 build.log >&2
    fail 'Compilazione non riuscita. Controlla gli aggiornamenti degli strumenti Apple.'
fi
codesign --verify --deep --strict --all-architectures .build/Piccolo.app || fail 'Verifica della firma locale fallita.'
folder="$HOME/Applications"
dest="$folder/Piccolo.app"
backup=""
mkdir -p "$folder"
if [[ -e "$dest" || -L "$dest" ]]; then
    [[ ! -L "$dest" && -d "$dest" ]] || fail 'Esiste già un altro elemento chiamato Piccolo.app.'
    id=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$dest/Contents/Info.plist" 2>/dev/null || true)
    [[ "$id" == local.piccolo.discord ]] || fail 'Esiste già un’altra app con lo stesso nome.'
    if pgrep -x -u "$(id -u)" Piccolo >/dev/null; then
        fail 'Chiudi Piccolo con ⌘Q e ripeti il comando.'
    fi
    backup=$(mktemp -d "$folder/Piccolo-precedente.XXXXXXXX")
    mv "$dest" "$backup/Piccolo.app"
    echo "La versione precedente è conservata in $backup"
fi
if ! mv .build/Piccolo.app "$dest"; then
    if [[ -n "${backup:-}" && ! -e "$dest" ]]; then mv "$backup/Piccolo.app" "$dest"; fi
    fail 'Installazione non riuscita.'
fi
echo "Piccolo è pronto in $dest"
if [[ "${1:-}" != --test ]]; then
    open "$dest" || fail 'Apri Piccolo dalla cartella Applicazioni del tuo utente.'
    echo 'Puoi chiudere il Terminale. Per l’avvio automatico scegli Piccolo → Avvia con Discord.'
fi
