#!/bin/bash
# Piccolo 1.3.1 — installazione locale per macOS, senza privilegi di amministratore.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
revision=8557dfadf793199908b7e41c5d57e647c9807753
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
for file in Compress.swift DiscordDrop.swift DiscordPaste.swift Startup.swift main.swift Watcher.swift build.sh; do
    unzip -p source.zip "piccolo-$revision/mac/$file" > "mac/$file" || fail 'Archivio incompleto.'
done
shasum -a 256 -c - > /dev/null <<'HASHES' || fail 'Il codice scaricato non corrisponde alla versione prevista. Installazione interrotta.'
1d792e35d9b083f25da2ce73c30f915b2dc72e2a09e2a13b2d7b35bc2f3bda16  mac/Compress.swift
3497c57f139837054e2eaa4f6da7c6d13a3c25c393cbee34470a300214620439  mac/DiscordDrop.swift
e67ab016c45b634eabf972b25db1c91ff0b3ec056ade9158fc3f085af3bb9f3f  mac/DiscordPaste.swift
6294d7e8c708f04504845d60281507406494e04e4e8b78f36ed8bf53e8fbaefe  mac/Startup.swift
a89999842c3749acb46151fd421b9b259a53e74fe486865bba720302b9559434  mac/main.swift
4a7265aa36c16e78b30578904b134eaefd05505f6eec6cd07be6f13d21bee70d  mac/Watcher.swift
faa3a2efbea52256d29f8b92e52db4754e96fca8cdcd3d6266a778c426a6c677  mac/build.sh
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
